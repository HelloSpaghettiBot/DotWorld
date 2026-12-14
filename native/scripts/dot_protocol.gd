extends RefCounted
# This validates the local handoff protocol, not a platform-verified Dot identity.
static func accept_reply(reply, pending):
	return reply is Dictionary and not pending.is_empty() and reply.get('source')=='actual_chatgpt_dot' and reply.get('request_id','')==pending and reply.get('text') is String and not reply.text.strip_edges().is_empty() and reply.text.length()<=16000
