class_name GameCommand
extends RefCounted
## Command pattern base. Input is translated to commands for future coop sync.

enum Type { MOVE, ATTACK, SELECT_PERK, INTERACT }

var type: Type
var data: Dictionary = {}


static func move(direction: Vector2) -> GameCommand:
	var cmd := GameCommand.new()
	cmd.type = Type.MOVE
	cmd.data = {"direction": direction}
	return cmd


static func select_perk(perk_id: String) -> GameCommand:
	var cmd := GameCommand.new()
	cmd.type = Type.SELECT_PERK
	cmd.data = {"perk_id": perk_id}
	return cmd
