class_name ToolChest
extends Node3D
## Generator tool chest. Interact to open or close the lid; the tools lie in their slots inside.
## Looking inside and closing it again completes `task_id` and sets `seen_flag`.
## While the generator is stalled the open chest offers "Take the tools" (carry item `tools`).
## Carrying them, the open chest offers "Put the tools back": every tool returns to its slot and
## closing the lid then completes `return_task_id`. A story day can leave the tools out of their
## slots and some missing (set_disturbed); a missing tool found later comes back with hand_back().
## It holds no maintenance logic: refuelling and repair stay in GeneratorPoint.

signal opened
signal closed
signal tools_taken
## The carried tools went back into their slots.
signal tools_returned
## A tool that was missing was put back in its slot.
signal tool_restored(slot: int)

## Tool mesh node names (under Tools) per slot, in slot order.
const SLOT_TOOLS: Array = [
	["HammerHandle", "HammerHead"], ["WrenchShaft", "WrenchHead"],
	["ScrewdriverHandle", "ScrewdriverShaft"], ["PliersA", "PliersB", "PliersJaw"], ["TorchBody"]]
const SLOT_NAMES: PackedStringArray = ["hammer", "wrench", "screwdriver", "pliers", "torch"]

@export var task_id: StringName = &"look_tool_chest"
@export var seen_flag: StringName = &"chest_seen_day1"
@export var return_task_id: StringName = &"return_tools"
@export var tools_item: StringName = &"tools"
@export var open_degrees: float = 105.0
@export var swing_seconds: float = 0.5
@export var open_message: String = "Every tool has its own slot. Put it all back when you're done."

@onready var lid: Node3D = $LidPivot
@onready var interactable: Interactable = $Interactable
@onready var tools_root: Node3D = $Tools

var _is_open: bool = false
var _looked: bool = false
var _tween: Tween
## The tools are in the chest (not carried by the player).
var _tools_in: bool = true
## Slots whose tool is gone (hidden). A found one waits in _found until it is put back.
var _missing: Dictionary[int, bool] = {}
var _found: Dictionary[int, bool] = {}
## Tools were put back during this opening: closing completes return_task_id.
var _returned_this_open: bool = false
## Shown once, on the first opening, instead of open_message (story: the tools were disturbed).
var _disturbed_message: String = ""
## Tool node name -> its tidy transform in the slot.
var _home: Dictionary[String, Transform3D] = {}


func _ready() -> void:
	add_to_group(&"tool_chest")
	for slot: Array in SLOT_TOOLS:
		for tool_name: String in slot:
			var tool_node: Node3D = tools_root.get_node_or_null(tool_name) as Node3D
			if tool_node != null:
				_home[tool_name] = tool_node.transform
	interactable.interacted.connect(_on_interacted)
	InventoryManager.carry_changed.connect(_refresh_prompt)
	_connect_generator.call_deferred()
	_refresh_prompt()


func _connect_generator() -> void:
	var gen: GeneratorPoint = get_tree().get_first_node_in_group(&"generator") as GeneratorPoint
	if gen != null:
		gen.power_changed.connect(_refresh_prompt)


func is_open() -> bool:
	return _is_open


func tools_in_chest() -> bool:
	return _tools_in


## Story: the tools lie out of their slots and the given slots' tools are missing.
## `message` is Amy's line the first time she opens the chest.
func set_disturbed(missing_slots: PackedInt32Array, message: String) -> void:
	_disturbed_message = message
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2
	for i: int in SLOT_TOOLS.size():
		if missing_slots.has(i):
			_missing[i] = true
		# Each tool is shoved sideways and turned, as if dropped back in a hurry.
		var shift: Vector3 = Vector3(rng.randf_range(-0.09, 0.09), 0.0, rng.randf_range(-0.07, 0.07))
		var turn: float = rng.randf_range(-1.1, 1.1)
		for tool_name: String in SLOT_TOOLS[i]:
			var tool_node: Node3D = tools_root.get_node_or_null(tool_name) as Node3D
			if tool_node == null:
				continue
			var t: Transform3D = _home[tool_name]
			t.origin = Vector3(t.origin.x + shift.x, t.origin.y + 0.012, t.origin.z + shift.z)
			tool_node.transform = Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * t
			tool_node.visible = not _missing.has(i)


