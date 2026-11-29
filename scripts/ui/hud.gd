extends CanvasLayer

## Carried-item icon size in pixels (the 16x16 art drawn at 3x).
const CARRY_ICON_SIZE: int = 48

@export var default_message_seconds: float = 2.5

@onready var prompt_label: Label = $PromptLabel
@onready var message_label: Label = $MessageLabel
@onready var carry_box: HBoxContainer = $CarryBox
@onready var interact_hint: Control = $InteractHint
@onready var key_cap: PanelContainer = $InteractHint/KeyCap

var _message_tween: Tween


func _ready() -> void:
	add_to_group("hud")
	set_prompt("")
	message_label.visible = false
	InventoryManager.carry_changed.connect(_refresh_carry)
	_refresh_carry()


## Prompt text sits under the crosshair; the "Interact [E]" key hint shows bottom-right.
func set_prompt(text: String) -> void:
	prompt_label.visible = not text.is_empty()
	prompt_label.text = text
	interact_hint.visible = not text.is_empty()


## Props call this via get_tree().call_group("hud", "show_message", text).
func show_message(text: String, seconds: float = -1.0) -> void:
	if seconds < 0.0:
		seconds = default_message_seconds
	if _message_tween != null:
		_message_tween.kill()
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true
	_message_tween = create_tween()
	_message_tween.tween_interval(seconds)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	_message_tween.tween_callback(message_label.hide)


## One chip per carried item: its icon and the number carried, in the same box style as the
## Interact key cap.
func _refresh_carry() -> void:
	for c: Node in carry_box.get_children():
		carry_box.remove_child(c)
		c.queue_free()
	for it: SupplyItem in InventoryManager.get_items():
		var n: int = InventoryManager.get_carried(it.id)
		if n > 0:
			carry_box.add_child(_make_carry_chip(it, n))


func _make_carry_chip(item: SupplyItem, count: int) -> Control:
	var chip: PanelContainer = PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", key_cap.get_theme_stylebox("panel"))
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	chip.add_child(row)
	var icon: TextureRect = TextureRect.new()
	icon.texture = item.icon
	icon.custom_minimum_size = Vector2(CARRY_ICON_SIZE, CARRY_ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var number: Label = Label.new()
	number.text = "x%d" % count
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 28)
	number.add_theme_constant_override("outline_size", 8)
	number.add_theme_color_override("font_outline_color", Color.BLACK)
	row.add_child(number)
	chip.tooltip_text = item.display_name
	return chip
