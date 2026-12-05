extends Control

var game_controller: GameController
var status_label: Label
var turn_label: Label
var deck_label: Label
var discard_label: Label
var crafted_objects_label: Label
var draw_button: Button
var discard_button: Button

var score_labels: Array[Label] = []
var player_titles: Array[Label] = []
var hand_containers: Array[GridContainer] = []
var recipe_buttons: Dictionary = {}

var selected_player_index: int = -1
var selected_card_index: int = -1
var has_drawn_this_turn: bool = false


func _ready() -> void:
	_build_interface()
	_start_game()


func _build_interface() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var main_column := VBoxContainer.new()
	main_column.add_theme_constant_override("separation", 14)
	margin.add_child(main_column)

	var title := Label.new()
	title.text = "CRAFTING CARDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	main_column.add_child(title)

	turn_label = Label.new()
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_label.add_theme_font_size_override("font_size", 20)
	main_column.add_child(turn_label)

	var information_row := HBoxContainer.new()
	information_row.alignment = BoxContainer.ALIGNMENT_CENTER
	information_row.add_theme_constant_override("separation", 32)
	main_column.add_child(information_row)

	deck_label = Label.new()
	information_row.add_child(deck_label)

	discard_label = Label.new()
	information_row.add_child(discard_label)

	var players_row := HBoxContainer.new()
	players_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	players_row.add_theme_constant_override("separation", 18)
	main_column.add_child(players_row)

	for player_index in range(2):
		_create_player_panel(players_row, player_index)

	_create_recipe_panel(main_column)

	crafted_objects_label = Label.new()
	crafted_objects_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crafted_objects_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main_column.add_child(crafted_objects_label)

	var actions_row := HBoxContainer.new()
	actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_row.add_theme_constant_override("separation", 12)
	main_column.add_child(actions_row)

	draw_button = Button.new()
	draw_button.text = "Robar una carta"
	draw_button.custom_minimum_size = Vector2(190, 48)
	draw_button.pressed.connect(_on_draw_pressed)
	actions_row.add_child(draw_button)

	discard_button = Button.new()
	discard_button.text = "Descartar seleccionada y pasar turno"
	discard_button.custom_minimum_size = Vector2(280, 48)
	discard_button.pressed.connect(_on_discard_pressed)
	actions_row.add_child(discard_button)

	status_label = Label.new()
	status_label.text = "Preparando la partida..."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main_column.add_child(status_label)


func _create_player_panel(parent: HBoxContainer, player_index: int) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)

	var player_title := Label.new()
	player_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_title.add_theme_font_size_override("font_size", 19)
	content.add_child(player_title)
	player_titles.append(player_title)

	var score_label := Label.new()
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(score_label)
	score_labels.append(score_label)

	var hand_grid := GridContainer.new()
	hand_grid.columns = 4
	hand_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_grid.add_theme_constant_override("h_separation", 8)
	hand_grid.add_theme_constant_override("v_separation", 8)
	content.add_child(hand_grid)
	hand_containers.append(hand_grid)


func _create_recipe_panel(parent: VBoxContainer) -> void:
	var title := Label.new()
	title.text = "RECETAS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	parent.add_child(title)

	var recipe_grid := GridContainer.new()
	recipe_grid.columns = 3
	recipe_grid.add_theme_constant_override("h_separation", 8)
	recipe_grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(recipe_grid)

	for recipe in GameCatalog.get_recipe_definitions():
		var recipe_button := Button.new()
		recipe_button.text = "%s\n%s" % [recipe.display_name, _get_recipe_material_text(recipe)]
		recipe_button.custom_minimum_size = Vector2(190, 58)
		recipe_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recipe_button.pressed.connect(_on_recipe_pressed.bind(recipe.recipe_id))
		recipe_grid.add_child(recipe_button)
		recipe_buttons[recipe.recipe_id] = recipe_button


func _get_recipe_material_text(recipe: RecipeDefinition) -> String:
	var material_names: Dictionary = {}

	for material in GameCatalog.get_material_definitions():
		material_names[material.material_id] = material.display_name

	var requirements := PackedStringArray()

	for material_id in recipe.required_materials:
		var material_name: String = material_names.get(material_id, "Material")
		var amount: int = recipe.required_materials[material_id]
		requirements.append("%s x%d" % [material_name, amount])

	return " + ".join(requirements)


func _start_game() -> void:
	game_controller = GameController.new()
	add_child(game_controller)
	game_controller.initialization_failed.connect(_on_initialization_failed)

	if not game_controller.initialize_game():
		return

	status_label.text = "Partida iniciada. Cada jugador ha recibido 8 cartas."
	_refresh_interface()


