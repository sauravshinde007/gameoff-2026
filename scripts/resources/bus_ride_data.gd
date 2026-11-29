class_name BusRideData
extends Resource
## A seated bus ride played before a story day (scenes/story/bus_ride.tscn). Set on the day's
## StoryDayData.intro_ride; days without one start at the gate as usual.

## Amy's thoughts while the bus drives (DialogueManager; the player clicks through).
@export var thoughts: DialogueData
## Said once the bus starts braking for the stop (usually the driver).
@export var arrival: DialogueData
## Seconds of quiet looking out of the window before the thoughts start.
@export var thoughts_delay: float = 3.0
## Bus speed while driving (m/s; 16 = about 58 km/h).
@export var drive_speed: float = 16.0
## Seconds from full speed to a stop.
@export var brake_seconds: float = 6.0
## Seconds parked at the stop before the fade to black.
@export var stop_hold_seconds: float = 1.5
## Look outside the window.
@export var lighting_preset: LightingPreset
## AudioManager loop name for the engine/road noise. Overrides the preset's ambience.
@export var ambience: StringName = &"wind"
