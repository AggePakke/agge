extends SceneTree
# Direction check: windshield, side door and camp view must agree.
func _initialize(): call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	var c=g.outdoor
	if not c.built: c.build()
	var pose:Transform3D=c.parking_pose()
	var fwd:Vector3=pose.basis.z; fwd.y=0
	var door:Vector3=pose.basis.x; door.y=0
	var cam:=Camera3D.new(); cam.rotation_degrees=c.CAMP_ROT
	var look:=-cam.basis.z; look.y=0
	var eye:Vector3=pose*Vector3(.1,1.72,2.72)
	var stand:Vector3=c.ORIGIN+c.STATIONS.camp[0]
	var target:Vector3=c.ORIGIN+c.STATIONS.camp[1]
	var hinge:Node3D=g.get_meta("side_door")
	var th:Vector3=pose*(hinge.position+hinge.get_child(0).position)
	var out:=stand-th; out.y=0
	var a_door:=rad_to_deg(fwd.signed_angle_to(door,Vector3.UP))
	var a_look:=rad_to_deg(fwd.signed_angle_to(look,Vector3.UP))
	var t:=target-eye; t.y=0
	var a_target:=rad_to_deg(fwd.signed_angle_to(t,Vector3.UP))
	print("DIR door=",a_door," camp_look=",a_look," camp_from_seat=",a_target," step_out_err=",rad_to_deg(door.angle_to(out)))
	var ok:=true
	ok = ok and absf(a_door-90.0)<1.0          # door is on the left, square to the windshield
	ok = ok and door.angle_to(out)<deg_to_rad(10) # you step straight out of the door to the camp spot
	ok = ok and a_look>0.0 and a_look<a_door    # camp view lies between windshield and door
	ok = ok and a_target>0.0 and a_target<a_door+30.0 # camp sits on the door side
	print("DIR_OK" if ok else "DIR_FAIL")
	quit(0 if ok else 1)
