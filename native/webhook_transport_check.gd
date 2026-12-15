extends SceneTree
# Live TLS smoke check without account credentials or user data.
func _initialize():call_deferred('run')
func run():
	var webhook=preload('res://scripts/dot_webhook.gd').new()
	root.add_child(webhook)
	var response=await webhook.post('https://example.com/',PackedStringArray(['Content-Type: application/json']),'{}')
	var success=response is Dictionary and response.has('body') and response.get('code',0)>0
	print('Public HTTPS callback transport: ', 'passed' if success else 'failed','; HTTP ',response.get('code',0) if response is Dictionary else 0,'; result ',response.get('transport_result',0) if response is Dictionary else -1)
	webhook.queue_free()
	quit(0 if success else 1)