## A missing tool was found. It goes back in its slot with the next "put back".
func hand_back(slot: int) -> void:
	if _missing.has(slot):
		_found[slot] = true
		_refresh_prompt()


func is_missing(slot: int) -> bool:
	return _missing.has(slot) and not _found.has(slot)


func _on_interacted(_by: Node) -> void:
	if not _is_open:
		_set_open(true)
		return
	if InventoryManager.has_carried(tools_item):
		_put_back()
	elif _tools_in and not _found.is_empty():
		_put_back_found()
	elif _tools_in and _take_allowed():
		_take()
	else:
		_set_open(false)


func _take_allowed() -> bool:
	var gen: GeneratorPoint = get_tree().get_first_node_in_group(&"generator") as GeneratorPoint
	return gen != null and gen.is_stalled()


func _take() -> void:
	var err: String = InventoryManager.take(tools_item, 1)
	if err != "":
		get_tree().call_group("hud", "show_message", err)
		return
	_tools_in = false
	tools_root.visible = false
	AudioManager.play_sfx(&"key_pickup", global_position)
	get_tree().call_group("hud", "show_message", "You take the tools.")
	_refresh_prompt()
	tools_taken.emit()


## Every carried tool goes back in its own slot, tidy. Found tools come back too.
func _put_back() -> void:
	if not InventoryManager.consume_carried({tools_item: 1}):
		return
	_tools_in = true
	tools_root.visible = true
	for slot: int in _found:
		_missing.erase(slot)
		tool_restored.emit(slot)
	_found.clear()
	_tidy()
	_returned_this_open = true
	AudioManager.play_sfx(&"item_drop", global_position)
	var gone: PackedStringArray = PackedStringArray()
	for slot: int in _missing:
		gone.append(SLOT_NAMES[slot])
	var text: String = "Every tool back in its slot." if gone.is_empty() \
			else "Tools back in their slots. The %s slot is still empty." % ", ".join(gone)
	get_tree().call_group("hud", "show_message", text)
	_refresh_prompt()
	tools_returned.emit()


func _put_back_found() -> void:
	for slot: int in _found:
		_missing.erase(slot)
		tool_restored.emit(slot)
		get_tree().call_group("hud", "show_message", "The %s goes back in its slot." % SLOT_NAMES[slot])
	_found.clear()
	_tidy()
	AudioManager.play_sfx(&"item_drop", global_position)
	_refresh_prompt()


func _tidy() -> void:
	for i: int in SLOT_TOOLS.size():
		for tool_name: String in SLOT_TOOLS[i]:
			var tool_node: Node3D = tools_root.get_node_or_null(tool_name) as Node3D
			if tool_node != null:
				tool_node.transform = _home[tool_name]
				tool_node.visible = not _missing.has(i)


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
		var text: String = open_message
		if _disturbed_message != "":
			text = _disturbed_message
			_disturbed_message = ""
		get_tree().call_group("hud", "show_message", text)
		opened.emit()
	else:
		if _looked:
			TaskManager.complete_task(task_id)
			EventManager.set_flag(seen_flag)
		if _returned_this_open:
			_returned_this_open = false
			TaskManager.complete_task(return_task_id)
		closed.emit()


func _refresh_prompt() -> void:
	if not is_node_ready():
		return
	if not _is_open:
		interactable.prompt_text = "Open tool chest"
	elif InventoryManager.has_carried(tools_item):
		interactable.prompt_text = "Put the tools back"
	elif _tools_in and not _found.is_empty():
		interactable.prompt_text = "Put the %s back" % SLOT_NAMES[_found.keys()[0]]
	elif _tools_in and _take_allowed():
		interactable.prompt_text = "Take the tools"
	else:
		interactable.prompt_text = "Close tool chest"
