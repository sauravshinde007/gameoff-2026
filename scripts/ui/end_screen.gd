class_name EndScreen
extends CanvasLayer
## "Shift complete" screen with the shift report. Shown by main.gd when the shift ends.

signal restart_requested
## The player picked "Start Day N" on a story day's end screen.
signal next_day_requested(day_number: int)

@export var time_text: String = "2:00 PM"
@export var title_text: String = "SHIFT COMPLETE"
@export_multiline var closing_text: String = "The shift is over."
@export var fade_seconds: float = 1.5

@onready var content: Control = %Content
@onready var time_label: Label = %TimeLabel
@onready var title_label: Label = %TitleLabel
@onready var closing_label: Label = %ClosingLabel
@onready var restart_button: Button = %RestartButton
@onready var quit_button: Button = %QuitButton

## Gets focus when the screen shows (the next-day button if there is one).
var _focus_button: Button


func _ready() -> void:
	visible = false
	var screen_font: Font = preload("res://assets/fonts/screen_font.tres")
	var text_font: Font = preload("res://assets/fonts/subtitle_font.tres")
	time_label.add_theme_font_override("font", screen_font)
	title_label.add_theme_font_override("font", screen_font)
	closing_label.add_theme_font_override("font", text_font)
	time_label.text = time_text
	title_label.text = title_text
	closing_label.text = closing_text
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


## Story day ending: new title and a "Start Day N" button, disabled ("Day N coming") until
## that day exists in SaveGame.DAYS.
func set_day_complete(title: String, next_day: int) -> void:
	title_label.text = title
	var next_button: Button = Button.new()
	var exists: bool = SaveGame.DAYS.has(next_day)
	next_button.text = ("Start Day %d" if exists else "Day %d coming") % next_day
	next_button.disabled = not exists
	if exists:
		next_button.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			next_day_requested.emit(next_day))
		_focus_button = next_button
	next_button.custom_minimum_size = restart_button.custom_minimum_size
	next_button.add_theme_font_size_override("font_size", 28)
	restart_button.get_parent().add_child(next_button)
	restart_button.get_parent().move_child(next_button, 0)


func show_screen(report: Dictionary = {}) -> void:
	if not report.is_empty():
		closing_label.text = ShiftReport.to_text(report)
	visible = true
	content.modulate.a = 0.0
	create_tween().tween_property(content, "modulate:a", 1.0, fade_seconds)
	(_focus_button if _focus_button != null else restart_button).grab_focus()


func _on_restart_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	restart_requested.emit()


func _on_quit_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	get_tree().quit()
