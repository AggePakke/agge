extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.7).timeout
	var state=weakref(g.survival)
	g.queue_free()
	await process_frame
	await process_frame
	print("STATE_RELEASED ",state.get_ref()==null)
	print("BASE_OK")
	quit()
