class_name CraftedObject
extends RefCounted

var recipe_id: StringName
var display_name: String
var owner_player_id: int
var points_x2: int


func _init(id: StringName, object_name: String, player_id: int, value_x2: int) -> void:
	recipe_id = id
	display_name = object_name
	owner_player_id = player_id
	points_x2 = value_x2
