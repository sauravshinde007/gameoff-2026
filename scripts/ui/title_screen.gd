extends Control
## Title screen: Start fades to black, then loads the motel.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const FREE_ROAM_SCENE: String = "res://scenes/free_roam.tscn"
const BUS_RIDE_SCENE: String = "res://scenes/story/bus_ride.tscn"
const NPC_VIEWER_SCENE: String = "res://scenes/ui/npc_viewer.tscn"

@export var ambience: StringName = &"night_ambience"
@export var fade_seconds: float = 1.2

@onready var continue_button: Button = %ContinueButton
@onready var start_button: Button = %StartButton
@onready var free_roam_button: Button = %FreeRoamButton
@onready var quit_button: Button = %QuitButton
@onready var npc_viewer_button: Button = %NpcViewerButton
@onready var fade: ColorRect = %Fade

var _starting: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# VCR OSD Mono for the game title: "SUNDOWN" in white, "MOTEL" in red (set in the scene).
	var title_font: Font = preload("res://assets/fonts/pixel_font.tres")
	%TitleLabel.add_theme_font_override("font", title_font)
	%MotelLabel.add_theme_font_override("font", title_font)
	%SubtitleLabel.add_theme_font_override("font", preload("res://assets/fonts/subtitle_font.tres"))
	start_button.pressed.connect(_on_start_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	free_roam_button.pressed.connect(_on_free_roam_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	# Dev tool: only in editor/debug builds, never in the exported game.
	npc_viewer_button.visible = OS.is_debug_build()
	npc_viewer_button.pressed.connect(_on_npc_viewer_pressed)
	AudioManager.set_ambience(ambience)
	# Sign flickers more often on the title screen so it reads as a hook.
	for light: Node in get_tree().get_nodes_in_group(&"exterior_lights"):
		if light is FlickerLight and (light as FlickerLight).auto_flicker:
			(light as FlickerLight).auto_min_gap = 1.0
			(light as FlickerLight).auto_max_gap = 4.0
	var focus: Button = start_button
	var save: Dictionary = SaveGame.load_save()
	continue_button.visible = not save.is_empty()
	if not save.is_empty():
		var next_day: int = save["next_day"]
		if SaveGame.DAYS.has(next_day):
			continue_button.text = "Continue: Day %d" % next_day
			focus = continue_button
		else:
			continue_button.text = "Continue: Day %d (coming)" % next_day
			continue_button.disabled = true
	focus.grab_focus()
	fade.modulate.a = 1.0
	create_tween().tween_property(fade, "modulate:a", 0.0, fade_seconds)


## Debug builds only: F2 starts story Day 2 straight away (no save needed; Day 1 flags absent).
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if (event as InputEventKey).physical_keycode == KEY_F2 and SaveGame.DAYS.has(2):
		get_viewport().set_input_as_handled()
		SaveGame.requested_day = 2
		_fade_to(MAIN_SCENE)


## Start: Day 1, through its bus ride intro if it has one.
func _on_start_pressed() -> void:
	SaveGame.requested_day = 0
	if SaveGame.intro_ride_for(1) != null:
		SaveGame.ride_day = 1
		_fade_to(BUS_RIDE_SCENE)
	else:
		_fade_to(MAIN_SCENE)


## Continue: the saved next day, fresh at the gate, with the saved money and story flags.
func _on_continue_pressed() -> void:
	var save: Dictionary = SaveGame.load_save()
	if save.is_empty() or not SaveGame.DAYS.has(save["next_day"]):
		return
	SaveGame.requested_day = save["next_day"]
	_fade_to(MAIN_SCENE)


## Free Roam: environment-only walk-around, no tasks/clock/story.
func _on_free_roam_pressed() -> void:
	_fade_to(FREE_ROAM_SCENE)


func _fade_to(scene_path: String) -> void:
	if _starting:
		return
	_starting = true
	AudioManager.play_sfx(&"ui_click")
	var t: Tween = create_tween()
	t.tween_property(fade, "modulate:a", 1.0, fade_seconds)
	await t.finished
	get_tree().change_scene_to_file(scene_path)


func _on_npc_viewer_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	get_tree().change_scene_to_file(NPC_VIEWER_SCENE)


func _on_quit_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	get_tree().quit()
