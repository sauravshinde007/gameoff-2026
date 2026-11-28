class_name RoomWindowSync
extends Node
## Simulator only (not in Free Roam): guest room curtains follow the room. Occupied or closed
## rooms have the curtains drawn and, if occupied, the light on; vacant rooms are left open.


func _ready() -> void:
	_sync_all.call_deferred()
	RoomManager.room_status_changed.connect(_on_room_status_changed)


func _sync_all() -> void:
	for r: RoomData in RoomManager.get_rooms():
		_on_room_status_changed(r.id, r.status)


func _on_room_status_changed(room_id: int, status: int) -> void:
	var shell: GuestRoomShell = _shell(room_id)
	if shell == null:
		return
	var occupied: bool = status == RoomData.Status.OCCUPIED
	shell.curtains_closed = occupied or status == RoomData.Status.OUT_OF_ORDER
	shell.window_lit = occupied


func _shell(room_id: int) -> GuestRoomShell:
	for node: Node in get_tree().get_nodes_in_group(&"room_doors"):
		var door: Door = node as Door
		if door != null and door.room_id == room_id:
			return door.get_parent() as GuestRoomShell
	return null
