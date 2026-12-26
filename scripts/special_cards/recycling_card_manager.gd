class_name RecyclingCardManager
extends RefCounted

var last_error: String = ""


func can_use_recycling_card(game_state: GameState, player: PlayerState, recycling_card: CardInstance) -> bool:
	if game_state == null or player == null or recycling_card == null:
		return false

	if game_state.is_game_over or not game_state.players.has(player):
		return false

	if not player.hand.has(recycling_card) or recycling_card.definition == null:
		return false

	if recycling_card.definition.card_type != CardDefinition.CardType.RECYCLING:
		return false

	if game_state.crafted_objects.is_empty():
		return false

	if not player.has_hand_space(2):
		return false

	return _get_last_crafted_object(game_state) != null


func use_recycling_card(game_state: GameState, player: PlayerState, recycling_card: CardInstance) -> bool:
	last_error = ""

	if game_state == null or player == null:
		last_error = "No se ha podido acceder a la partida o al jugador."
		return false

	if game_state.is_game_over or not game_state.players.has(player):
		last_error = "No se puede utilizar Reciclar en este momento."
		return false

	if recycling_card == null or recycling_card.definition == null:
		last_error = "No se ha seleccionado una carta Reciclar válida."
		return false

	if not player.hand.has(recycling_card) or recycling_card.definition.card_type != CardDefinition.CardType.RECYCLING:
		last_error = "La carta Reciclar ya no está en tu mano."
		return false

	var target_object: CraftedObject = _get_last_crafted_object(game_state)
	if target_object == null:
		last_error = "No hay ninguna pieza crafteada que se pueda descomponer."
		return false

	var recipe: RecipeDefinition = _get_recipe(target_object.recipe_id)
	if recipe == null:
		last_error = "No se ha encontrado la receta de la última pieza crafteada."
		return false

	var owner: PlayerState
	for candidate in game_state.players:
		if candidate.player_id == target_object.owner_player_id:
			owner = candidate
			break

	if owner == null:
		last_error = "No se ha podido identificar al jugador que fabricó la pieza."
		return false

	var recovered_cards: Array[CardInstance] = _create_material_cards(recipe)
	if recovered_cards.size() != 3:
		last_error = "No se han podido recuperar los materiales de la pieza."
		return false

	var resulting_hand_size: int = player.hand.size() - 1 + recovered_cards.size()
	if resulting_hand_size > PlayerState.MAX_HAND_SIZE:
		last_error = "Necesitas espacio en tu mano para recuperar los tres materiales."
		return false

	player.hand.erase(recycling_card)
	owner.score_x2 -= target_object.points_x2
	owner.crafted_recipe_ids.erase(target_object.recipe_id)
	game_state.crafted_recipe_ids.erase(target_object.recipe_id)
	game_state.crafted_objects.erase(target_object)

	for material_card in recovered_cards:
		player.add_card(material_card)

	game_state.last_crafted_object = _get_last_crafted_object(game_state)
	return true


func _get_last_crafted_object(game_state: GameState) -> CraftedObject:
	if game_state == null or game_state.crafted_objects.is_empty():
		return null

	if game_state.last_crafted_object != null and game_state.crafted_objects.has(game_state.last_crafted_object):
		return game_state.last_crafted_object

	return game_state.crafted_objects.back()


func _get_recipe(recipe_id: StringName) -> RecipeDefinition:
	for recipe in GameCatalog.get_recipe_definitions():
		if recipe.recipe_id == recipe_id:
			return recipe

	return null


func _create_material_cards(recipe: RecipeDefinition) -> Array[CardInstance]:
	var recovered_cards: Array[CardInstance] = []
	var materials: Dictionary = {}

	for material in GameCatalog.get_material_definitions():
		materials[material.material_id] = material

	for material_id in recipe.required_materials:
		if not materials.has(material_id):
			return []

		var material: MaterialDefinition = materials[material_id]
		var amount: int = recipe.required_materials[material_id]

		for copy_index in range(amount):
			var definition := CardDefinition.new()
			definition.card_id = StringName("recycled_%s_%d" % [material_id, copy_index + 1])
			definition.display_name = material.display_name
			definition.card_type = CardDefinition.CardType.MATERIAL
			definition.material_id = material.material_id
			definition.points_x2 = material.points_x2
			recovered_cards.append(CardInstance.new(definition))

	return recovered_cards
