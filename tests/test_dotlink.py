import importlib.util
import json
import pathlib
import tempfile
import threading
import unittest
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('dotlink', ROOT / 'native/scripts/dotlink.py')
dotlink = importlib.util.module_from_spec(spec)
spec.loader.exec_module(dotlink)


class DotLinkTests(unittest.TestCase):
    def setUp(self):
        (ROOT / '.data').mkdir(exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(dir=ROOT / '.data')
        self.root = pathlib.Path(self.temp.name)
        dotlink.private_json(self.root / 'home.json', {'state': {'name': 'Dot', 'coins': 30}, 'chat_messages': [{'text': 'private transcript'}], 'world_goal': 'Explore the courtyard'})
        self.server = dotlink.make_server(self.root)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
        self.temp.cleanup()

    def request(self, method, params=None, authorized=True, origin=None):
        headers = {'Content-Type': 'application/json'}
        if authorized:
            headers['Authorization'] = 'Bearer ' + self.server.link.key
        if origin:
            headers['Origin'] = origin
        request = urllib.request.Request(f'http://127.0.0.1:{self.server.server_port}/mcp', data=json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params or {}}).encode(), headers=headers)
        with urllib.request.urlopen(request, timeout=3) as response:
            return json.load(response)

    def call(self, name, args):
        result = self.request('tools/call', {'name': name, 'arguments': args})['result']
        return result if result.get('isError') else json.loads(result['content'][0]['text'])

    def test_authorization_and_browser_origin(self):
        for auth, origin in [(False, None), (True, 'https://untrusted.example')]:
            with self.assertRaises(urllib.error.HTTPError) as error:
                self.request('tools/list', authorized=auth, origin=origin)
            self.assertEqual(error.exception.code, 401)
            error.exception.close()
        self.assertEqual((self.root / 'dotlink-key').stat().st_mode & 0o777, 0o600)

    def test_actual_capabilities_and_tool_discovery(self):
        capabilities = self.request('initialize')['result']['capabilities']
        self.assertIn('tools', capabilities)
        self.assertNotIn('events', capabilities)
        tools = self.request('tools/list')['result']['tools']
        self.assertIn('move_to', [tool['name'] for tool in tools])

    def test_observations_exclude_private_transcript(self):
        for name in ['get_character_state', 'get_world_state']:
            response = json.dumps(self.call(name, {}))
            self.assertNotIn('private transcript', response)
            self.assertNotIn(self.server.link.key, response)

    def test_duplicate_command_is_durable_and_idempotent(self):
        args = {'x': 2, 'z': 3, 'event_id': 'a' * 32}
        first = self.call('move_to', args)
        self.assertEqual(first['status'], 'queued')
        self.assertEqual(self.call('move_to', args)['command_id'], first['command_id'])
        self.assertEqual(len(list(self.server.link.inbox.glob('*.json'))), 1)
        restored = dotlink.DotLink(self.root)
        self.assertEqual(restored.call('move_to', args)['status'], 'queued')
        self.assertEqual(restored.key, self.server.link.key)

    def test_same_id_cannot_mean_different_action(self):
        args = {'goal': 'Explore', 'event_id': 'b' * 32}
        self.call('set_goal', args)
        args['goal'] = 'Different goal'
        self.assertTrue(self.call('set_goal', args)['isError'])

    def test_invalid_arguments_cannot_queue(self):
        for invalid in [9999, True, float('nan'), '2']:
            self.assertTrue(self.call('move_to', {'x': invalid, 'z': 0, 'event_id': 'c' * 32})['isError'])
        self.assertTrue(self.call('move_to', {'x': 0, 'z': 0, 'event_id': '../path'})['isError'])
        self.assertEqual(list(self.server.link.inbox.glob('*.json')), [])

    def test_receipt_restored_from_atomic_home_if_export_interrupted(self):
        ident = 'd' * 32
        receipt = {'command_id': ident, 'status': 'completed', 'message': 'Arrived'}
        dotlink.private_json(self.root / 'home.json', {'dotlink_receipts': {ident: receipt}})
        self.assertEqual(self.call('get_command_status', {'command_id': ident}), receipt)

    def test_activity_updates_use_priority_queue_without_rewards(self):
        args = {'task_id': 'task-one', 'category': 'research', 'summary': 'Reading sources', 'status': 'working', 'sequence': 1, 'event_id': '1' * 32}
        result = self.call('report_activity', args)
        self.assertEqual(result['status'], 'queued')
        self.assertTrue((self.root / 'dotlink/activity-inbox' / ('1' * 32 + '.json')).exists())
        self.assertEqual(self.call('report_activity', args)['status'], 'queued')
        self.assertEqual(self.call('get_character_state', {})['coins'], 30)
        self.assertTrue(self.call('set_goal', {'goal': 'conflicting tool', 'event_id': '1' * 32})['isError'])

    def test_activity_sequence_and_status_are_validated(self):
        args = {'task_id': 'task-one', 'category': 'research', 'summary': 'Reading sources', 'status': 'working', 'sequence': 1, 'event_id': '2' * 32}
        for value in [True, 0, -1, 1.5, '2']:
            self.assertTrue(self.call('report_activity', {**args, 'sequence': value})['isError'])
        self.assertTrue(self.call('report_activity', {**args, 'status': 'pretending'})['isError'])
        self.assertEqual(list(self.server.link.inbox.glob('*.json')), [])

    def test_neighbor_request_requires_known_neighbor_and_operation(self):
        args = {'neighbor': 'nori', 'operation': 'accept', 'event_id': '3' * 32}
        self.assertTrue(self.call('neighbor_request', {**args, 'neighbor': 'unknown'})['isError'])
        self.assertTrue(self.call('neighbor_request', {**args, 'operation': 'reward'})['isError'])
        self.assertEqual(self.call('neighbor_request', args)['status'], 'queued')
        self.assertEqual(self.call('neighbor_request', args)['status'], 'queued')
        self.assertEqual(len(list(self.server.link.inbox.glob('*.json'))), 1)

    def test_task_report_requires_real_completion_fields(self):
        args = {'task_id': 'a-task', 'category': 'development', 'summary': 'Completed something', 'status': 'working', 'event_id': 'e' * 32}
        self.assertTrue(self.call('report_task_progress', args)['isError'])
        args['status'] = 'completed'
        self.assertEqual(self.call('report_task_progress', args)['status'], 'queued')


if __name__ == '__main__':
    unittest.main()
