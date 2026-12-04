class_name CardInstance
extends RefCounted

static var _next_instance_id: int = 1

var instance_id: int
var definition: CardDefinition


func _init(card_definition: CardDefinition) -> void:
	instance_id = _next_instance_id
	_next_instance_id += 1
	definition = card_definition
