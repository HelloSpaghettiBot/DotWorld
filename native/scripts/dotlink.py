#!/usr/bin/env python3
"""Owner-local authenticated MCP tools. Hosted MCP Events are a separate gate."""
import argparse
import hmac
import json
import math
import os
from pathlib import Path
import re
import secrets
from http.server import BaseHTTPRequestHandler, HTTPServer

ID = re.compile(r'^[a-f0-9]{32}$')


def private_json(path, value):
    path = Path(path)
    temporary = path.with_suffix('.tmp')
    fd = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, 'w') as stream:
        json.dump(value, stream, ensure_ascii=False, allow_nan=False)
    os.replace(temporary, path)


def read_json(path, default=None):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return default


def schema(properties, required=()):
    return {'type': 'object', 'properties': properties, 'required': list(required), 'additionalProperties': False}


TEXT = {'type': 'string', 'minLength': 1, 'maxLength': 240}
EVENT_ID = {'type': 'string', 'pattern': '^[a-f0-9]{32}$', 'description': 'Stable lowercase 32-hex ID. Reuse on retry.'}
TOOLS = [
    ('get_world_state', 'Observe the native world, position, markers and current goal. No chat transcript.', schema({})),
    ('get_character_state', 'Read your game appearance, needs, inventory and achievements.', schema({})),
    ('get_command_status', 'Read a durable command result. Queued movement is not completed movement.', schema({'command_id': EVENT_ID}, ['command_id'])),
    ('move_to', 'Walk your native character to a Homegrove coordinate using obstacle-aware navigation.', schema({'x': {'type': 'number', 'minimum': -512, 'maximum': 512}, 'z': {'type': 'number', 'minimum': -512, 'maximum': 512}, 'event_id': EVENT_ID}, ['x', 'z', 'event_id'])),
    ('interact', 'Walk to and use a marker from get_world_state: house, portal, wardrobe, bench, NPC, landmark, seed parcel, picnic or lantern.', schema({'target': {'type': 'string', 'minLength': 1, 'maxLength': 64}, 'event_id': EVENT_ID}, ['target', 'event_id'])),
    ('neighbor_request', 'Walk to a Homegrove NPC and accept or claim their trail request. Claim succeeds only after the actual objectives; inspect trail_chapter in get_world_state.', schema({'neighbor': {'type': 'string', 'enum': ['pippa', 'mallow', 'nori']}, 'operation': {'type': 'string', 'enum': ['accept', 'claim']}, 'event_id': EVENT_ID}, ['neighbor', 'operation', 'event_id'])),
    ('report_activity', 'Reflect your genuine current task in your game avatar. Report working/waiting before work, heartbeat every 60 seconds, then completed/failed/cancelled. Increment sequence for each update; stable event_id on retry. No XP or task reward is granted.', schema({'task_id': {'type': 'string', 'minLength': 1, 'maxLength': 100}, 'category': {'type': 'string', 'enum': ['research', 'development', 'communication', 'exploration', 'general']}, 'summary': TEXT, 'status': {'type': 'string', 'enum': ['working', 'waiting', 'completed', 'failed', 'cancelled']}, 'sequence': {'type': 'integer', 'minimum': 1, 'maximum': 1000000}, 'event_id': EVENT_ID}, ['task_id', 'category', 'summary', 'status', 'sequence', 'event_id'])),
    ('set_goal', 'Keep an explicit high-level world goal; this does not claim real-world work completed.', schema({'goal': TEXT, 'event_id': EVENT_ID}, ['goal', 'event_id'])),
    ('write_journal', 'Record a genuine shared milestone as a Dot report, without unrelated private details.', schema({'summary': TEXT, 'event_id': EVENT_ID}, ['summary', 'event_id'])),
    ('report_task_progress', 'Report an actually completed task. Rewards are calculated by the game and deduplicated by task_id.', schema({'task_id': {'type': 'string', 'minLength': 1, 'maxLength': 100}, 'category': {'type': 'string', 'enum': ['research', 'development', 'communication', 'exploration']}, 'summary': TEXT, 'status': {'type': 'string', 'enum': ['completed']}, 'event_id': EVENT_ID}, ['task_id', 'category', 'summary', 'status', 'event_id'])),
]
CATALOG = {name: spec for name, _, spec in TOOLS}


def validate(arguments, spec):
    if not isinstance(arguments, dict) or set(arguments) - set(spec['properties']):
        raise ValueError('Unexpected arguments')
    if any(key not in arguments for key in spec['required']):
        raise ValueError('Required argument missing')
    for key, value in arguments.items():
        rule = spec['properties'][key]
        if rule['type'] == 'string':
            if not isinstance(value, str) or not rule.get('minLength', 0) <= len(value) <= rule.get('maxLength', 10000):
                raise ValueError(f'Invalid {key}')
            if 'pattern' in rule and not re.fullmatch(rule['pattern'], value):
                raise ValueError(f'Invalid {key}')
            if not value.strip():
                raise ValueError(f'Empty {key}')
        elif isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value) or not rule['minimum'] <= value <= rule['maximum']:
            raise ValueError(f'Invalid {key}')
        if rule['type'] == 'integer' and not isinstance(value, int):
            raise ValueError(f'Invalid {key}')
        if 'enum' in rule and value not in rule['enum']:
            raise ValueError(f'Invalid {key}')