func _refresh_interface() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	var active_player: PlayerState = game_state.get_active_player()

	if active_player == null:
		status_label.text = "No se ha podido determinar el jugador activo."
		return

	if game_state.is_game_over:
		turn_label.text = "Partida terminada"
	else:
		turn_label.text = "Turno actual: %s" % active_player.player_name

	deck_label.text = "Mazo: %d cartas" % game_state.deck.size()

	var last_card: CardInstance = game_state.get_last_discarded_card()
	if last_card == null:
		discard_label.text = "Descarte: vacío"
	else:
		discard_label.text = "Último descarte: %s" % last_card.definition.display_name

	for player_index in range(game_state.players.size()):
		var player: PlayerState = game_state.players[player_index]
		player_titles[player_index].text = "%s · %d cartas" % [player.player_name, player.hand.size()]
		score_labels[player_index].text = "Puntuación: %s" % str(player.get_score_points())

		var hand_grid: GridContainer = hand_containers[player_index]
		for child in hand_grid.get_children():
			child.queue_free()

		for card_index in range(player.hand.size()):
			var card: CardInstance = player.hand[card_index]
			var card_button := Button.new()
			card_button.text = _get_card_display_text(card)

			if selected_player_index == player_index and selected_card_index == card_index:
				card_button.text = "✓ " + card_button.text

			card_button.custom_minimum_size = Vector2(145, 76)
			card_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card_button.disabled = player_index != game_state.active_player_index or game_state.is_game_over
			card_button.pressed.connect(_on_card_pressed.bind(player_index, card_index))
			hand_grid.add_child(card_button)

	for recipe in GameCatalog.get_recipe_definitions():
		var recipe_button: Button = recipe_buttons[recipe.recipe_id]
		var is_crafted: bool = game_state.crafted_recipe_ids.has(recipe.recipe_id)

		if is_crafted:
			recipe_button.text = "%s\nFabricada" % recipe.display_name
			recipe_button.disabled = true
		else:
			recipe_button.text = "%s\n%s" % [recipe.display_name, _get_recipe_material_text(recipe)]
			recipe_button.disabled = game_state.is_game_over or not game_controller.can_craft_recipe_for_player(active_player, recipe.recipe_id)

	var crafted_names := PackedStringArray()
	for crafted_object in game_state.crafted_objects:
		var owner_name: String = "Jugador desconocido"
		for player in game_state.players:
			if player.player_id == crafted_object.owner_player_id:
				owner_name = player.player_name
				break
		crafted_names.append("%s (%s)" % [crafted_object.display_name, owner_name])

	if crafted_names.is_empty():
		crafted_objects_label.text = "Objetos fabricados: ninguno"
	else:
		crafted_objects_label.text = "Objetos fabricados: " + " · ".join(crafted_names)

	draw_button.disabled = has_drawn_this_turn or game_state.deck.is_empty() or game_state.is_game_over
	if active_player.hand.size() >= PlayerState.MAX_HAND_SIZE:
		draw_button.disabled = true

	discard_button.disabled = selected_player_index != game_state.active_player_index or game_state.is_game_over

	if selected_player_index == game_state.active_player_index:
		if selected_card_index < 0 or selected_card_index >= active_player.hand.size():
			discard_button.disabled = true

	if game_state.is_game_over:
		for player in game_state.players:
			if player.player_id == game_state.winner_player_id:
				status_label.text = "%s ha alcanzado los 35 puntos y ha ganado la partida." % player.player_name
				break


func _get_card_display_text(card: CardInstance) -> String:
	if card == null or card.definition == null:
		return "Carta desconocida"

	var definition: CardDefinition = card.definition
	var description: String = definition.display_name

	match definition.card_type:
		CardDefinition.CardType.MATERIAL:
			description += "\nMaterial"
		CardDefinition.CardType.ENCHANTMENT:
			description += "\nEncantamiento"
		CardDefinition.CardType.GOLD:
			description += "\nMoneda · -3 puntos y roba 2"

	return description


func _on_card_pressed(player_index: int, card_index: int) -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	if player_index != game_controller.game_state.active_player_index:
		return

	if game_controller.game_state.is_game_over:
		return

	selected_player_index = player_index
	selected_card_index = card_index
	status_label.text = "Carta seleccionada. Puedes descartarla para terminar el turno."
	_refresh_interface()


func _on_recipe_pressed(recipe_id: StringName) -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	var active_player: PlayerState = game_state.get_active_player()

	if active_player == null or game_state.is_game_over:
		return

	var crafted_object: CraftedObject = game_controller.craft_recipe_for_player(active_player, recipe_id)
	if crafted_object == null:
		status_label.text = game_controller.crafting_manager.last_error
		_refresh_interface()
		return

	selected_player_index = -1
	selected_card_index = -1
	status_label.text = "%s ha fabricado %s." % [active_player.player_name, crafted_object.display_name]
	_refresh_interface()


func _on_draw_pressed() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over:
		return

	var active_player: PlayerState = game_state.get_active_player()
	if active_player == null:
		return

	var drawn_card: CardInstance = game_controller.draw_card_for_player(active_player)
	if drawn_card == null:
		status_label.text = "No se pudo robar: comprueba el mazo y el espacio disponible en la mano."
		_refresh_interface()
		return

	has_drawn_this_turn = true
	selected_player_index = -1
	selected_card_index = -1
	status_label.text = "%s ha robado una carta." % active_player.player_name
	_refresh_interface()


func _on_discard_pressed() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over:
		return

	if selected_player_index != game_state.active_player_index:
		return

	var active_player: PlayerState = game_state.get_active_player()
	var discarded_card: CardInstance = game_controller.discard_card_from_player(active_player, selected_card_index)

	if discarded_card == null:
		status_label.text = "No se pudo descartar la carta seleccionada."
		_refresh_interface()
		return

	var finished_player_name: String = active_player.player_name
	game_state.active_player_index = (game_state.active_player_index + 1) % game_state.players.size()
	has_drawn_this_turn = false
	selected_player_index = -1
	selected_card_index = -1

	var next_player: PlayerState = game_state.get_active_player()
	status_label.text = "%s ha descartado %s. Ahora juega %s." % [finished_player_name, discarded_card.definition.display_name, next_player.player_name]
	_refresh_interface()


func _on_initialization_failed(errors: Array[String]) -> void:
	if errors.is_empty():
		status_label.text = "No se pudo iniciar la partida."
	else:
		status_label.text = "No se pudo iniciar la partida: " + errors[0]
	draw_button.disabled = true
	discard_button.disabled = true
