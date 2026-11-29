class_name StoryGuestData
extends Resource
## One named story guest: who they are, when they walk in and what they say.
## Spawned by StoryDirector through GuestSpawner.spawn_story_guest().

@export var id: StringName = &""
@export var display_name: String = ""
## Scene whose child node "Model" is used as the guest's body (mr_gray.tscn, tom.tscn).
@export var model_scene: PackedScene
## Absolute shift minute (see ShiftData) the guest walks in. They wait for a free desk slot.
@export var arrival_minute: int = 0
## true = already staying when the day starts (matched by display_name). arrival_minute is then
## the minute they come down to check out.
@export var preexisting: bool = false
## Kept free for this guest from the start of the day until they are given a room (0 = none).
## Phone bookings and random guests cannot be put in it.
@export var held_room: int = 0
## Minutes after check-in that they come to the desk to check out. 0 = they stay.
@export var stay_minutes: int = 0
## Body tint when model_scene is empty (the plain guest model).
@export var tint: Color = Color.WHITE
## Id of an event whose phone call is this guest booking ahead. When that call ends, a
## reservation is made and the guest arrives for it at arrival_minute (not as a walk-in).
## Empty = walk-in.
@export var booking_event: StringName = &""
## A second person (plain model, no record or dialogue of their own) follows the guest about.
@export var has_companion: bool = false
@export var companion_tint: Color = Color.WHITE
## Room the guest asks for by number (0 = any). The room is held back until they arrive and the
## computer refuses any other room for them.
@export var requested_room: int = 0
@export_group("Dialogue")
@export var dialogue_ask: DialogueData
@export var dialogue_remind_room: DialogueData
@export var dialogue_remind_key: DialogueData
@export var dialogue_handover: DialogueData
@export var dialogue_checkout: DialogueData
@export_group("Effects")
## Paid once as income when the key is handed over. 0 = none.
@export var tip: int = 0
## >= 0 pins satisfaction at this value whatever the player does.
@export var locked_satisfaction: int = -1
## Never walks in to check out on their own.
@export var persistent: bool = true
@export_group("Choices in dialogue_ask")
## One entry per choice of dialogue_ask: the flag set (may be empty), the satisfaction change,
## and the reply.
@export var choice_flags: PackedStringArray = PackedStringArray()
@export var choice_satisfaction: PackedInt32Array = PackedInt32Array()
@export var choice_replies: Array[DialogueData] = []
