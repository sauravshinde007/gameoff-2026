class_name TaskList
extends CanvasLayer
## Top-left task list. Standing rules (is_rule) are not shown here; they live in the manager's note.
## A completed task turns green, then slides out to the left and the rows below move up.
## When no real task is open, a generic standing duty ("Look after the motel.") is shown instead,
## so the list is never empty during a shift. It is not a task: it is never counted or completed.
## Only `max_visible` tasks are shown at once; the rest wait in a queue (the header shows how many)
## and move up as tasks are done. Order: urgent, then high-priority, then list order.

const BULLET: String = "• "

## Tasks shown at once (one: the rest wait in the queue, most important first).
@export var max_visible: int = 1
@export var row_width: float = 560.0
@export var font_size: int = 26
@export var done_color: Color = Color(0.56, 0.83, 0.56)
## How long the green "done" row stays before sliding out.
@export var done_hold_seconds: float = 0.7
@export var failed_color: Color = Color(0.9, 0.35, 0.3)
@export var urgent_color: Color = Color(1.0, 0.8, 0.35)
@export var slide_seconds: float = 0.45
@export var collapse_seconds: float = 0.25
@export_group("Generic duties")
## Shown, one at a time, while there is no open task.
@export var generic_duties: PackedStringArray = PackedStringArray([
		"Look after the motel.",
		"Serve the guests.",
		"Keep an eye on the front desk.",
		"Check on the guests.",
		"Keep the motel tidy.",
])
## While nothing else is open, the generic duty changes this often.
@export var generic_rotate_seconds: float = 45.0

@onready var panel: PanelContainer = %Panel
@onready var box: VBoxContainer = %Box
@onready var header: Label = %Header

## task id -> row wrapper (a plain Control, so its label can be moved freely inside the list).
var _rows: Dictionary[StringName, Control] = {}
var _header_text: String = ""
var _queued: int = 0
var _generic_row: Control
var _generic_index: int = 0
var _generic_timer: Timer


func _ready() -> void:
	# No box: text sits straight on the scene with an outline, objective-HUD style.
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_header_text = header.text
	_generic_timer = Timer.new()
	_generic_timer.wait_time = maxf(generic_rotate_seconds, 1.0)
	_generic_timer.timeout.connect(_rotate_generic)
	add_child(_generic_timer)
	TaskManager.tasks_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return  # the scene is closing (StoryDirector reloads the default tasks on exit)
	panel.visible = TaskManager.is_active()
	for t: TaskData in TaskManager.get_tasks():
		if t.is_rule:
			continue
		if (TaskManager.is_completed(t.id) or TaskManager.is_failed(t.id)) and _rows.has(t.id):
			_slide_out(t.id, TaskManager.is_failed(t.id))
	var shown: Array[TaskData] = _pick_shown()
	var shown_ids: Dictionary[StringName, bool] = {}
	for t: TaskData in shown:
		shown_ids[t.id] = true
	# Rows no longer picked go back to the queue (or their task was removed): no done animation.
	for id: StringName in _rows.keys():
		if not shown_ids.has(id):
			_remove_row(_rows[id])
			_rows.erase(id)
	for t: TaskData in shown:
		if not _rows.has(t.id):
			_add_row(t)
	_update_generic(shown.is_empty())
	_update_header()


## Open tasks to show: every urgent one, then high-priority, then the rest in list order,
## up to max_visible. The others are counted as queued.
func _pick_shown() -> Array[TaskData]:
	var urgent: Array[TaskData] = []
	var high: Array[TaskData] = []
	var normal: Array[TaskData] = []
	for t: TaskData in TaskManager.get_tasks():
		if not TaskManager.is_open(t.id):
			continue
		if t.priority == TaskData.Priority.URGENT:
			urgent.append(t)
		elif t.high_priority:
			high.append(t)
		else:
			normal.append(t)
	var out: Array[TaskData] = []
	for t: TaskData in urgent + high + normal:
		if out.size() >= max_visible:
			break
		out.append(t)
	_queued = urgent.size() + high.size() + normal.size() - out.size()
	return out


func _add_row(task: TaskData) -> void:
	var wrapper: Control = _make_row("%s%s" % [BULLET, _row_text(task)],
			urgent_color if task.priority == TaskData.Priority.URGENT else Color.WHITE)
	if task.priority == TaskData.Priority.URGENT or task.high_priority:
		box.move_child(wrapper, 1)  # straight under the header
	_rows[task.id] = wrapper


## A list row: a plain Control wrapping one outlined label, added to the box.
func _make_row(text: String, color: Color = Color.WHITE) -> Control:
	var wrapper: Control = Control.new()
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.custom_minimum_size = Vector2(row_width, font_size + 10)
	var label: Label = Label.new()
	label.name = "Label"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = row_width
	label.text = text
	if color != Color.WHITE:
		label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	wrapper.add_child(label)
	box.add_child(wrapper)
	_fit_row_height.call_deferred(wrapper, label)
	return wrapper


## Wait a frame so the wrapped text has its real height.
func _fit_row_height(wrapper: Control, label: Label) -> void:
	await get_tree().process_frame
	if is_instance_valid(wrapper) and is_instance_valid(label):
		wrapper.custom_minimum_size.y = label.get_combined_minimum_size().y


## Shows the generic duty while there is nothing real to show, and removes it as soon as there is.
func _update_generic(needed: bool) -> void:
	needed = needed and TaskManager.is_active() and not generic_duties.is_empty()
	if needed and _generic_row == null:
		_generic_row = _make_row("%s%s" % [BULLET, generic_duties[_generic_index % generic_duties.size()]])
		_generic_timer.start()
	elif not needed and _generic_row != null:
		_remove_row(_generic_row)
		_generic_row = null
		_generic_timer.stop()


func _rotate_generic() -> void:
	if _generic_row == null or generic_duties.size() < 2:
		return
	_generic_index = (_generic_index + 1) % generic_duties.size()
	var label: Label = _generic_row.get_node("Label")
	label.text = "%s%s" % [BULLET, generic_duties[_generic_index]]


func _row_text(task: TaskData) -> String:
	var text: String = task.text
	if task.priority == TaskData.Priority.URGENT:
		text = "! " + text
	if task.deadline_minute > 0:
		text += " (by %s)" % ShiftManager.format_minute(task.deadline_minute)
	return text


func _slide_out(id: StringName, failed: bool = false) -> void:
	var wrapper: Control = _rows[id]
	_rows.erase(id)
	var label: Label = wrapper.get_node("Label")
	label.add_theme_color_override("font_color", failed_color if failed else done_color)
	var tween: Tween = create_tween()
	tween.tween_interval(done_hold_seconds)
	tween.set_parallel(true)
	tween.tween_property(label, "position:x", -(row_width + 80.0), slide_seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(label, "modulate:a", 0.0, slide_seconds)
	tween.chain().tween_property(wrapper, "custom_minimum_size:y", 0.0, collapse_seconds)
	tween.chain().tween_callback(_remove_row.bind(wrapper))


func _remove_row(wrapper: Control) -> void:
	box.remove_child(wrapper)
	wrapper.queue_free()
	_update_header()


## Header only shows while at least one row (including one that is leaving) is in the list.
func _update_header() -> void:
	header.visible = box.get_child_count() > 1
	header.text = _header_text
