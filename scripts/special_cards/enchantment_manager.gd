class_name EnchantmentManager
extends RefCounted

const ENCHANTMENT_POINTS_X2: int = 8
var last_error: String = ""


func can_enchant(game_state: GameState, player: PlayerState, enchantment_card: CardInstance) -> bool:
	if game_state == null or player == null or enchantment_card == null:
		return false

	if game_state.is_game_over or not game_state.players.has(player):
		return false

	if not player.hand.has(enchantment_card) or enchantment_card.definition == null:
		return false

	if enchantment_card.definition.card_type != CardDefinition.CardType.ENCHANTMENT:
		return false

	for target_object in game_state.crafted_objects:
		if target_object.recipe_id == enchantment_card.definition.recipe_id:
			return true

	return false


func enchant_last_crafted_object(game_state: GameState, player: PlayerState, enchantment_card: CardInstance) -> bool:
	last_error = ""

	if game_state == null or player == null:
		last_error = "No se ha podido acceder a la partida o al jugador."
		return false

	if game_state.is_game_over:
		last_error = "La partida ya ha terminado."
		return false

	if not game_state.players.has(player):
		last_error = "El jugador no pertenece a esta partida."
		return false

	if enchantment_card == null or enchantment_card.definition == null:
		last_error = "No se ha seleccionado una carta de encantamiento válida."
		return false

	if not player.hand.has(enchantment_card):
		last_error = "La carta de encantamiento ya no está en tu mano."
		return false

	if enchantment_card.definition.card_type != CardDefinition.CardType.ENCHANTMENT:
		last_error = "La carta seleccionada no es un encantamiento."
		return false

	var target_object: CraftedObject
	for crafted_object in game_state.crafted_objects:
		if crafted_object.recipe_id == enchantment_card.definition.recipe_id:
			target_object = crafted_object
			break

	if target_object == null:
		last_error = "No hay ningún objeto fabricado que corresponda a este encantamiento."
		return false

	player.hand.erase(enchantment_card)
	game_state.crafted_objects.erase(target_object)
	if game_state.last_crafted_object == target_object:
		if game_state.crafted_objects.is_empty():
			game_state.last_crafted_object = null
		else:
			game_state.last_crafted_object = game_state.crafted_objects.back()

	if not game_state.enchanted_recipe_ids.has(target_object.recipe_id):
		game_state.enchanted_recipe_ids.append(target_object.recipe_id)
	game_state.enchanted_recipe_owner_ids[target_object.recipe_id] = player.player_id
	player.add_points(ENCHANTMENT_POINTS_X2)


	return true
