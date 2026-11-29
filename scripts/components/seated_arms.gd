class_name SeatedArms
extends SkeletonModifier3D
## The model's only "sit" animation holds both arms out in front. Added as a child of the
## Skeleton3D, this turns the arms down after the animation so the hands rest on the lap.
## Rotations are in skeleton space (X = the character's left-right axis, + = down).

@export var upper_arm_bones: PackedStringArray = PackedStringArray(["arm_l", "arm_r"])
@export var forearm_bones: PackedStringArray = PackedStringArray(["forearm_l", "forearm_r"])
@export var upper_arm_pitch_degrees: float = 45.0
@export var forearm_pitch_degrees: float = -40.0
## Turns the upper arms in towards the body (left arm by +, right arm by -).
@export var upper_arm_inward_degrees: float = 8.0


func _process_modification() -> void:
	var skel: Skeleton3D = get_skeleton()
	if skel == null:
		return
	for i: int in upper_arm_bones.size():
		var side: float = 1.0 if i == 0 else -1.0
		var inward: Basis = Basis(Vector3.UP, deg_to_rad(upper_arm_inward_degrees) * -side)
		_turn(skel, upper_arm_bones[i], inward * Basis(Vector3.RIGHT, deg_to_rad(upper_arm_pitch_degrees)))
	for bone: String in forearm_bones:
		_turn(skel, bone, Basis(Vector3.RIGHT, deg_to_rad(forearm_pitch_degrees)))


func _turn(skel: Skeleton3D, bone_name: String, turn: Basis) -> void:
	var bone: int = skel.find_bone(bone_name)
	if bone < 0:
		return
	var global_pose: Transform3D = skel.get_bone_global_pose(bone)
	var turned: Transform3D = Transform3D(turn * global_pose.basis, global_pose.origin)
	var parent: int = skel.get_bone_parent(bone)
	var parent_pose: Transform3D = skel.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
	var local: Transform3D = parent_pose.affine_inverse() * turned
	skel.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())
