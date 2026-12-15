extends RefCounted
# This source tag is a request protocol, not a cryptographic Dot identity.
const MAX_PROMPT=24000

static func request_body(request_id,text,context):
	if not request_id is String or request_id.length()!=32 or not request_id.is_valid_hex_number(false):return ''
	if not text is String or text.strip_edges().is_empty() or text.length()>6000:return ''
	# No complete response example: it could be mistaken for an assistant reply
	# when the app exposes the user's sent message to accessibility.
	var prompt=text+'\n\n[Dot World local game request]\n'+\
		'This is your owner speaking from your standalone Dot World home. Reply as yourself, our existing Dot. '+\
		'For the game to display your answer, respond with one JSON object. Set source to the string actual_chatgpt_dot, '+\
		'request_id to the string '+request_id+', text to your actual answer, and commands to an array (empty if no game action is wanted). '+\
		'Optional commands use tool and arguments fields. Allowed tools: move_to with numeric x and z in -512..512; interact with target (up to 64 characters); '+\
		'set_goal with goal (up to 240 characters). At most 8 commands. Only request actions the owner asked for or ordinary exploration. '+\
		'Commands are queued, not completed. Do not claim arrival, rewards or automatic access to the phone. '+\
		'Only this game snapshot is provided; no outside app access is granted. Game context: '+JSON.stringify(context)
	return prompt if prompt.length()<=MAX_PROMPT else ''

static func accept_reply(reply,pending):
	if not preload('res://scripts/dot_protocol.gd').accept_reply(reply,pending):return false
	var commands=reply.get('commands',[])
	if not commands is Array or commands.size()>8:return false
	for command in commands:
		if not valid_command(command):return false
	return true

static func valid_command(command):
	if not command is Dictionary or command.size()!=2 or not command.get('arguments') is Dictionary:return false
	var args=command.arguments
	match command.get('tool'):
		'move_to':
			if args.size()!=2 or not args.get('x') is float and not args.get('x') is int or not args.get('z') is float and not args.get('z') is int:return false
			return is_finite(float(args.x)) and is_finite(float(args.z)) and absf(float(args.x))<=512 and absf(float(args.z))<=512
		'interact':return args.size()==1 and args.get('target') is String and args.target.length()>0 and args.target.length()<=64
		'set_goal':return args.size()==1 and args.get('goal') is String and args.goal.length()>0 and args.goal.length()<=240
	return false
