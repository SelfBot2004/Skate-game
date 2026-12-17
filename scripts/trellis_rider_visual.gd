extends Node3D
## Board-relative visual only. No collision, controls, or contact queries.
const ASSETS := [
	"",
	"res://models/skaters/trellis-skater.glb",
	"res://models/skaters/trellis-goth.glb",
	"res://models/skaters/trellis-laila.glb",
]
const STANCE_YAW := deg_to_rad(78.0)
const GRIP_Y := -0.164

var _rig: Skeleton3D
var _bone: Dictionary = {}
var _rests: Array[Transform3D] = []
var _feet: Array[Vector3] = []
var _stance := Basis(Vector3.UP, STANCE_YAW)
var _motion := 0.0
var _crouch := 0.0
var _lean := 0.0

func configure(preset: int) -> bool:
	if preset <= 0 or preset >= ASSETS.size() or not ResourceLoader.exists(ASSETS[preset]):
		return false
	var packed := load(ASSETS[preset]) as PackedScene
	if packed == null:
		return false
	var model := packed.instantiate()
	add_child(model)
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	if rigs.size() != 1:
		return false
	_rig = rigs[0] as Skeleton3D
	if not _rig.transform.is_equal_approx(Transform3D.IDENTITY):
		return false
	for bone_name: String in ["pelvis", "chest", "head", "shoulder_l", "shoulder_r",
			"elbow_l", "elbow_r", "hip_l", "hip_r", "knee_l", "knee_r", "ankle_l", "ankle_r"]:
		var index := _rig.find_bone(bone_name)
		if index < 0:
			return false
		_bone[bone_name] = index
	for i in _rig.get_bone_count():
		_rests.append(_rig.get_bone_global_rest(i))
	var left := _rests[_bone["ankle_l"]].origin
	var right := _rests[_bone["ankle_r"]].origin
	# Feet straddle the board length, heels slightly offset across the grip.
	# These meshes share the 0.027m sole plane at rest.
	var left_board := Vector3(-0.016, GRIP_Y + left.y - 0.027, 0.175)
	var right_board := Vector3(-0.027, GRIP_Y + right.y - 0.027, -0.175)
	_feet.assign([_stance.inverse() * left_board, _stance.inverse() * right_board])
	basis = _stance
	reset_pose()
	return true

func reset_pose() -> void:
	_motion = 0.0
	_crouch = 0.0
	_lean = 0.0
	_apply_pose()

func follow(delta: float, steer: float, throttle: float, rolling: bool, airborne_s: float) -> void:
	if not is_instance_valid(_rig):
		return
	var activity := clampf(absf(throttle), 0.0, 1.0)
	var crouch_target := (0.023 + 0.026 * activity) if rolling else 0.09 * smoothstep(0.0, 0.17, airborne_s)
	var lean_target := clampf(steer, -1.0, 1.0) * 0.08 if rolling else 0.0
	var blend := 1.0 - exp(-12.0 * delta)
	_crouch = lerpf(_crouch, crouch_target, blend)
	_lean = lerpf(_lean, lean_target, blend)
	_motion = lerpf(_motion, activity, blend)
	_apply_pose()

func _apply_pose() -> void:
	var pelvis: int = _bone["pelvis"]
	var shift := Vector3(0, -0.21 - _crouch, -0.035)
	_rig.set_bone_pose_position(pelvis, _rests[pelvis].origin + shift)
	_rig.set_bone_pose_rotation(_bone["chest"], Quaternion(Vector3.FORWARD, _lean) * Quaternion(Vector3.RIGHT, 0.12 + 0.11 * _crouch / 0.09))
	_rig.set_bone_pose_rotation(_bone["head"], Quaternion(Vector3.UP, -0.45))
	_rig.set_bone_pose_rotation(_bone["shoulder_l"], Quaternion(Vector3.BACK, -0.28 - 0.12 * _motion))
	_rig.set_bone_pose_rotation(_bone["shoulder_r"], Quaternion(Vector3.BACK, 0.28 + 0.12 * _motion))
	_rig.set_bone_pose_rotation(_bone["elbow_l"], Quaternion(Vector3.RIGHT, -0.18))
	_rig.set_bone_pose_rotation(_bone["elbow_r"], Quaternion(Vector3.RIGHT, -0.18))
	_leg("l", shift, _feet[0])
	_leg("r", shift, _feet[1])

func _leg(side: String, shift: Vector3, goal: Vector3) -> void:
	var hi: int = _bone["hip_" + side]
	var ki: int = _bone["knee_" + side]
	var ai: int = _bone["ankle_" + side]
	var origin := _rests[hi].origin + shift
	var thigh_rest := _rests[ki].origin - _rests[hi].origin
	var calf_rest := _rests[ai].origin - _rests[ki].origin
	var distance := clampf(goal.distance_to(origin), 0.001, thigh_rest.length() + calf_rest.length() - 0.001)
	var ray := (goal - origin).normalized()
	var bend := Vector3.BACK.slide(ray).normalized()
	var lead := (distance * distance + thigh_rest.length_squared() - calf_rest.length_squared()) / (2.0 * distance)
	var reach := sqrt(maxf(0.0, thigh_rest.length_squared() - lead * lead))
	var pivot := origin + ray * lead + bend * reach
	var thigh := Quaternion(thigh_rest.normalized(), (pivot - origin).normalized())
	var calf := Quaternion(calf_rest.normalized(), (origin + ray * distance - pivot).normalized())
	_rig.set_bone_pose_rotation(hi, thigh)
	_rig.set_bone_pose_rotation(ki, thigh.inverse() * calf)
	_rig.set_bone_pose_rotation(ai, calf.inverse())