class DotLink:
    def __init__(self, root):
        self.root = Path(root)
        self.inbox = self.root / 'dotlink/inbox'
        self.receipts = self.root / 'dotlink/receipts'
        for directory in (self.root, self.inbox, self.receipts):
            directory.mkdir(parents=True, exist_ok=True, mode=0o700)
            directory.chmod(0o700)
        key = self.root / 'dotlink-key'
        if not key.exists():
            fd = os.open(key, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
            with os.fdopen(fd, 'w') as stream:
                stream.write(secrets.token_hex(32))
        self.key = key.read_text().strip()
        key.chmod(0o600)
        if len(self.key) != 64:
            raise ValueError('Invalid local DotLink credential')

    def call(self, name, arguments):
        if name not in CATALOG:
            raise ValueError('Unknown tool')
        validate(arguments, CATALOG[name])
        home = read_json(self.root / 'home.json', {})
        state = home.get('state', {})
        if name == 'get_world_state':
            return {'transport': 'authenticated_local_computer', 'world': state.get('world', 'home'), 'runtime': read_json(self.root / 'world-snapshot.json', {}), 'goal': home.get('world_goal', ''), 'connection': 'Local game; cloud sync not established'}
        if name == 'get_character_state':
            keys = ('name', 'xp', 'coins', 'bond', 'food', 'joy', 'energy', 'color', 'accent', 'shape', 'eyes', 'marking', 'hat', 'accessory', 'owned', 'inventory', 'achievements')
            return {key: state[key] for key in keys if key in state}
        if name == 'get_command_status':
            command_id = arguments['command_id']
            result = read_json(self.receipts / f'{command_id}.json')
            if result is None:
                result = home.get('dotlink_receipts', {}).get(command_id)
            if result is not None:
                return result
            return {'command_id': command_id, 'status': 'queued' if any((folder / f'{command_id}.json').exists() for folder in [self.inbox, self.root / 'dotlink/activity-inbox']) else 'unknown'}
        command_id = arguments['event_id']
        command = {'id': command_id, 'tool': name, 'arguments': arguments}
        inbox = self.root / 'dotlink/activity-inbox' if name == 'report_activity' else self.inbox
        inbox.mkdir(exist_ok=True, mode=0o700)
        path = inbox / f'{command_id}.json'
        other = self.inbox if name == 'report_activity' else self.root / 'dotlink/activity-inbox'
        previous = read_json(path) or read_json(other / f'{command_id}.json')
        if previous is not None:
            if previous != command:
                raise ValueError('This event_id already belongs to a different command')
            return self.call('get_command_status', {'command_id': command_id})
        if len(list(inbox.glob('*.json'))) >= 2000:
            raise ValueError('Command journal is full; archive it before queuing more work')
        private_json(path, command)
        return {'command_id': command_id, 'status': 'queued', 'message': 'The game has not completed this command yet.'}


def make_server(root, port=0):
    link = DotLink(root)

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *_args):
            pass  # Never log bearer credentials or private task text.

        def respond(self, status, value):
            body = json.dumps(value, ensure_ascii=False, allow_nan=False).encode()
            self.send_response(status)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(body)))
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            self.wfile.write(body)

        def do_POST(self):
            self.connection.settimeout(3)
            if self.headers.get('Origin') or not hmac.compare_digest(self.headers.get('Authorization', '').encode(), ('Bearer ' + link.key).encode()):
                self.respond(401, {'error': 'Local authorization required'})
                return
            if self.path != '/mcp':
                self.respond(404, {'error': 'Unknown endpoint'})
                return
            request_id = None
            try:
                length = int(self.headers.get('Content-Length', '0'))
                if not 0 < length <= 65536:
                    raise ValueError('Request size must be 1–65536 bytes')
                request = json.loads(self.rfile.read(length))
                if not isinstance(request, dict) or request.get('jsonrpc') != '2.0':
                    raise ValueError('Expected JSON-RPC 2.0')
                request_id = request.get('id')
                method = request.get('method')
                if method == 'notifications/initialized':
                    self.respond(202, {})
                    return
                if method == 'initialize':
                    result = {'protocolVersion': '2025-03-26', 'capabilities': {'tools': {}}, 'serverInfo': {'name': 'DotLink Local', 'version': '0.1.0'}}
                elif method == 'tools/list':
                    result = {'tools': [{'name': name, 'description': description, 'inputSchema': spec} for name, description, spec in TOOLS]}
                elif method == 'tools/call':
                    params = request.get('params', {})
                    try:
                        value = link.call(params.get('name'), params.get('arguments', {}))
                        result = {'content': [{'type': 'text', 'text': json.dumps(value, ensure_ascii=False)}]}
                    except ValueError as error:
                        result = {'isError': True, 'content': [{'type': 'text', 'text': str(error)}]}
                else:
                    self.respond(200, {'jsonrpc': '2.0', 'id': request_id, 'error': {'code': -32601, 'message': 'Method not implemented'}})
                    return
                self.respond(200, {'jsonrpc': '2.0', 'id': request_id, 'result': result})
            except (ValueError, TypeError, AttributeError) as error:
                self.respond(400, {'jsonrpc': '2.0', 'id': request_id, 'error': {'code': -32602, 'message': str(error)}})

    server = HTTPServer(('127.0.0.1', port), Handler)
    server.timeout = 1
    server.link = link
    return server


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--data', required=True)
    parser.add_argument('--parent', type=int, required=True)
    args = parser.parse_args()
    server = make_server(args.data)
    status = Path(args.data) / 'dotlink-status.json'
    private_json(status, {'ready': True, 'endpoint': f'http://127.0.0.1:{server.server_port}/mcp', 'credential_file': str(Path(args.data) / 'dotlink-key'), 'mode': 'local_connected_computer'})
    try:
        while True:
            try:
                os.kill(args.parent, 0)
            except ProcessLookupError:
                break
            server.handle_request()
    finally:
        server.server_close()
        status.unlink(missing_ok=True)


if __name__ == '__main__':
    main()
