class_name GameController
extends Node

signal game_initialized(game_state: GameState)
signal initialization_failed(errors: Array[String])

var game_state: GameState
var deck_manager: DeckManager
var crafting_manager: CraftingManager
var enchantment_manager: EnchantmentManager
var gold_card_manager: GoldCardManager


func _ready() -> void:
	deck_manager = DeckManager.new()
	crafting_manager = CraftingManager.new()
	enchantment_manager = EnchantmentManager.new()
	gold_card_manager = GoldCardManager.new()


func initialize_game() -> bool:
	if deck_manager == null:
		deck_manager = DeckManager.new()

	if crafting_manager == null:
		crafting_manager = CraftingManager.new()

	if enchantment_manager == null:
		enchantment_manager = EnchantmentManager.new()

	if gold_card_manager == null:
		gold_card_manager = GoldCardManager.new()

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

	return crafting_manager.craft_selected_cards(game_state, player, selected_cards)

func craft_recipe_for_player(player: PlayerState, recipe_id: StringName) -> CraftedObject:
	if crafting_manager == null:
		crafting_manager = CraftingManager.new()

	return crafting_manager.craft_recipe(game_state, player, recipe_id)


func can_enchant_last_object_for_player(player: PlayerState, enchantment_card: CardInstance) -> bool:
	if enchantment_manager == null:
		enchantment_manager = EnchantmentManager.new()

	return enchantment_manager.can_enchant(game_state, player, enchantment_card)


func enchant_last_object_for_player(player: PlayerState, enchantment_card: CardInstance) -> bool:
	if enchantment_manager == null:
		enchantment_manager = EnchantmentManager.new()

	return enchantment_manager.enchant_last_crafted_object(game_state, player, enchantment_card)


func can_use_gold_card_for_player(player: PlayerState, gold_card: CardInstance) -> bool:
	if gold_card_manager == null:
		gold_card_manager = GoldCardManager.new()

	return gold_card_manager.can_use_gold_card(game_state, player, gold_card)


func use_gold_card_for_player(player: PlayerState, gold_card: CardInstance) -> int:
	if gold_card_manager == null:
		gold_card_manager = GoldCardManager.new()

	return gold_card_manager.use_gold_card(game_state, player, gold_card)
