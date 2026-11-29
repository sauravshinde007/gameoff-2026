class_name GeneratorPoint
extends Node3D
## The motel generator in the rear yard. Fuel drains with shift time. At the low level a refuel
## task appears (one at a time). At the critical level the ice machine and coffee maker stop
## working until the player pours in a carried fuel can.

signal fuel_changed(percent: float)
## Emitted when the power (ice / coffee) state flips: critical fuel, or a stall.
signal power_changed()
## A stalled generator was repaired with the tools.
signal repaired()

const FUEL_ITEM: StringName = &"fuel"
const TOOLS_ITEM: StringName = &"tools"
const REPAIR_TASK_ID: StringName = &"repair_generator"

@export var tuning: SimTuning = preload("res://data/sim/sim_tuning.tres")
@export var point_size: Vector3 = Vector3(2.0, 1.4, 2.0)
## Regular duty completed the first time the player checks the generator.
@export var check_task_id: StringName = &"check_generator"

@onready var interactable: Interactable = $Interactable
@onready var shape: CollisionShape3D = $Interactable/CollisionShape3D

var _fuel: float = 100.0
var _last_minute: int = 0
var _task_id: StringName = &""
var _task_count: int = 0
var _was_critical: bool = false
## Stalled (story): the engine has stopped, no power, and it needs the tools to restart.
var _stalled: bool = false
var _repairing: bool = false


func _ready() -> void:
	add_to_group(&"generator")
	var box: BoxShape3D = BoxShape3D.new()
	box.size = point_size
	shape.shape = box
	shape.position = Vector3(0.0, point_size.y * 0.5, 0.0)
	_fuel = tuning.generator_start_fuel
	_last_minute = ShiftManager.get_minute()
	ShiftManager.time_changed.connect(_on_time_changed)
	InventoryManager.carry_changed.connect(_refresh_prompt)
	interactable.interacted.connect(_on_interacted)
	_refresh_prompt()


func get_fuel() -> float:
	return _fuel


func is_low() -> bool:
	return _fuel <= tuning.generator_low_fuel


func is_critical() -> bool:
	return _fuel <= tuning.generator_critical_fuel


func is_stalled() -> bool:
	return _stalled


## Power for the ice machine and coffee maker: fuel above critical and the engine running.
func has_power() -> bool:
	return not is_critical() and not _stalled


## The engine stops (story: a breakdown). No power and no fuel drain until it is repaired with
## carried tools. Adds the repair task.
func stall(message: String = "The generator has stalled. Ice and coffee are off.") -> void:
	if _stalled:
		return
	_stalled = true
	AudioManager.play_sfx(&"light_off", global_position)
	_say(message)
	var task: TaskData = TaskData.new()
	task.id = REPAIR_TASK_ID
	task.text = "Repair the generator (tools are in the chest)"
	task.category = &"maintenance"
	task.priority = TaskData.Priority.URGENT
	TaskManager.add_task(task)
	_refresh_prompt()
	power_changed.emit()


func _on_time_changed(minute: int) -> void:
	var elapsed: int = minute - _last_minute
	_last_minute = minute
	if elapsed <= 0 or not ShiftManager.running or _stalled:
		return
	_set_fuel(_fuel - tuning.generator_drain_per_hour * float(elapsed) / 60.0)


func _set_fuel(value: float) -> void:
	var was_low: bool = is_low()
	_fuel = clampf(value, 0.0, 100.0)
	fuel_changed.emit(_fuel)
	_refresh_prompt()
	if is_low() and not was_low:
		_say("The generator is running low on fuel.")
	_update_task()
	var critical: bool = is_critical()
	if critical != _was_critical:
		_was_critical = critical
		if critical:
			_say("The generator is almost empty. Ice and coffee are off.")
		power_changed.emit()


## One open task while low; it completes once fuel is back above the low level.
func _update_task() -> void:
	if is_low():
		if _task_id == &"" or not TaskManager.is_open(_task_id):
			_task_count += 1
			_task_id = StringName("refuel_generator_%d" % _task_count)
			var task: TaskData = TaskData.new()
			task.id = _task_id
			task.text = "Refuel the generator"
			task.category = &"maintenance"
			task.priority = TaskData.Priority.URGENT
			TaskManager.add_task(task)
	elif _task_id != &"":
		TaskManager.complete_task(_task_id)
		_task_id = &""


func _refresh_prompt() -> void:
	if _stalled:
		interactable.prompt_text = "Repair generator" if InventoryManager.has_carried(TOOLS_ITEM) \
				else "Generator (stalled)"
		return
	var text: String = "Generator (fuel %d%%)" % int(round(_fuel))
	if InventoryManager.has_carried(FUEL_ITEM):
		text = "Refuel generator (fuel %d%%)" % int(round(_fuel))
	interactable.prompt_text = text


func _say(text: String) -> void:
	get_tree().call_group("hud", "show_message", text)


func _on_interacted(_by: Node) -> void:
	TaskManager.complete_task(check_task_id)
	if _stalled:
		_try_repair()
		return
	if _fuel >= 100.0:
		_say("The generator is full.")
		return
	if not InventoryManager.has_carried(FUEL_ITEM):
		_say("Generator fuel: %d%%. Need a fuel can from storage." % int(round(_fuel)))
		return
	if not InventoryManager.consume_carried({FUEL_ITEM: 1}):
		return
	_set_fuel(_fuel + tuning.generator_fuel_per_can)
	AudioManager.play_sfx(&"door_close", global_position)
	_say("Generator refuelled: %d%%." % int(round(_fuel)))


func _try_repair() -> void:
	if _repairing:
		return
	if not InventoryManager.has_carried(TOOLS_ITEM):
		_say("It won't start. The tools are in the chest by the generator.")
		return
	_repairing = true
	WorkTransition.run(get_tree(), "Repairing the generator...", tuning.repair_seconds, _finish_repair)


## Tools stay in hand: they still have to go back in the chest.
func _finish_repair() -> void:
	_repairing = false
	_stalled = false
	TaskManager.complete_task(REPAIR_TASK_ID)
	_refresh_prompt()
	power_changed.emit()
	_say("The generator coughs and runs again.")
	repaired.emit()
