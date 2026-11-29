class_name SaveGame
extends RefCounted
## Campaign save: one autosave written when a story day is completed. The title screen's
## Continue starts the saved next day fresh at the gate (mid-day progress is not saved).
## Free Roam never reads or writes it.

const PATH: String = "user://save.cfg"
const SECTION: String = "campaign"
const VERSION: int = 1
## Day number -> its StoryDayData. Add each day here as it is built.
const DAYS: Dictionary[int, String] = {
	1: "res://data/story/day_1.tres",
	2: "res://data/story/day_2.tres",
}

## Flags that only mean something inside one shift. Never saved or restored, or the next day's
## "shift_started" would already be set and the shift could not start.
const SHIFT_FLAGS: Array[String] = ["shift_started", "shift_started_debug", "story_guests_open",
		"story_random_guests"]

## Set by the title screen's Continue; StoryDirector loads this day and clears it.
static var requested_day: int = 0
## The day the current main scene is playing after a Continue (0 = default day from the scene).
static var current_day: int = 0
## Day whose bus ride the bus scene plays next (set just before changing to it).
static var ride_day: int = 0


## The day's seated bus ride intro, or null if it has none.
static func intro_ride_for(day_number: int) -> BusRideData:
	if not DAYS.has(day_number):
		return null
	var day: StoryDayData = load(DAYS[day_number]) as StoryDayData
	return day.intro_ride if day != null else null


static func has_save() -> bool:
	return not load_save().is_empty()


## The saved data, or {} if there is no valid save (missing, unreadable, old version).
static func load_save() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return {}
	if int(cfg.get_value(SECTION, "version", 0)) != VERSION:
		return {}
	for key: String in ["next_day", "balance", "flags", "guests"]:
		if not cfg.has_section_key(SECTION, key):
			return {}
	var next_day: Variant = cfg.get_value(SECTION, "next_day")
	if typeof(next_day) != TYPE_INT or int(next_day) < 1:
		return {}
	return {
		"next_day": int(next_day),
		"balance": int(cfg.get_value(SECTION, "balance", 0)),
		"flags": (cfg.get_value(SECTION, "flags", []) as Array).filter(
				func(f: Variant) -> bool: return not SHIFT_FLAGS.has(str(f))),
		"guests": cfg.get_value(SECTION, "guests", []),
	}


## True if the save points at a day that exists in DAYS.
static func can_continue() -> bool:
	var data: Dictionary = load_save()
	return not data.is_empty() and DAYS.has(data["next_day"])


## Called once a story day is complete: the next start is day_number + 1.
static func write_day_complete(day_number: int) -> void:
	var guests: Array[Dictionary] = []
	for rec: GuestRecord in _autoload("GuestManager").call("get_guests"):
		if rec.persistent:
			guests.append({
				"display_name": rec.display_name,
				"satisfaction": rec.satisfaction,
				"room_id": rec.room_id,
				"state": int(rec.state),
			})
	var flags: Array[String] = []
	for flag: StringName in _autoload("EventManager").call("get_flags"):
		if not SHIFT_FLAGS.has(String(flag)):
			flags.append(String(flag))
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, "next_day", day_number + 1)
	cfg.set_value(SECTION, "balance", _autoload("EconomyManager").call("get_balance"))
	cfg.set_value(SECTION, "flags", flags)
	cfg.set_value(SECTION, "guests", guests)
	var err: Error = cfg.save(PATH)
	if err != OK:
		push_warning("SaveGame: could not write %s (error %d)" % [PATH, err])


## Autoloads by node path: a static class compiled outside a scene can't rely on their globals.
static func _autoload(node_name: String) -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node(node_name)


static func clear() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
