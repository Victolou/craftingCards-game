class_name GameState
extends RefCounted

var players: Array[PlayerState] = []
var deck: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []
var crafted_objects: Array[CraftedObject] = []
var last_crafted_object: CraftedObject
var crafted_recipe_ids: Array[StringName] = []
var enchanted_recipe_ids: Array[StringName] = []
var enchanted_recipe_owner_ids: Dictionary = {}
var active_player_index: int = 0
var is_game_over: bool = false
var is_draw: bool = false
var winner_player_id: int = -1
var round_number: int = 1
var last_round_winner_id: int = -1


func get_active_player() -> PlayerState:
	if active_player_index < 0 or active_player_index >= players.size():
		return null

	return players[active_player_index]


func get_opponent_of(player: PlayerState) -> PlayerState:
	for candidate in players:
		if candidate != player:
			return candidate

	return null


func has_cards_in_deck() -> bool:
	return not deck.is_empty()


func get_last_discarded_card() -> CardInstance:
	if discard_pile.is_empty():
		return null

	return discard_pile.back()
