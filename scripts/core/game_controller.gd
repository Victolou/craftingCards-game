class_name GameController
extends Node

signal game_initialized(game_state: GameState)
signal initialization_failed(errors: Array[String])

var game_state: GameState
var deck_manager: DeckManager
var crafting_manager: CraftingManager
var enchantment_manager: EnchantmentManager
var gold_card_manager: GoldCardManager
var exchange_card_manager: ExchangeCardManager
var recycling_card_manager: RecyclingCardManager

const ROUND_BONUS_X2: int = 20
const VICTORY_SCORE_X2: int = 200


func _ready() -> void:
	deck_manager = DeckManager.new()
	crafting_manager = CraftingManager.new()
	enchantment_manager = EnchantmentManager.new()
	gold_card_manager = GoldCardManager.new()
	exchange_card_manager = ExchangeCardManager.new()
	recycling_card_manager = RecyclingCardManager.new()


func initialize_game() -> bool:
	if deck_manager == null:
		deck_manager = DeckManager.new()

	if crafting_manager == null:
		crafting_manager = CraftingManager.new()

	if enchantment_manager == null:
		enchantment_manager = EnchantmentManager.new()

	if gold_card_manager == null:
		gold_card_manager = GoldCardManager.new()

	if exchange_card_manager == null:
		exchange_card_manager = ExchangeCardManager.new()

	if recycling_card_manager == null:
		recycling_card_manager = RecyclingCardManager.new()

	var catalog_errors := GameCatalog.validate_catalog()
	if not catalog_errors.is_empty():
		initialization_failed.emit(catalog_errors)
		return false

	game_state = GameState.new()
	game_state.players.append(PlayerState.new(1, "Jugador 1"))
	game_state.players.append(PlayerState.new(2, "Jugador 2"))
	game_state.deck = GameCatalog.create_deck()

	deck_manager.shuffle_deck(game_state)
	if not deck_manager.deal_initial_hands(game_state):
		var errors: Array[String] = ["No se pudieron repartir las manos iniciales."]
		initialization_failed.emit(errors)
		game_state = null
		return false

	game_initialized.emit(game_state)
	return true


func draw_card_for_player(player: PlayerState) -> CardInstance:
	if deck_manager == null:
		deck_manager = DeckManager.new()

	return deck_manager.draw_card(game_state, player)


func take_last_discarded_card_for_player(player: PlayerState) -> CardInstance:
	if deck_manager == null:
		deck_manager = DeckManager.new()

	return deck_manager.take_last_discarded_card(game_state, player)


func discard_card_from_player(player: PlayerState, hand_index: int) -> CardInstance:
	if deck_manager == null:
		deck_manager = DeckManager.new()

	return deck_manager.discard_card(game_state, player, hand_index)


func discard_last_card_from_player(player: PlayerState) -> CardInstance:
	if deck_manager == null:
		deck_manager = DeckManager.new()

	return deck_manager.discard_last_card(game_state, player)


func can_craft_recipe_for_player(player: PlayerState, recipe_id: StringName) -> bool:
	if crafting_manager == null:
		crafting_manager = CraftingManager.new()

	return crafting_manager.can_craft(game_state, player, recipe_id)


func craft_selected_cards_for_player(player: PlayerState, selected_cards: Array[CardInstance]) -> CraftedObject:
	if crafting_manager == null:
		crafting_manager = CraftingManager.new()

	var crafted_object: CraftedObject = crafting_manager.craft_selected_cards(game_state, player, selected_cards)
	if crafted_object != null:
		_evaluate_match_victory()
	return crafted_object

func craft_recipe_for_player(player: PlayerState, recipe_id: StringName) -> CraftedObject:
	if crafting_manager == null:
		crafting_manager = CraftingManager.new()

	var crafted_object: CraftedObject = crafting_manager.craft_recipe(game_state, player, recipe_id)
	if crafted_object != null:
		_evaluate_match_victory()
	return crafted_object


