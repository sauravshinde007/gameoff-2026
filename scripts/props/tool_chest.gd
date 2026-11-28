class_name ToolChest
extends Node3D
## Generator tool chest. Interact to open or close the lid; the tools lie in their slots inside.
## Looking inside and closing it again completes `task_id` and sets `seen_flag`.
## It holds no maintenance logic: refuelling stays in GeneratorPoint.

signal opened
signal closed

@export var task_id: StringName = &"look_tool_chest"
@export var seen_flag: StringName = &"chest_seen_day1"
@export var open_degrees: float = 105.0
@export var swing_seconds: float = 0.5
@export var open_message: String = "Every tool has its own slot. Put it all back when you're done."

@onready var lid: Node3D = $LidPivot
@onready var interactable: Interactable = $Interactable

var _is_open: bool = false
var _looked: bool = false
var _tween: Tween


func _ready() -> void:
	add_to_group(&"tool_chest")
	interactable.interacted.connect(_on_interacted)
	_refresh_prompt()


func is_open() -> bool:
	return _is_open


func _on_interacted(_by: Node) -> void:
	_set_open(not _is_open)


func _set_open(open: bool) -> void:
	_is_open = open
	if _tween != null:
		_tween.kill()
	AudioManager.play_sfx(&"door_open" if open else &"door_close", global_position)
	_tween = create_tween()
	_tween.tween_property(lid, "rotation:x", -deg_to_rad(open_degrees) if open else 0.0, swing_seconds)
	_refresh_prompt()
	if open:
		_looked = true
		get_tree().call_group("hud", "show_message", open_message)
		opened.emit()
	else:
		if _looked:
			TaskManager.complete_task(task_id)
			EventManager.set_flag(seen_flag)
		closed.emit()


func _refresh_prompt() -> void:
	interactable.prompt_text = "Close tool chest" if _is_open else "Open tool chest"
