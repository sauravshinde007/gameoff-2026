extends Node
## Plays a DialogueData line by line. UI (DialogueBox) listens to the signals and draws.

signal dialogue_started(id: StringName)
signal line_shown(speaker: String, text: String)
signal choices_shown(options: PackedStringArray)
## choice = picked index, or -1 if the dialogue had no choices.
signal dialogue_finished(id: StringName, choice: int)

## Who the player is talking to (an NPC), or null (phone, notes). The player's camera keeps it centred.
var focus_target: Node3D = null

const LOW_BELOW: int = 40
const HIGH_ABOVE: int = 70

var _data: DialogueData = null
## The data's lines that pass their conditions, filtered when the dialogue starts.
var _lines: Array[DialogueLine] = []
var _index: int = -1
var _waiting_for_choice: bool = false


func is_active() -> bool:
	return _data != null


## `focus`: the NPC speaking, so the camera can keep them in view until the dialogue ends.
func start(data: DialogueData, focus: Node3D = null) -> void:
	if _data != null or data == null:
		return
	_data = data
	_lines = _filter_lines(data)
	focus_target = focus
	_index = -1
	_waiting_for_choice = false
	dialogue_started.emit(data.id)
	advance()


func advance() -> void:
	if _data == null or _waiting_for_choice:
		return
	_index += 1
	if _index < _lines.size():
		var line: DialogueLine = _lines[_index]
		line_shown.emit(line.speaker, line.text)
	elif not _data.choices.is_empty():
		_waiting_for_choice = true
		choices_shown.emit(_data.choices)
	else:
		_finish(-1)


## Skips the rest of the lines. A dialogue with choices jumps to them (the player still decides).
func skip() -> void:
	if _data == null or _waiting_for_choice:
		return
	if _data.choices.is_empty():
		_finish(-1)
	else:
		_index = _lines.size() - 1
		advance()


func choose(index: int) -> void:
	if _data == null or not _waiting_for_choice:
		return
	if index < 0 or index >= _data.choices.size():
		return
	_finish(index)


## Average satisfaction of the guests in the motel as a DialogueLine.Band. MID when nobody is here.
func current_band() -> DialogueLine.Band:
	var avg: int = GuestManager.get_average_satisfaction()
	if avg < 0:
		return DialogueLine.Band.MID
	if avg < LOW_BELOW:
		return DialogueLine.Band.LOW
	if avg > HIGH_ABOVE:
		return DialogueLine.Band.HIGH
	return DialogueLine.Band.MID


func _filter_lines(data: DialogueData) -> Array[DialogueLine]:
	var band: DialogueLine.Band = current_band()
	var out: Array[DialogueLine] = []
	for line: DialogueLine in data.lines:
		if line.satisfaction_band != DialogueLine.Band.ANY and line.satisfaction_band != band:
			continue
		if line.required_flag != &"" and not EventManager.has_flag(line.required_flag):
			continue
		out.append(line)
	return out


func reset() -> void:
	_lines = []
	_data = null
	focus_target = null
	_index = -1
	_waiting_for_choice = false


func _finish(choice: int) -> void:
	var id: StringName = _data.id
	reset()
	dialogue_finished.emit(id, choice)
