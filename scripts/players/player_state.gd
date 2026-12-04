class_name PlayerState
extends RefCounted

const MAX_HAND_SIZE: int = 10

var player_id: int
var player_name: String
var score_x2: int = 0
var hand: Array[CardInstance] = []
var crafted_recipe_ids: Array[StringName] = []


func _init(id: int, display_name: String) -> void:
	player_id = id
	player_name = display_name


func has_hand_space(amount: int = 1) -> bool:
	return hand.size() + amount <= MAX_HAND_SIZE


func add_card(card: CardInstance) -> bool:
	if card == null or not has_hand_space():
		return false

	hand.append(card)
	return true


func remove_card_at(index: int) -> CardInstance:
	if index < 0 or index >= hand.size():
		return null

	var removed_card: CardInstance = hand[index]
	hand.remove_at(index)
	return removed_card


func add_points(points_x2: int) -> void:
	score_x2 += points_x2


func get_score_points() -> float:
	return float(score_x2) / 2.0
