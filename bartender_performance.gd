extends RefCounted

const REACH := 0
const LIFT := 1
const SIP := 2
const REACT := 3
const LOW := 4
const MID := 5
const NEAR := 6
const SETTLE := 7
const WIDTH := 459.0
const HEIGHT := 483.0

# Anchors mark the center of the grip on the four complete character drawings.
const GRIPS := [
	[Vector2(108, 559), Vector2(208, 309), Vector2(228, 198), Vector2(213, 349),
		Vector2(187, 543), Vector2(229, 457), Vector2(201, 233), Vector2(232, 387)],
	[Vector2(116, 545), Vector2(189, 303), Vector2(209, 215), Vector2(192, 382),
		Vector2(136, 567), Vector2(227, 497), Vector2(216, 245), Vector2(235, 393)],
	[Vector2(109, 572), Vector2(170, 337), Vector2(211, 229), Vector2(195, 391),
		Vector2(156, 536), Vector2(217, 482), Vector2(206, 254), Vector2(228, 404)],
]
const SIP_MOUTHS := [Vector2(259, 181), Vector2(233, 199), Vector2(237, 202)]
const REACH_GRIP_Y := 526.0
const FILES := ["timofey", "dmitry", "pasha"]
const TIMELINES := {
	"taste": [[0.08, -1], [0.15, REACH], [0.21, LOW], [0.27, MID], [0.35, LIFT],
		[0.43, NEAR], [0.67, SIP], [0.73, NEAR], [0.84, REACT], [0.89, SETTLE],
		[0.93, MID], [0.97, LOW], [1.01, -1]],
	"serve": [[0.055, -1], [0.13, LOW], [0.38, REACH], [0.44, LOW], [1.01, -1]],
	"shake": [[0.045, -1], [0.10, LOW], [0.17, MID], [0.84, LIFT], [0.92, MID],
		[0.97, LOW], [1.01, -1]],
	"stir": [[0.055, -1], [0.13, LOW], [0.89, MID], [0.95, LOW], [1.01, -1]],
}

var idle: TextureRect
var acting: TextureRect
var textures: Array[Texture2D] = []
var disgust: Texture2D
var skin: int
var pose := -1
var cap := preload("res://cap.gd").new()

func setup(resting: TextureRect, active: TextureRect, index: int) -> void:
	textures.clear()
	pose = -1
	idle = resting
	acting = active
	skin = index
	acting.hide()
	for i in range(GRIPS[skin].size()):
		var filename := "res://assets/%s_pose_%d.png" % [FILES[skin], i]
		textures.append(load(filename) as Texture2D if ResourceLoader.exists(filename) else null)
	var reaction := "res://assets/%s_disgust.png" % FILES[skin]
	disgust = load(reaction) as Texture2D if ResourceLoader.exists(reaction) else null

func update(action: String, phase: float, intensity: int, bad_taste := false) -> void:
	pose = _pose_at(action, phase)
	if pose < 0 or textures[pose] == null:
		pose = -1
		acting.hide()
		idle.show()
		return

	var shake := sin(phase * TAU * 4.0)
	var jitter := smoothstep(0.07, 0.27, phase) * (1.0 - smoothstep(0.80, 1.0, phase))
	var settle := sin(phase * PI) * sin(phase * PI)
	var angle := 0.0
	var shift := Vector2.ZERO
	var reach_depth := REACH_GRIP_Y - 107.0 - _point(GRIPS[skin][REACH]).y
	if pose == REACH:
		shift.y = reach_depth
	elif pose == LOW:
		shift.y = reach_depth * 0.52
	elif pose == MID:
		shift.y = reach_depth * 0.16
	match action:
		"shake":
			if pose == LIFT:
				angle = shake * jitter * 0.046
				shift += Vector2(shake * 7.0, sin(phase * TAU * 8.0) * jitter * 4.0)
		"stir":
			angle = sin(phase * TAU * 3.0) * jitter * 0.035
			shift.y += 3 * settle
		"taste":
			if pose == SIP:
				angle = -0.015 * sin(phase * TAU * 2.4)
			elif pose == REACT:
				var after := sin(clampf((phase - 0.73) / 0.11, 0.0, 1.0) * PI)
				angle = [0.038, 0.026, -0.062][intensity] * after
				shift.y = [2.0, 3.0, -6.0][intensity] * after
				if bad_taste:
					angle = -0.081 * after
					shift += Vector2(3.0, -8.0) * after
		"serve":
			shift += Vector2(-4.0 * settle, 4.0 * settle)
	acting.texture = disgust if pose == REACT and bad_taste and disgust else textures[pose]
	cap.fit(acting,skin,9 if acting.texture==disgust else pose+1)
	acting.position = idle.position + shift
	acting.rotation = angle
	idle.hide()
	acting.show()

func _pose_at(action: String, phase: float) -> int:
	for frame: Array in TIMELINES.get(action, []):
		if phase < frame[0]:
			return frame[1]
	return -1

func grip(stage: Node2D) -> Vector2:
	if pose < 0:
		return rest_at(stage)
	return stage.to_local(acting.get_global_transform() * _point(GRIPS[skin][pose]))

func rest_at(stage: Node2D) -> Vector2:
	var position := idle.position + _point(GRIPS[skin][REACH])
	var parent := idle.get_parent() as CanvasItem
	return Vector2(stage.to_local(parent.get_global_transform() * position).x, 546)

func mouth(stage: Node2D) -> Vector2:
	return stage.to_local(acting.get_global_transform() * _point(SIP_MOUTHS[skin]))

func _point(anchor: Vector2) -> Vector2:
	# All exported drawings use a 3:4 frame, like the idle portrait.
	var width := HEIGHT * 0.75
	return Vector2((WIDTH - width) * 0.5, 0) + anchor * (HEIGHT / 680.0)
