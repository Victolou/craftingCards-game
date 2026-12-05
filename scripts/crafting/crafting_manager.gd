class_name CraftingManager
extends RefCounted

const VICTORY_SCORE_X2: int = 70

var last_error: String = ""


func can_craft(game_state: GameState, player: PlayerState, recipe_id: StringName) -> bool:
	if game_state == null or player == null or game_state.is_game_over:
		return false

	if not game_state.players.has(player):
		return false

	if game_state.crafted_recipe_ids.has(recipe_id):
		return false

	var recipe: RecipeDefinition = _get_recipe(recipe_id)
	if recipe == null:
		return false

	var material_cards := _collect_material_cards(player, recipe)
	return not material_cards.is_empty()


func craft_recipe(game_state: GameState, player: PlayerState, recipe_id: StringName) -> CraftedObject:
	last_error = ""

	if game_state == null or player == null:
		last_error = "No se ha podido acceder a la partida o al jugador."
		return null

	if game_state.is_game_over:
		last_error = "La partida ya ha terminado."
		return null

	if not game_state.players.has(player):
		last_error = "El jugador no pertenece a esta partida."
		return null

	var recipe: RecipeDefinition = _get_recipe(recipe_id)
	if recipe == null:
		last_error = "La receta seleccionada no existe."
		return null

	if game_state.crafted_recipe_ids.has(recipe_id):
		last_error = "Este objeto ya se ha fabricado durante la partida."
		return null

	var material_cards := _collect_material_cards(player, recipe)
	if material_cards.is_empty():
		last_error = "No tienes todos los materiales necesarios para fabricar este objeto."
		return null

	var object_points_x2: int = 0

	for card in material_cards:
		object_points_x2 += card.definition.points_x2
		player.hand.erase(card)

	var crafted_object := CraftedObject.new(
		recipe.recipe_id,
		recipe.display_name,
		player.player_id,
		object_points_x2
	)

	game_state.crafted_recipe_ids.append(recipe.recipe_id)
	game_state.crafted_objects.append(crafted_object)
	game_state.last_crafted_object = crafted_object
	player.crafted_recipe_ids.append(recipe.recipe_id)
	player.add_points(object_points_x2)

	if player.score_x2 >= VICTORY_SCORE_X2:
		game_state.is_game_over = true
		game_state.winner_player_id = player.player_id

	return crafted_object


func craft_selected_cards(game_state: GameState, player: PlayerState, selected_cards: Array[CardInstance]) -> CraftedObject:
	last_error = ""

	if game_state == null or player == null:
		last_error = "No se ha podido acceder a la partida o al jugador."
		return null

	if game_state.is_game_over:
		last_error = "La partida ya ha terminado."
		return null

	if not game_state.players.has(player):
		last_error = "El jugador no pertenece a esta partida."
		return null

	if selected_cards.size() != 3:
		last_error = "Debes colocar exactamente tres materiales en el área de completar."
		return null

	var selected_counts: Dictionary = {}

	for card in selected_cards:
		if card == null or card.definition == null:
			last_error = "Hay una carta no válida en el área de completar."
			return null

		if not player.hand.has(card):
			last_error = "Una de las cartas seleccionadas ya no está en tu mano."
			return null

		if card.definition.card_type != CardDefinition.CardType.MATERIAL:
			last_error = "Para fabricar un objeto debes seleccionar tres cartas de material."
			return null

		var material_id: StringName = card.definition.material_id
		if not selected_counts.has(material_id):
			selected_counts[material_id] = 0
		selected_counts[material_id] += 1

	var matched_recipe: RecipeDefinition

	for recipe in GameCatalog.get_recipe_definitions():
		if game_state.crafted_recipe_ids.has(recipe.recipe_id):
			continue

		if _matches_recipe(selected_counts, recipe):
			matched_recipe = recipe
			break

	if matched_recipe == null:
		last_error = "La combinación seleccionada no coincide con ninguna receta disponible."
		return null

	var object_points_x2: int = 0

	for card in selected_cards:
		object_points_x2 += card.definition.points_x2
		player.hand.erase(card)

	var crafted_object := CraftedObject.new(
		matched_recipe.recipe_id,
		matched_recipe.display_name,
		player.player_id,
		object_points_x2
	)

	game_state.crafted_recipe_ids.append(matched_recipe.recipe_id)
	game_state.crafted_objects.append(crafted_object)
	game_state.last_crafted_object = crafted_object
	player.crafted_recipe_ids.append(matched_recipe.recipe_id)
	player.add_points(object_points_x2)

	if player.score_x2 >= VICTORY_SCORE_X2:
		game_state.is_game_over = true
		game_state.winner_player_id = player.player_id

	return crafted_object


func _matches_recipe(selected_counts: Dictionary, recipe: RecipeDefinition) -> bool:
	if selected_counts.size() != recipe.required_materials.size():
		return false

	for material_id in recipe.required_materials:
		if not selected_counts.has(material_id):
			return false

		if selected_counts[material_id] != recipe.required_materials[material_id]:
			return false

	return true

func _get_recipe(recipe_id: StringName) -> RecipeDefinition:
	for recipe in GameCatalog.get_recipe_definitions():
		if recipe.recipe_id == recipe_id:
			return recipe

	return null


func _collect_material_cards(player: PlayerState, recipe: RecipeDefinition) -> Array[CardInstance]:
	var selected_cards: Array[CardInstance] = []

	for material_id in recipe.required_materials:
		var required_amount: int = recipe.required_materials[material_id]
		var found_amount: int = 0

		for card in player.hand:
			if card == null or card.definition == null:
				continue

			if card.definition.card_type != CardDefinition.CardType.MATERIAL:
				continue

			if card.definition.material_id != material_id:
				continue

			selected_cards.append(card)
			found_amount += 1

			if found_amount >= required_amount:
				break

		if found_amount < required_amount:
			return []

	return selected_cards
