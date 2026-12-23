extends RefCounted
# v0.96: an arm that reaches for a point, for anybody with the shared skeleton
# (person.gd folds arms with it, cast_3d.gd holds things out with it).

# Two bones, one point to reach, the elbow falls towards `out`.
static func bend(bones: Skeleton3D, up: int, fore: int, hand: int, target: Vector3, out: Vector3) -> void:
	var from := bones.get_bone_global_pose(up).origin
	var a := bones.get_bone_rest(fore).origin.length()
	var b := bones.get_bone_rest(hand).origin.length()
	var to := target-from
	var d := clampf(to.length(),absf(a-b)+0.01,a+b-0.005)
	var along := to.normalized()
	out = (out-along*out.dot(along)).normalized()
	var x := (a*a-b*b+d*d)/(2.0*d)
	aim(bones,up,fore,from+along*x+out*sqrt(maxf(0.0,a*a-x*x)))
	aim(bones,fore,hand,target)

# Turns a bone so that its child ends up at the point.
static func aim(bones: Skeleton3D, bone: int, child: int, at: Vector3) -> void:
	var now := bones.get_bone_global_pose(bone)
	var is_at := bones.get_bone_global_pose(child).origin-now.origin
	var want := at-now.origin
	if is_at.length() < 0.001 or want.length() < 0.001: return
	var add := Basis(Quaternion(is_at.normalized(),want.normalized()))
	var above := bones.get_bone_global_pose(bones.get_bone_parent(bone)).basis.orthonormalized()
	bones.set_bone_pose_rotation(bone,((above.inverse()*add*above).get_rotation_quaternion()*bones.get_bone_pose_rotation(bone)).normalized())

# Turns a bone with nothing below it, so that it points along the direction.
static func point(bones: Skeleton3D, bone: int, dir: Vector3) -> void:
	var now := bones.get_bone_global_pose(bone).basis.orthonormalized()
	var above := bones.get_bone_global_pose(bones.get_bone_parent(bone)).basis.orthonormalized()
	var add := Basis(Quaternion(now.y.normalized(),dir.normalized()))
	bones.set_bone_pose_rotation(bone,((above.inverse()*add*above).get_rotation_quaternion()*bones.get_bone_pose_rotation(bone)).normalized())