func can_enchant_last_object_for_player(player: PlayerState, enchantment_card: CardInstance) -> bool:
	if enchantment_manager == null:
		enchantment_manager = EnchantmentManager.new()

	return enchantment_manager.can_enchant(game_state, player, enchantment_card)


func enchant_last_object_for_player(player: PlayerState, enchantment_card: CardInstance) -> bool:
	if enchantment_manager == null:
		enchantment_manager = EnchantmentManager.new()

	var enchanted: bool = enchantment_manager.enchant_last_crafted_object(game_state, player, enchantment_card)
	if enchanted:
		_evaluate_match_victory()
	return enchanted


func can_use_gold_card_for_player(player: PlayerState, gold_card: CardInstance) -> bool:
	if gold_card_manager == null:
		gold_card_manager = GoldCardManager.new()

	return gold_card_manager.can_use_gold_card(game_state, player, gold_card)


func use_gold_card_for_player(player: PlayerState, gold_card: CardInstance) -> int:
	if gold_card_manager == null:
		gold_card_manager = GoldCardManager.new()

	var cards_drawn: int = gold_card_manager.use_gold_card(game_state, player, gold_card)
	if cards_drawn >= 0:
		_evaluate_match_victory()
	return cards_drawn



func use_exchange_card_for_player(player: PlayerState, selected_cards: Array[CardInstance]) -> bool:
	if exchange_card_manager == null:
		exchange_card_manager = ExchangeCardManager.new()

	return exchange_card_manager.use_exchange_card(game_state, player, selected_cards)


func can_use_recycling_card_for_player(player: PlayerState, recycling_card: CardInstance) -> bool:
	if recycling_card_manager == null:
		recycling_card_manager = RecyclingCardManager.new()

	return recycling_card_manager.can_use_recycling_card(game_state, player, recycling_card)


func use_recycling_card_for_player(player: PlayerState, recycling_card: CardInstance) -> bool:
	if recycling_card_manager == null:
		recycling_card_manager = RecyclingCardManager.new()

	return recycling_card_manager.use_recycling_card(game_state, player, recycling_card)


func resolve_player_hand_after_action(player: PlayerState) -> bool:
	if game_state == null or player == null or game_state.is_game_over:
		return false

	if not game_state.players.has(player):
		return false

	if player.hand.is_empty():
		_finish_round(player)
		return true

	_evaluate_match_victory()
	return false


func _finish_round(round_winner: PlayerState) -> void:
	if game_state == null or round_winner == null or game_state.is_game_over:
		return

	round_winner.add_points(ROUND_BONUS_X2)
	game_state.last_round_winner_id = round_winner.player_id

	if round_winner.score_x2 >= VICTORY_SCORE_X2:
		game_state.is_game_over = true
		game_state.is_draw = false
		game_state.winner_player_id = round_winner.player_id
		return

	var next_player_index: int = game_state.players.find(round_winner)
	if next_player_index < 0:
		return

	next_player_index = (next_player_index + 1) % game_state.players.size()

	game_state.round_number += 1
	game_state.deck = GameCatalog.create_deck()
	game_state.discard_pile.clear()
	game_state.crafted_objects.clear()
	game_state.last_crafted_object = null
	game_state.crafted_recipe_ids.clear()
	game_state.enchanted_recipe_ids.clear()
	game_state.enchanted_recipe_owner_ids.clear()
	game_state.is_draw = false
	game_state.winner_player_id = -1

	for player in game_state.players:
		player.hand.clear()
		player.crafted_recipe_ids.clear()

	game_state.active_player_index = next_player_index
	deck_manager.shuffle_deck(game_state)

	if not deck_manager.deal_initial_hands(game_state):
		game_state.is_game_over = true
		game_state.winner_player_id = -1
		game_state.is_draw = true


func _evaluate_match_victory() -> void:
	if game_state == null or game_state.is_game_over:
		return

	for player in game_state.players:
		if player.score_x2 >= VICTORY_SCORE_X2:
			game_state.is_game_over = true
			game_state.is_draw = false
			game_state.winner_player_id = player.player_id
			return
