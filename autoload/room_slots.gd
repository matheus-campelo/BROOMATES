class_name RoomSlots
extends RefCounted
## Who holds each place in a room, slot 0 being the host's. A player who dropped out
## of a match still holds theirs, with no peer in it.

const COUNT: int = 4

## Peer id by slot, 0 while nobody is connected there.
var peers: PackedInt32Array
## Whose slot it is (NetworkTransport.person_of), empty when it is free.
var people: PackedStringArray


func _init(new_peers: PackedInt32Array = [], new_people: PackedStringArray = []) -> void:
	peers = new_peers.duplicate()
	peers.resize(COUNT)
	people = new_people.duplicate()
	people.resize(COUNT)


## The person's own slot, else a free one, else -1. The host's is never given out.
func slot_for(person: String) -> int:
	var own: int = people.find(person, 1)
	return own if own > 0 else people.find("", 1)


## A copy with this slot changed.
func with(slot: int, peer_id: int, person: String) -> RoomSlots:
	var changed: RoomSlots = RoomSlots.new(peers, people)
	changed.peers[slot] = peer_id
	changed.people[slot] = person
	return changed


## A copy where whoever dropped out no longer holds a slot.
func without_absent() -> RoomSlots:
	var changed: RoomSlots = RoomSlots.new(peers, people)
	for slot: int in COUNT:
		if peers[slot] == 0:
			changed.people[slot] = ""
	return changed


## Everyone connected but the host: peer id to person.
func guests() -> Dictionary[int, String]:
	var found: Dictionary[int, String] = {}
	for slot: int in range(1, COUNT):
		if peers[slot] != 0:
			found[peers[slot]] = people[slot]
	return found


func peers_missing_in(other: RoomSlots) -> Array[int]:
	var missing: Array[int] = []
	for peer_id: int in peers:
		if peer_id != 0 and not other.peers.has(peer_id):
			missing.append(peer_id)
	return missing
