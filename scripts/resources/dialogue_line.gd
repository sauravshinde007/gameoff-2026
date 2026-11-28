class_name DialogueLine
extends Resource

## Guest satisfaction band, see DialogueManager.current_band().
enum Band { ANY, LOW, MID, HIGH }

@export var speaker: String = ""
@export_multiline var text: String = ""
@export_group("Condition")
## ANY = always shown. Otherwise shown only while the average satisfaction of the guests in
## the motel is in this band (LOW under 40, HIGH over 70).
@export var satisfaction_band: Band = Band.ANY
## Empty = always shown. Otherwise shown only once this EventManager flag is set.
@export var required_flag: StringName = &""
