class_name StoryDayData
extends Resource
## Everything that makes one story day differ from the plain simulator shift.
## StoryDirector applies it; the simulator scripts stay unaware of the story.

@export var day_number: int = 1
@export var shift: ShiftData
@export var tuning: SimTuning
## Task list and the desk note text (note_title / note_text).
@export var tasks: TaskDatabase
## Timed events (scripted phone calls and the like).
@export var events: EventDatabase
## false = no scripted guest waits at the desk before the shift starts.
@export var scripted_guest_enabled: bool = true
## Id of an event with a phone call. No generated guests or calls until that call has ended.
## Empty = no wait.
@export var guests_wait_for_event: StringName = &""
## Generator tool chest (story only). null = none.
@export var tool_chest_scene: PackedScene
@export var tool_chest_position: Vector3 = Vector3(11.0, 0.0, 4.2)
@export var tool_chest_yaw_degrees: float = 0.0
## Rooms that start the day Needs Cleaning (the player cleans one).
@export var dirty_rooms: Array[int] = []
## First-use hints: kind -> one line, shown the first time the player looks at that object.
## Kinds: note, door, phone, register, key_rack, computer, cleaning, supplies, fuel, generator, chest.
@export var hints: Dictionary = {}
## Named guests that walk in at their arrival minute.
@export var story_guests: Array[StoryGuestData] = []
## true = the random guest generator stays off; random walk-ins only fill idle moments.
@export var random_guests_on_idle_only: bool = false
## Game minutes of nothing to do before the day fills the gap (0 = never).
@export var idle_trigger_minutes: int = 30
## An idle gap pulls the next scripted guest forward if they are due within this many minutes.
@export var idle_pull_window: int = 90
## Small talk for random guests: each exchange is used once. Speaker "{guest}" = the guest's name.
@export var banter: Array[DialogueData] = []
## One line a random guest says when checking out.
@export var farewell_lines: PackedStringArray = PackedStringArray()
## Rooms closed for the whole day: set Out of Service, door key-locked, key hook empty, padlocked.
@export var closed_rooms: Array[int] = []
## false = the computer's Supplies (purchases) tab is hidden.
@export var supplies_tab_enabled: bool = true
## Non-empty = the day starts with only these rooms occupied (room id -> guest name). The
## room database's default guests and bookings are dropped. Empty = use the database as is.
@export var starting_guests: Dictionary = {}
## Stock set at the start of the day (item id -> quantity). Items not listed keep their default.
@export var stock_overrides: Dictionary = {}
@export_group("Scripted requests")
## A staying guest phones with a service request at each of these shift minutes, one entry per
## request (request_types[i] at request_minutes[i]). Waits for a free phone and a guest to ask.
@export var request_minutes: PackedInt32Array = PackedInt32Array()
## Request types (see GuestManager.REQUEST_INFO): towels, pillows, coffee, ice...
@export var request_types: PackedStringArray = PackedStringArray()
@export_group("")
## Per-day story beats (one-off props, scenes and checks). Added as a child of the director.
## If its root has begin_closing_beat(), the director hands the closing beat to it.
@export var beats_scene: PackedScene
@export_group("Closing beat")
## true = once the closing chores are done, dusk falls, a thud sounds behind the closed room and
## the scare plays (at the "Check noise" spot or the gate) before the day ends.
@export var closing_beat: bool = false
## The closed room the thud comes from (its door gets the "Check noise" spot).
@export var closing_noise_room: int = 6
@export var noise_spot_scene: PackedScene
@export var scare_guest_scene: PackedScene
## Amy's reaction once her camera has turned toward the noise.
@export var noise_dialogue: DialogueData
@export var scare_dialogue: DialogueData
## Played after scare_dialogue, indexed by the choice Amy picked.
@export var scare_replies: Array[DialogueData] = []
## How far behind Amy the scare guest appears (metres).
@export var scare_distance: float = 0.55
## The room the scare guest walks into afterwards.
@export var scare_guest_room: int = 5
@export var lighting_preset: LightingPreset
## Black-screen captions after the scare: (caption, sub caption), shown in order.
@export var outro_captions: PackedStringArray = PackedStringArray()
@export var outro_sub_captions: PackedStringArray = PackedStringArray()
## Flag set when the day is complete (the future day loop reads it).
@export var complete_flag: StringName = &""
@export var end_title: String = ""
## Seated bus ride played before the day starts (Start from the title). null = none.
@export var intro_ride: BusRideData
