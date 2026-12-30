extends Control

const HAND_SLOT_COUNT: int = 10
const HAND_COLUMNS: int = 5
const INITIAL_TURN_TIME: float = 60.0
const RECIPE_COLOR_UNCRAFTED: Color = Color(0.72, 0.72, 0.72, 1.0)
const PLAYER_ONE_COLOR: Color = Color(0.20, 0.49, 0.91, 1.0)
const PLAYER_TWO_COLOR: Color = Color(0.91, 0.24, 0.24, 1.0)
const PLAYER_ONE_SCORE_COLOR: Color = Color(0.48, 0.70, 1.0, 1.0)
const PLAYER_TWO_SCORE_COLOR: Color = Color(1.0, 0.52, 0.52, 1.0)

var game_controller: GameController
var status_label: RichTextLabel
var turn_label: RichTextLabel
var timer_label: Label
var discard_label: Label
var score_labels: Array[Label] = []
var player_name_labels: Array[Label] = []

var hand_grid: GridContainer
var recipe_rows: Dictionary = {}
var completion_slots: Array[TextureRect] = []
var completion_button: Button
var draw_button: Button
var discard_pile_button: Button
var discard_button: Button
var undo_button: Button
var discard_image: TextureRect
var texture_cache: Dictionary = {}
var sound_player: AudioStreamPlayer
var music_player: AudioStreamPlayer

var selected_cards: Array[CardInstance] = []
var active_player_color: Color = PLAYER_ONE_COLOR
var completion_panel: PanelContainer
var game_border_panel: Panel
var has_drawn_this_turn: bool = false
var timer_remaining: float = 0.0
var is_initial_timer_active: bool = false
var is_turn_timer_active: bool = false

var timing_modal: Control
var timing_track: Control
var timing_cursor: ColorRect
var timing_target: ColorRect
var timing_perfect_target: ColorRect
var timing_status_label: Label
var timing_button: Button
var is_timing_minigame_active: bool = false
var timing_cursor_position: float = 0.0
var timing_cursor_direction: float = 1.0
var timing_cursor_speed: float = 1.0
var timing_target_width: float = 0.24
var timing_perfect_width: float = 0.08
var timing_success_count: int = 0
var timing_all_hits_perfect: bool = true
var pending_craft_name: String = ""
var pending_craft_points_x2: int = 0
var is_craft_reward_animation_active: bool = false


func _ready() -> void:
	_configure_visual_resources()
	_configure_audio_resources()
	_build_interface()
	_start_game()


func _process(delta: float) -> void:
	if is_craft_reward_animation_active:
		return

	if is_timing_minigame_active:
		timing_cursor_position += timing_cursor_direction * timing_cursor_speed * delta
		if timing_cursor_position >= 1.0:
			timing_cursor_position = 1.0
			timing_cursor_direction = -1.0
		elif timing_cursor_position <= 0.0:
			timing_cursor_position = 0.0
			timing_cursor_direction = 1.0

		if timing_cursor != null and timing_track != null:
			timing_cursor.position.x = timing_cursor_position * maxf(0.0, timing_track.size.x - timing_cursor.size.x)
		return

	if not is_turn_timer_active:
		return

	var previous_time: float = timer_remaining
	timer_remaining = maxf(0.0, timer_remaining - delta)
	_update_timer_label()

	if previous_time > 5.0 and timer_remaining <= 5.0:
		_refresh_interface()

	if previous_time > 30.0 and timer_remaining <= 30.0 and not has_drawn_this_turn:
		_on_draw_phase_expired()

	if timer_remaining <= 0.0:
		_on_turn_timer_expired()


func _build_interface() -> void:
	var background := TextureRect.new()
	background.texture = _load_texture("res://assets/sprites/setting/main_background.webp")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	game_border_panel = Panel.new()
	game_border_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_border_panel.offset_left = 0.0
	game_border_panel.offset_top = 0.0
	game_border_panel.offset_right = 0.0
	game_border_panel.offset_bottom = 0.0
	game_border_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var game_border_style := StyleBoxFlat.new()
	game_border_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	game_border_style.set_border_width_all(0)
	game_border_style.border_width_top = 3
	game_border_style.border_color = active_player_color
	game_border_style.set_corner_radius_all(0)
	game_border_panel.add_theme_stylebox_override("panel", game_border_style)
	add_child(game_border_panel)


	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var main_column := VBoxContainer.new()
	main_column.add_theme_constant_override("separation", 10)
	margin.add_child(main_column)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	main_column.add_child(header)

	timer_label = Label.new()
	timer_label.text = "TIEMPO: —"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	timer_label.add_theme_font_size_override("font_size", 24)
	header.add_child(timer_label)

	turn_label = RichTextLabel.new()
	turn_label.bbcode_enabled = true
	turn_label.fit_content = false
	turn_label.scroll_active = false
	turn_label.selection_enabled = false
	turn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	turn_label.custom_minimum_size = Vector2(0, 32)
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	turn_label.add_theme_font_size_override("font_size", 18)
	header.add_child(turn_label)

	var board := HBoxContainer.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", 18)
	main_column.add_child(board)

	var play_area := VBoxContainer.new()
	play_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	play_area.add_theme_constant_override("separation", 14)
	board.add_child(play_area)

	_create_action_and_completion_area(play_area)
	_create_hand_area(play_area)
	_create_bottom_actions(play_area)

	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size = Vector2(500, 0)
	sidebar.add_theme_constant_override("separation", 10)
	board.add_child(sidebar)

	_create_recipe_panel(sidebar)
	_create_score_panel(sidebar)

	status_label = RichTextLabel.new()
	status_label.bbcode_enabled = true
	status_label.fit_content = false
	status_label.scroll_active = false
	status_label.selection_enabled = false
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(0, 34)
	main_column.add_child(status_label)


func _create_action_and_completion_area(parent: VBoxContainer) -> void:
	var top_row := HBoxContainer.new()
	top_row.custom_minimum_size = Vector2(0, 140)
	top_row.add_theme_constant_override("separation", 10)
	parent.add_child(top_row)

	draw_button = Button.new()
	draw_button.custom_minimum_size = Vector2(120, 170)
	draw_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	draw_button.clip_contents = true
	_apply_action_button_style(draw_button)
	draw_button.pressed.connect(_on_draw_pressed)
	top_row.add_child(draw_button)
	_add_button_image(draw_button, _load_texture("res://assets/sprites/cards/card_back.png"), 10.0, false)

	discard_pile_button = Button.new()
	discard_pile_button.custom_minimum_size = Vector2(120, 170)
	discard_pile_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	discard_pile_button.clip_contents = true
	_apply_action_button_style(discard_pile_button)
	discard_pile_button.pressed.connect(_on_pickup_discard_pressed)
	top_row.add_child(discard_pile_button)

	discard_image = TextureRect.new()
	discard_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	discard_image.offset_left = 10.0
	discard_image.offset_top = 10.0
	discard_image.offset_right = -10.0
	discard_image.offset_bottom = -10.0
	discard_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	discard_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	discard_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	discard_pile_button.add_child(discard_image)

	discard_label = Label.new()
	discard_label.text = "Sin cartas"
	discard_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	discard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	discard_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	discard_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	discard_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	discard_pile_button.add_child(discard_label)

	completion_panel = PanelContainer.new()
	completion_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var completion_style := StyleBoxFlat.new()
	completion_style.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	completion_style.set_corner_radius_all(14)
	completion_style.set_border_width_all(0)
	completion_style.content_margin_left = 12.0
	completion_style.content_margin_right = 12.0
	completion_style.content_margin_top = 10.0
	completion_style.content_margin_bottom = 10.0
	completion_panel.add_theme_stylebox_override("panel", completion_style)
	top_row.add_child(completion_panel)

	var completion_column := VBoxContainer.new()
	completion_column.alignment = BoxContainer.ALIGNMENT_CENTER
	completion_column.add_theme_constant_override("separation", 10)
	completion_panel.add_child(completion_column)

	var slots_row := HBoxContainer.new()
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", 8)
	completion_column.add_child(slots_row)

	for slot_index in range(3):
		var slot := TextureRect.new()
		slot.custom_minimum_size = Vector2(115, 112)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots_row.add_child(slot)
		completion_slots.append(slot)




func _create_bottom_actions(parent: VBoxContainer) -> void:
	var actions_row := HBoxContainer.new()
	actions_row.add_theme_constant_override("separation", 12)
	parent.add_child(actions_row)

	completion_button = Button.new()
	completion_button.text = "COMPLETAR"
	completion_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	completion_button.size_flags_stretch_ratio = 1.0
	completion_button.custom_minimum_size = Vector2(0, 72)
	completion_button.pressed.connect(_on_complete_pressed)
	_apply_textured_button_style(completion_button)
	actions_row.add_child(completion_button)

	discard_button = Button.new()
	discard_button.text = "DESCARTAR"
	discard_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	discard_button.size_flags_stretch_ratio = 1.0
	discard_button.custom_minimum_size = Vector2(0, 72)
	discard_button.pressed.connect(_on_discard_pressed)
	_apply_textured_button_style(discard_button)
	actions_row.add_child(discard_button)

	undo_button = Button.new()
	undo_button.text = "DESHACER"
	undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_button.size_flags_stretch_ratio = 1.0
	undo_button.custom_minimum_size = Vector2(0, 72)
	undo_button.pressed.connect(_on_undo_pressed)
	_apply_textured_button_style(undo_button)
	actions_row.add_child(undo_button)



func _create_hand_area(parent: VBoxContainer) -> void:
	var hand_panel := PanelContainer.new()
	hand_panel.custom_minimum_size = Vector2(0, 420)
	hand_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	parent.add_child(hand_panel)

	var hand_column := VBoxContainer.new()
	hand_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_column.add_theme_constant_override("separation", 8)
	hand_panel.add_child(hand_column)

	hand_grid = GridContainer.new()
	hand_grid.columns = HAND_COLUMNS
	hand_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_grid.add_theme_constant_override("h_separation", 8)
	hand_grid.add_theme_constant_override("v_separation", 8)
	hand_column.add_child(hand_grid)


func _apply_textured_button_style(action_button: Button) -> void:
	var button_texture: Texture2D = _load_texture("res://assets/sprites/ui/buttons/wide.png")

	var normal_style := StyleBoxTexture.new()
	normal_style.texture = button_texture
	normal_style.texture_margin_left = 20.0
	normal_style.texture_margin_right = 20.0
	normal_style.texture_margin_top = 20.0
	normal_style.texture_margin_bottom = 20.0
	normal_style.content_margin_left = 12.0
	normal_style.content_margin_right = 12.0
	normal_style.content_margin_top = 10.0
	normal_style.content_margin_bottom = 10.0

	var hover_style := normal_style.duplicate() as StyleBoxTexture
	hover_style.modulate_color = Color(1.0, 0.82, 0.38, 1.0)

	var pressed_style := normal_style.duplicate() as StyleBoxTexture
	pressed_style.modulate_color = active_player_color.darkened(0.2)

	var disabled_style := normal_style.duplicate() as StyleBoxTexture
	disabled_style.modulate_color = Color(0.48, 0.48, 0.48, 0.75)

	action_button.add_theme_stylebox_override("normal", normal_style)
	action_button.add_theme_stylebox_override("hover", hover_style)
	action_button.add_theme_stylebox_override("pressed", pressed_style)
	action_button.add_theme_stylebox_override("disabled", disabled_style)


func _apply_action_button_style(action_button: Button) -> void:
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	normal_style.set_corner_radius_all(14)
	normal_style.set_border_width_all(0)
	normal_style.content_margin_left = 10.0
	normal_style.content_margin_right = 10.0
	normal_style.content_margin_top = 10.0
	normal_style.content_margin_bottom = 10.0

	var hover_style := normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.48, 0.32, 0.12, 0.88)
	hover_style.set_border_width_all(3)
	hover_style.border_color = Color(1.0, 0.82, 0.38, 1.0)
	hover_style.shadow_color = Color(1.0, 0.72, 0.22, 0.55)
	hover_style.shadow_size = 8
	var pressed_style := hover_style.duplicate() as StyleBoxFlat
	var disabled_style := normal_style.duplicate() as StyleBoxFlat

	action_button.add_theme_stylebox_override("normal", normal_style)
	action_button.add_theme_stylebox_override("hover", hover_style)
	action_button.add_theme_stylebox_override("pressed", pressed_style)
	action_button.add_theme_stylebox_override("disabled", disabled_style)


func _create_recipe_panel(parent: VBoxContainer) -> void:
	var recipe_panel := PanelContainer.new()
	recipe_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var recipe_background := StyleBoxTexture.new()
	recipe_background.texture = _load_texture("res://assets/sprites/setting/recipe_background.png")
	recipe_background.content_margin_left = 52.0
	recipe_background.content_margin_top = 4.0
	recipe_background.content_margin_right = 4.0
	recipe_background.content_margin_bottom = 4.0
	recipe_panel.add_theme_stylebox_override("panel", recipe_background)
	parent.add_child(recipe_panel)

	var recipe_column := VBoxContainer.new()
	recipe_column.add_theme_constant_override("separation", 5)
	recipe_column.alignment = BoxContainer.ALIGNMENT_CENTER
	recipe_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_panel.add_child(recipe_column)

	var recipe_order: Array[StringName] = [
		&"sword",
		&"bow",
		&"staff",
		&"mystic_pendant",
		&"shield",
		&"mystic_bracelet",
		&"helmet",
		&"robe",
		&"leather_boots"
	]
	var recipes_by_id: Dictionary = {}
	for recipe_definition in GameCatalog.get_recipe_definitions():
		recipes_by_id[recipe_definition.recipe_id] = recipe_definition

	for recipe_id in recipe_order:
		var recipe: RecipeDefinition = recipes_by_id[recipe_id]
		var recipe_row := HBoxContainer.new()
		recipe_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recipe_row.add_theme_constant_override("separation", 5)
		recipe_column.add_child(recipe_row)

		var recipe_visual := Control.new()
		recipe_visual.custom_minimum_size = Vector2(76, 76)
		recipe_row.add_child(recipe_visual)

		var recipe_image := TextureRect.new()
		recipe_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		recipe_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		recipe_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		recipe_image.texture = _get_recipe_texture(recipe.recipe_id, "uncrafted")
		recipe_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		recipe_visual.add_child(recipe_image)

		var marker := Panel.new()
		marker.visible = false
		marker.custom_minimum_size = Vector2(15, 15)
		marker.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var marker_style := StyleBoxFlat.new()
		marker_style.bg_color = RECIPE_COLOR_UNCRAFTED
		marker_style.set_corner_radius_all(8)
		marker.add_theme_stylebox_override("panel", marker_style)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var recipe_text_column := VBoxContainer.new()
		recipe_text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recipe_text_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		recipe_text_column.add_theme_constant_override("separation", 3)
		recipe_row.add_child(recipe_text_column)

		var recipe_title_row := HBoxContainer.new()
		recipe_title_row.add_theme_constant_override("separation", 7)
		recipe_text_column.add_child(recipe_title_row)
		recipe_title_row.add_child(marker)

		var enchantment_marker := Panel.new()
		enchantment_marker.custom_minimum_size = Vector2(15, 15)
		enchantment_marker.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		enchantment_marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		enchantment_marker.visible = false
		var enchantment_marker_style := StyleBoxFlat.new()
		enchantment_marker_style.bg_color = RECIPE_COLOR_UNCRAFTED
		enchantment_marker_style.set_corner_radius_all(8)
		enchantment_marker.add_theme_stylebox_override("panel", enchantment_marker_style)
		enchantment_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		recipe_title_row.add_child(enchantment_marker)

		var recipe_title := Label.new()
		recipe_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recipe_title.text = recipe.display_name
		recipe_title.add_theme_font_size_override("font_size", 20)
		recipe_title.add_theme_color_override("font_color", Color(0.35, 0.10, 0.07, 1.0))
		recipe_title.add_theme_color_override("font_outline_color", Color(0.94, 0.82, 0.62, 1.0))
		recipe_title.add_theme_constant_override("outline_size", 1)
		recipe_title_row.add_child(recipe_title)

		var recipe_label := Label.new()
		recipe_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recipe_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		recipe_label.text = _get_recipe_material_text(recipe)
		recipe_label.add_theme_font_size_override("font_size", 16)
		recipe_label.add_theme_color_override("font_color", Color(0.30, 0.12, 0.08, 1.0))
		recipe_label.add_theme_color_override("font_outline_color", Color(0.94, 0.82, 0.62, 1.0))
		recipe_label.add_theme_constant_override("outline_size", 1)
		recipe_text_column.add_child(recipe_label)

		recipe_rows[recipe.recipe_id] = {
			"marker": marker,
			"enchantment_marker": enchantment_marker,
			"image": recipe_image,
			"title": recipe_title,
			"label": recipe_label
		}


func _create_score_panel(parent: VBoxContainer) -> void:
	var score_panel := PanelContainer.new()
	var score_panel_style := StyleBoxFlat.new()
	score_panel_style.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	score_panel_style.set_corner_radius_all(14)
	score_panel_style.set_border_width_all(0)
	score_panel_style.content_margin_left = 18.0
	score_panel_style.content_margin_right = 18.0
	score_panel_style.content_margin_top = 14.0
	score_panel_style.content_margin_bottom = 14.0
	score_panel.add_theme_stylebox_override("panel", score_panel_style)
	parent.add_child(score_panel)

	var score_column := VBoxContainer.new()
	score_column.add_theme_constant_override("separation", 5)
	score_panel.add_child(score_column)

	var title := Label.new()
	title.text = "PUNTUACIONES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	score_column.add_child(title)

	for player_index in range(2):
		var score_row := HBoxContainer.new()
		score_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		score_column.add_child(score_row)

		var player_name_label := Label.new()
		player_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		player_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		score_row.add_child(player_name_label)
		player_name_labels.append(player_name_label)

		var score_label := Label.new()
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		score_row.add_child(score_label)
		score_labels.append(score_label)


func _get_recipe_material_text(recipe: RecipeDefinition) -> String:
	var material_names: Dictionary = {}

	for material_definition in GameCatalog.get_material_definitions():
		material_names[material_definition.material_id] = material_definition.display_name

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
	_start_initial_turn_timer()
	_refresh_interface()


func _start_initial_turn_timer() -> void:
	timer_remaining = INITIAL_TURN_TIME
	is_initial_timer_active = true
	is_turn_timer_active = true
	_update_timer_label()


func _stop_turn_timer() -> void:
	timer_remaining = 0.0
	is_initial_timer_active = false
	is_turn_timer_active = false
	_update_timer_label()


func _update_timer_label() -> void:
	if timer_label == null:
		return

	if not is_turn_timer_active:
		timer_label.text = "TIEMPO: —"
		return

	timer_label.text = "TIEMPO: %d s" % ceili(timer_remaining)
	if timer_remaining <= 5.0:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.1, 0.1, 1.0))
	else:
		timer_label.remove_theme_color_override("font_color")


func _on_draw_phase_expired() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over:
		_stop_turn_timer()
		return

	var active_player: PlayerState = game_state.get_active_player()
	if active_player == null:
		return

	var drawn_card: CardInstance = game_controller.draw_card_for_player(active_player)
	if drawn_card != null:
		_play_sound("pickup_card")
	has_drawn_this_turn = true
	selected_cards.clear()

	if drawn_card == null:
		status_label.text = "Han pasado 30 segundos. No se pudo robar una carta; continúa el tiempo para terminar el turno."
	else:
		status_label.text = "Han pasado 30 segundos. %s ha robado una carta automáticamente." % active_player.player_name

	_refresh_interface()


func _on_turn_timer_expired() -> void:
	if game_controller == null or game_controller.game_state == null:
		_stop_turn_timer()
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over:
		_stop_turn_timer()
		return

	var active_player: PlayerState = game_state.get_active_player()
	if active_player == null:
		_stop_turn_timer()
		return

	var player_name: String = active_player.player_name
	var removed_card: CardInstance = null
	if not active_player.hand.is_empty():
		removed_card = game_controller.discard_last_card_from_player(active_player)

	var round_finished: bool = false
	if removed_card != null:
		round_finished = game_controller.resolve_player_hand_after_action(active_player)

	if not round_finished:
		_advance_to_next_player()
	else:
		has_drawn_this_turn = false
		selected_cards.clear()

	if round_finished:
		if game_state.is_game_over:
			status_label.text = "%s ha ganado la partida al alcanzar los 100 puntos, incluida la bonificación de ronda." % player_name
		else:
			status_label.text = "%s se ha quedado sin cartas y gana la ronda: obtiene 10 puntos de bonificación. Comienza la ronda %d." % [player_name, game_state.round_number]
	elif removed_card != null:
		status_label.text = "Se agotaron los 60 segundos. %s ha descartado automáticamente su última carta: %s." % [player_name, removed_card.definition.display_name]
	else:
		status_label.text = "Se agotaron los 60 segundos. No había cartas que descartar para %s." % player_name

	_start_initial_turn_timer()
	_refresh_interface()

func _advance_to_next_player() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.players.is_empty():
		return

	game_state.active_player_index = (game_state.active_player_index + 1) % game_state.players.size()
	has_drawn_this_turn = false
	selected_cards.clear()


func _refresh_interface() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	var active_player: PlayerState = game_state.get_active_player()

	if active_player == null:
		status_label.text = "No se ha podido determinar el jugador activo."
		_refresh_player_name_colors()
		return

	active_player_color = _get_player_color(game_state, active_player.player_id)
	var game_border_style := game_border_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if game_border_style != null:
		game_border_style.border_color = active_player_color
	_apply_textured_button_style(completion_button)
	_apply_textured_button_style(discard_button)
	_apply_textured_button_style(undo_button)
	_apply_action_button_style(draw_button)
	_apply_action_button_style(discard_pile_button)

	if game_state.is_game_over:
		_stop_turn_timer()
		turn_label.text = "Partida terminada"
	else:
		turn_label.text = "Ronda %d · Turno de: %s" % [game_state.round_number, active_player.player_name]


	var last_card: CardInstance = game_state.get_last_discarded_card()
	if last_card == null:
		discard_label.text = "Sin cartas"
		discard_image.texture = null
		discard_pile_button.tooltip_text = "No hay cartas en el descarte."
		discard_pile_button.disabled = true
	else:
		discard_label.text = ""
		discard_image.texture = _get_card_texture(last_card)
		discard_pile_button.tooltip_text = _get_card_display_text(last_card)
		discard_pile_button.disabled = has_drawn_this_turn or game_state.is_game_over or active_player.hand.size() >= PlayerState.MAX_HAND_SIZE

	for child in hand_grid.get_children():
		child.queue_free()

	for slot_index in range(HAND_SLOT_COUNT):
		var card_button := Button.new()
		card_button.custom_minimum_size = Vector2(110, 142)
		card_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_button.clip_contents = true
		_apply_hand_card_style(card_button)

		if slot_index < active_player.hand.size():
			var card: CardInstance = active_player.hand[slot_index]
			card_button.tooltip_text = _get_card_display_text(card)
			var card_is_selected: bool = selected_cards.has(card)
			var card_can_be_selected: bool = _can_select_card(card)
			var card_image: TextureRect = _add_button_image(card_button, _get_card_texture(card), 20.0, false, 2.0)
			if card_image != null and (not has_drawn_this_turn or (not card_can_be_selected and not card_is_selected)):
				card_image.modulate = Color(0.42, 0.42, 0.42, 1.0)

			if is_turn_timer_active and timer_remaining <= 5.0:
				_pulse_hand_card(card_button)

			if card_is_selected:
				var selection_label := Label.new()
				selection_label.text = "✓"
				selection_label.add_theme_font_size_override("font_size", 36)
				selection_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.25, 1.0))
				selection_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
				selection_label.add_theme_constant_override("outline_size", 4)
				selection_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
				selection_label.offset_left = -38.0
				selection_label.offset_top = 6.0
				selection_label.offset_right = -8.0
				selection_label.offset_bottom = 38.0
				selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				selection_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				selection_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
				card_button.add_child(selection_label)

			card_button.disabled = game_state.is_game_over
			if not has_drawn_this_turn:
				card_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			else:
				card_button.mouse_filter = Control.MOUSE_FILTER_STOP
			card_button.pressed.connect(_on_hand_card_pressed.bind(card))
		else:
			card_button.text = "VACÍO"
			card_button.disabled = true
			card_button.add_theme_font_size_override("font_size", 22)
			card_button.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62, 1.0))
			card_button.add_theme_color_override("font_disabled_color", Color(1.0, 0.9, 0.62, 1.0))
			card_button.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 1.0))
			card_button.add_theme_constant_override("outline_size", 5)
			card_button.add_theme_color_override("icon_disabled_color", Color(1.0, 1.0, 1.0, 1.0))

		hand_grid.add_child(card_button)

	_update_completion_area()
	_update_recipe_status(game_state, active_player)

	for player_index in range(game_state.players.size()):
		var player: PlayerState = game_state.players[player_index]
		var score_text := String.num(player.get_score_points(), 1).replace(".", ",")
		var score_color := PLAYER_ONE_SCORE_COLOR
		if player_index == 1:
			score_color = PLAYER_TWO_SCORE_COLOR
		player_name_labels[player_index].add_theme_color_override("font_color", score_color)
		player_name_labels[player_index].add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 1.0))
		player_name_labels[player_index].add_theme_constant_override("outline_size", 5)
		player_name_labels[player_index].text = "%s:" % player.player_name

		score_labels[player_index].add_theme_color_override("font_color", score_color)
		score_labels[player_index].add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 1.0))
		score_labels[player_index].add_theme_constant_override("outline_size", 5)
		score_labels[player_index].text = score_text

	draw_button.disabled = has_drawn_this_turn or game_state.deck.is_empty() or game_state.is_game_over
	if active_player.hand.size() >= PlayerState.MAX_HAND_SIZE:
		draw_button.disabled = true

	if has_drawn_this_turn:
		draw_button.modulate = Color(0.45, 0.45, 0.45, 1.0)
		discard_pile_button.modulate = Color(0.45, 0.45, 0.45, 1.0)
	else:
		draw_button.modulate = Color.WHITE
		discard_pile_button.modulate = Color.WHITE

	discard_button.disabled = selected_cards.size() != 1 or game_state.is_game_over or not has_drawn_this_turn
	completion_button.disabled = selected_cards.is_empty() or game_state.is_game_over or not has_drawn_this_turn
	undo_button.disabled = selected_cards.is_empty() or game_state.is_game_over or not has_drawn_this_turn

	if game_state.is_game_over:
		if game_state.is_draw:
			status_label.text = "La partida ha terminado en empate. Ambos jugadores tienen %s puntos." % str(active_player.get_score_points())
		else:
			for player in game_state.players:
				if player.player_id == game_state.winner_player_id:
					if player.get_score_points() >= 100.0:
						status_label.text = "%s ha alcanzado los 100 puntos y ha ganado la partida." % player.player_name
					else:
						status_label.text = "La partida ha terminado. %s gana con %s puntos." % [player.player_name, str(player.get_score_points())]
					break

	_refresh_player_name_colors()


func _refresh_player_name_colors() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	var labels: Array[RichTextLabel] = [turn_label, status_label]

	for label in labels:
		if label == null:
			continue

		var plain_text: String = label.get_parsed_text()
		for player_index in range(game_state.players.size()):
			var player: PlayerState = game_state.players[player_index]
			if player.player_name.is_empty():
				continue

			var player_color: Color = PLAYER_ONE_SCORE_COLOR
			if player_index == 1:
				player_color = PLAYER_TWO_SCORE_COLOR

			var color_hex: String = player_color.to_html(false)
			var colored_name: String = "[color=#%s][outline_size=5][outline_color=#080604]%s[/outline_color][/outline_size][/color]" % [
				color_hex,
				player.player_name
			]
			plain_text = plain_text.replace(player.player_name, colored_name)

		label.parse_bbcode(plain_text)


func _pulse_hand_card(card_button: Button) -> void:
	var pulse_overlay := ColorRect.new()
	pulse_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pulse_overlay.offset_left = 0.0
	pulse_overlay.offset_top = 0.0
	pulse_overlay.offset_right = 0.0
	pulse_overlay.offset_bottom = 0.0
	pulse_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	pulse_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_button.add_child(pulse_overlay)

	var pulse_tween := card_button.create_tween()
	pulse_tween.set_loops()
	pulse_tween.set_trans(Tween.TRANS_SINE)
	pulse_tween.set_ease(Tween.EASE_IN_OUT)
	pulse_tween.tween_property(pulse_overlay, "color:a", 0.35, 0.9)
	pulse_tween.tween_property(pulse_overlay, "color:a", 0.0, 0.9)


func _update_completion_area() -> void:
	for slot_index in range(completion_slots.size()):
		completion_slots[slot_index].texture = null
		completion_slots[slot_index].tooltip_text = "Espacio disponible"

	if selected_cards.is_empty():
		return

	var exchange_card: CardInstance = null
	for card in selected_cards:
		if card.definition != null and card.definition.card_type == CardDefinition.CardType.EXCHANGE:
			exchange_card = card
			break

	if exchange_card != null:
		completion_slots[1].texture = _get_card_texture(exchange_card)
		completion_slots[1].tooltip_text = _get_card_display_text(exchange_card)
		var side_cards: Array[CardInstance] = []
		for card in selected_cards:
			if card != exchange_card:
				side_cards.append(card)
		for side_index in range(side_cards.size()):
			var slot_index: int = 0 if side_index == 0 else 2
			completion_slots[slot_index].texture = _get_card_texture(side_cards[side_index])
			completion_slots[slot_index].tooltip_text = _get_card_display_text(side_cards[side_index])
		return

	if _is_special_card(selected_cards[0]):
		completion_slots[1].texture = _get_card_texture(selected_cards[0])
		completion_slots[1].tooltip_text = _get_card_display_text(selected_cards[0])
		return

	var slot_order: Array[int] = [1, 0, 2]

	for card_index in range(selected_cards.size()):
		var slot_index: int = slot_order[card_index]
		completion_slots[slot_index].texture = _get_card_texture(selected_cards[card_index])
		completion_slots[slot_index].tooltip_text = _get_card_display_text(selected_cards[card_index])


func _is_special_card(card: CardInstance) -> bool:
	if card == null or card.definition == null:
		return false

	return card.definition.card_type == CardDefinition.CardType.ENCHANTMENT or card.definition.card_type == CardDefinition.CardType.GOLD or card.definition.card_type == CardDefinition.CardType.EXCHANGE or card.definition.card_type == CardDefinition.CardType.RECYCLING


func _can_select_card(card: CardInstance) -> bool:
	if selected_cards.has(card):
		return true

	if selected_cards.is_empty():
		return true

	var has_exchange_card: bool = false
	for selected_card in selected_cards:
		if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.EXCHANGE:
			has_exchange_card = true
			break

	if has_exchange_card:
		return card.definition != null and card.definition.card_type != CardDefinition.CardType.EXCHANGE and selected_cards.size() < 3

	if card.definition != null and card.definition.card_type == CardDefinition.CardType.EXCHANGE:
		for selected_card in selected_cards:
			if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.EXCHANGE:
				return false
		return selected_cards.size() < 3

	if _is_special_card(selected_cards[0]):
		return false

	if _is_special_card(card):
		return false

	return selected_cards.size() < 3


func _get_player_color(game_state: GameState, player_id: int) -> Color:
	for player_index in range(game_state.players.size()):
		var player: PlayerState = game_state.players[player_index]
		if player.player_id == player_id:
			if player_index == 0:
				return PLAYER_ONE_COLOR
			return PLAYER_TWO_COLOR

	return RECIPE_COLOR_UNCRAFTED


func _set_recipe_marker_color(marker: Panel, color: Color) -> void:
	var marker_style := StyleBoxFlat.new()
	marker_style.bg_color = color
	marker_style.set_corner_radius_all(8)
	marker_style.set_border_width_all(2)
	marker_style.border_color = color.lightened(0.35)
	marker.add_theme_stylebox_override("panel", marker_style)


func _update_recipe_status(game_state: GameState, active_player: PlayerState) -> void:
	for recipe in GameCatalog.get_recipe_definitions():
		var row: Dictionary = recipe_rows[recipe.recipe_id]
		var marker: Panel = row["marker"]
		var enchantment_marker: Panel = row["enchantment_marker"]
		var recipe_image: TextureRect = row["image"]
		var recipe_label: Label = row["label"]
		var crafted_object: CraftedObject

		for object in game_state.crafted_objects:
			if object.recipe_id == recipe.recipe_id:
				crafted_object = object
				break

		marker.visible = false
		enchantment_marker.visible = false
		_set_recipe_marker_color(enchantment_marker, RECIPE_COLOR_UNCRAFTED)

		if crafted_object != null:
			marker.visible = true
			_set_recipe_marker_color(marker, _get_player_color(game_state, crafted_object.owner_player_id))

			recipe_image.texture = _get_recipe_texture(recipe.recipe_id, "crafted")
			recipe_label.text = "Fabricada"
			continue

		if game_state.enchanted_recipe_ids.has(recipe.recipe_id):
			marker.visible = true
			enchantment_marker.visible = true
			if game_state.enchanted_recipe_owner_ids.has(recipe.recipe_id):
				_set_recipe_marker_color(enchantment_marker, _get_player_color(game_state, int(game_state.enchanted_recipe_owner_ids[recipe.recipe_id])))
			for player in game_state.players:
				if player.crafted_recipe_ids.has(recipe.recipe_id):
					_set_recipe_marker_color(marker, _get_player_color(game_state, player.player_id))
					break

			recipe_image.texture = _get_recipe_texture(recipe.recipe_id, "enchanted")
			recipe_label.text = "Encantada"
			continue

		if game_state.crafted_recipe_ids.has(recipe.recipe_id):
			marker.visible = true
			for player in game_state.players:
				if player.crafted_recipe_ids.has(recipe.recipe_id):
					_set_recipe_marker_color(marker, _get_player_color(game_state, player.player_id))
					break

			recipe_image.texture = _get_recipe_texture(recipe.recipe_id, "crafted")
			recipe_label.text = "Fabricada y retirada"
			continue

		_set_recipe_marker_color(marker, RECIPE_COLOR_UNCRAFTED)
		enchantment_marker.visible = false
		recipe_image.texture = _get_recipe_texture(recipe.recipe_id, "uncrafted")
		recipe_label.text = _get_recipe_material_text(recipe)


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
			description += "\nPagar · -3 puntos y roba 2"

		CardDefinition.CardType.EXCHANGE:
			description += "\nIntercambia dos cartas tuyas por la primera y la última del rival"
		CardDefinition.CardType.RECYCLING:
			description += "\nDescompone la última pieza y recupera sus materiales"

	return description


func _on_hand_card_pressed(card: CardInstance) -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over or not has_drawn_this_turn:
		return

	if selected_cards.has(card):
		selected_cards.erase(card)
		status_label.text = "Carta deseleccionada. Quedan %d cartas seleccionadas." % selected_cards.size()
	else:
		var selecting_exchange: bool = card.definition != null and card.definition.card_type == CardDefinition.CardType.EXCHANGE
		var has_exchange_card: bool = false
		for selected_card in selected_cards:
			if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.EXCHANGE:
				has_exchange_card = true
				break

		if selecting_exchange and has_exchange_card:
			_play_sound("incorrect")
			status_label.text = "Solo puedes colocar una carta Intercambios."
			return

		if selecting_exchange and selected_cards.size() >= 3:
			_play_sound("incorrect")
			status_label.text = "Intercambios necesita dos espacios libres en el área de completar."
			return

		if selecting_exchange:
			for selected_card in selected_cards:
				if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.EXCHANGE:
					_play_sound("incorrect")
					status_label.text = "Intercambios no puede combinarse con otra carta Intercambios."
					return

		if has_exchange_card and card.definition != null and card.definition.card_type == CardDefinition.CardType.EXCHANGE:
			_play_sound("incorrect")
			status_label.text = "Intercambios no puede combinarse con otra carta Intercambios."
			return

		if not selecting_exchange and not has_exchange_card and not selected_cards.is_empty() and (_is_special_card(card) or _is_special_card(selected_cards[0])):
			_play_sound("incorrect")
			status_label.text = "Retira primero la carta especial para colocar otras cartas."
			return

		if selected_cards.size() >= 3:
			_play_sound("incorrect")
			status_label.text = "El área de completar admite tres materiales."
			return

		selected_cards.append(card)
		if selecting_exchange:
			status_label.text = "Intercambios colocado. Selecciona otras dos cartas que no sean Intercambios."
		elif has_exchange_card:
			status_label.text = "Cartas seleccionadas para el intercambio: %d de 2." % (selected_cards.size() - 1)
		elif _is_special_card(card):
			status_label.text = "Carta especial colocada en el espacio central."
		else:
			status_label.text = "Materiales seleccionados: %d de 3." % selected_cards.size()

	_refresh_interface()


func _on_complete_pressed() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	var active_player: PlayerState = game_state.get_active_player()

	if active_player == null or game_state.is_game_over:
		return

	if selected_cards.size() == 3:
		var contains_exchange: bool = false
		for selected_card in selected_cards:
			if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.EXCHANGE:
				contains_exchange = true
				break

		if contains_exchange:
			if not game_controller.use_exchange_card_for_player(active_player, selected_cards):
				_play_sound("incorrect")
				status_label.text = game_controller.exchange_card_manager.last_error
				_refresh_interface()
				return

			selected_cards.clear()
			_play_sound("correct")
			status_label.text = "%s ha utilizado Intercambios y ha cambiado dos cartas con el rival." % active_player.player_name
			_refresh_interface()
			return

	if selected_cards.size() == 1:
		var selected_card: CardInstance = selected_cards[0]
		if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.ENCHANTMENT:
			if not game_controller.enchant_last_object_for_player(active_player, selected_card):
				_play_sound("incorrect")
				status_label.text = game_controller.enchantment_manager.last_error
				_refresh_interface()
				return

			selected_cards.clear()
			_play_sound("correct")
			var round_finished_after_enchantment: bool = game_controller.resolve_player_hand_after_action(active_player)
			if round_finished_after_enchantment:
				has_drawn_this_turn = false
				selected_cards.clear()
				if game_state.is_game_over:
					status_label.text = "%s ha ganado la partida al alcanzar los 100 puntos, incluida la bonificación de ronda." % active_player.player_name
				else:
					status_label.text = "%s se ha quedado sin cartas y gana la ronda: obtiene 10 puntos de bonificación. Comienza la ronda %d." % [active_player.player_name, game_state.round_number]
				_start_initial_turn_timer()
			else:
				status_label.text = "%s ha utilizado un encantamiento y ha obtenido 4 puntos." % active_player.player_name
			_refresh_interface()
			return

		if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.GOLD:
			var cards_drawn: int = game_controller.use_gold_card_for_player(active_player, selected_card)
			if cards_drawn < 0:
				_play_sound("incorrect")
				status_label.text = game_controller.gold_card_manager.last_error
				_refresh_interface()
				return

			selected_cards.clear()
			_play_sound("pickup_card")
			status_label.text = "%s ha utilizado una carta Pagar: pierde 3 puntos y roba %d carta(s)." % [active_player.player_name, cards_drawn]
			_refresh_interface()
			return

		if selected_card.definition != null and selected_card.definition.card_type == CardDefinition.CardType.RECYCLING:
			if not game_controller.use_recycling_card_for_player(active_player, selected_card):
				_play_sound("incorrect")
				status_label.text = game_controller.recycling_card_manager.last_error
				_refresh_interface()
				return

			selected_cards.clear()
			_play_sound("correct")
			var round_finished_after_recycling: bool = game_controller.resolve_player_hand_after_action(active_player)
			if round_finished_after_recycling:
				has_drawn_this_turn = false
				selected_cards.clear()
				if game_state.is_game_over:
					status_label.text = "%s ha ganado la partida al alcanzar los 100 puntos, incluida la bonificación de ronda." % active_player.player_name
				else:
					status_label.text = "%s se ha quedado sin cartas y gana la ronda: obtiene 10 puntos de bonificación. Comienza la ronda %d." % [active_player.player_name, game_state.round_number]
				_start_initial_turn_timer()
			else:
				status_label.text = "%s ha utilizado Reciclar: recupera los materiales y se descuentan los puntos de la pieza." % active_player.player_name
			_refresh_interface()
			return

	var craft_info: Dictionary = _get_selected_craft_info(active_player)
	if craft_info.is_empty():
		_play_sound("incorrect")
		status_label.text = "La combinación seleccionada no coincide con ninguna receta disponible."
		_refresh_interface()
		return

	_open_timing_minigame(craft_info)


func _get_selected_craft_info(active_player: PlayerState) -> Dictionary:
	if selected_cards.size() != 3:
		return {}

	var selected_counts: Dictionary = {}
	var points_x2: int = 0

	for card in selected_cards:
		if card == null or card.definition == null:
			return {}
		if not active_player.hand.has(card):
			return {}
		if card.definition.card_type != CardDefinition.CardType.MATERIAL:
			return {}

		var material_id: StringName = card.definition.material_id
		if not selected_counts.has(material_id):
			selected_counts[material_id] = 0
		selected_counts[material_id] += 1
		points_x2 += card.definition.points_x2

	for recipe in GameCatalog.get_recipe_definitions():
		if game_controller.game_state.crafted_recipe_ids.has(recipe.recipe_id):
			continue
		if selected_counts.size() != recipe.required_materials.size():
			continue

		var matches_recipe: bool = true
		for material_id in recipe.required_materials:
			if not selected_counts.has(material_id):
				matches_recipe = false
				break
			if selected_counts[material_id] != recipe.required_materials[material_id]:
				matches_recipe = false
				break

		if matches_recipe:
			return {
				"name": recipe.display_name,
				"points_x2": points_x2,
				"average_value": float(points_x2) / float(selected_cards.size())
			}

	return {}


func _open_timing_minigame(craft_info: Dictionary) -> void:
	if is_timing_minigame_active:
		return

	pending_craft_name = str(craft_info["name"])
	pending_craft_points_x2 = int(craft_info["points_x2"])

	var average_value: float = float(craft_info["average_value"])
	var difficulty: float = clampf((average_value - 3.0) / 5.0, 0.0, 1.0)

	# Las piezas baratas tienen una zona de acierto amplia; las caras, una más estrecha.
	timing_target_width = lerpf(0.46, 0.12, difficulty)
	timing_perfect_width = timing_target_width * 0.28
	timing_cursor_speed = lerpf(0.65, 1.65, difficulty)
	timing_cursor_position = 0.0
	timing_cursor_direction = 1.0
	timing_success_count = 0
	timing_all_hits_perfect = true
	is_timing_minigame_active = true

	timing_modal = Control.new()
	timing_modal.name = "MinijuegoSincronizacion"
	timing_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	timing_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(timing_modal)

	var dark_background := ColorRect.new()
	dark_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark_background.color = Color(0.0, 0.0, 0.0, 0.78)
	dark_background.mouse_filter = Control.MOUSE_FILTER_STOP
	timing_modal.add_child(dark_background)

	var modal_panel := PanelContainer.new()
	modal_panel.anchor_left = 0.5
	modal_panel.anchor_top = 0.5
	modal_panel.anchor_right = 0.5
	modal_panel.anchor_bottom = 0.5
	modal_panel.offset_left = -330.0
	modal_panel.offset_top = -170.0
	modal_panel.offset_right = 330.0
	modal_panel.offset_bottom = 170.0
	modal_panel.custom_minimum_size = Vector2(660.0, 340.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.075, 0.045, 0.98)
	panel_style.set_border_width_all(3)
	panel_style.border_color = Color(0.72, 0.52, 0.22, 1.0)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 30.0
	panel_style.content_margin_right = 30.0
	panel_style.content_margin_top = 24.0
	panel_style.content_margin_bottom = 24.0
	modal_panel.add_theme_stylebox_override("panel", panel_style)
	timing_modal.add_child(modal_panel)

	var modal_column := VBoxContainer.new()
	modal_column.alignment = BoxContainer.ALIGNMENT_CENTER
	modal_column.add_theme_constant_override("separation", 18)
	modal_panel.add_child(modal_column)

	var title := Label.new()
	title.text = "¡PERFECCIONA EL CRAFTEO!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	modal_column.add_child(title)

	var description := Label.new()
	description.text = "Pulsa GOLPEAR cuando el indicador entre en la zona verde."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 18)
	modal_column.add_child(description)

	timing_track = Control.new()
	timing_track.custom_minimum_size = Vector2(560.0, 58.0)
	timing_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_column.add_child(timing_track)

	var track_background := ColorRect.new()
	track_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track_background.color = Color(0.12, 0.12, 0.12, 1.0)
	timing_track.add_child(track_background)

	timing_target = ColorRect.new()
	timing_target.color = Color(0.12, 0.62, 0.24, 1.0)
	timing_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timing_track.add_child(timing_target)

	timing_perfect_target = ColorRect.new()
	timing_perfect_target.color = Color(0.55, 1.0, 0.48, 1.0)
	timing_perfect_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timing_track.add_child(timing_perfect_target)

	timing_cursor = ColorRect.new()
	timing_cursor.color = Color(1.0, 0.92, 0.58, 1.0)
	timing_cursor.custom_minimum_size = Vector2(6.0, 58.0)
	timing_cursor.size = Vector2(6.0, 58.0)
	timing_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timing_track.add_child(timing_cursor)
	timing_track.resized.connect(_update_timing_bar_layout)

	timing_status_label = Label.new()
	timing_status_label.text = "¡Prepara el golpe!"
	timing_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timing_status_label.add_theme_font_size_override("font_size", 18)
	modal_column.add_child(timing_status_label)

	timing_button = Button.new()
	timing_button.text = "GOLPEAR (1/3)"
	timing_button.custom_minimum_size = Vector2(220.0, 58.0)
	timing_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	timing_button.pressed.connect(_on_timing_strike_pressed)
	_apply_textured_button_style(timing_button)
	modal_column.add_child(timing_button)

	_update_timing_bar_layout()


func _update_timing_bar_layout() -> void:
	if timing_track == null or timing_target == null or timing_perfect_target == null or timing_cursor == null:
		return

	var track_width: float = timing_track.size.x
	var target_width: float = track_width * timing_target_width
	var perfect_width: float = track_width * timing_perfect_width

	timing_target.position = Vector2((track_width - target_width) * 0.5, 0.0)
	timing_target.size = Vector2(target_width, timing_track.size.y)
	timing_perfect_target.position = Vector2((track_width - perfect_width) * 0.5, 0.0)
	timing_perfect_target.size = Vector2(perfect_width, timing_track.size.y)
	timing_cursor.position = Vector2(timing_cursor_position * maxf(0.0, track_width - timing_cursor.size.x), 0.0)
	timing_cursor.size.y = timing_track.size.y


func _on_timing_strike_pressed() -> void:
	if not is_timing_minigame_active:
		return

	var distance_to_center: float = absf(timing_cursor_position - 0.5)
	var hit_perfect: bool = distance_to_center <= timing_perfect_width * 0.5
	var hit_normal: bool = distance_to_center <= timing_target_width * 0.5

	if hit_perfect or hit_normal:
		timing_success_count += 1
		if not hit_perfect:
			timing_all_hits_perfect = false

		if timing_success_count >= 3:
			if hit_perfect:
				timing_status_label.text = "¡TERCER ACIERTO PERFECTO!"
			else:
				timing_status_label.text = "¡TRES ACIERTOS! Crafteo completado."
			_finish_timing_minigame(true, timing_all_hits_perfect)
			return

		if hit_perfect:
			timing_status_label.text = "¡PERFECTO! Aciertos: %d/3. ¡Sigue así!" % timing_success_count
		else:
			timing_status_label.text = "¡ACIERTO! Aciertos: %d/3. Te faltan %d." % [timing_success_count, 3 - timing_success_count]
		timing_button.text = "GOLPEAR (%d/3)" % (timing_success_count + 1)
		timing_cursor_position = 0.0
		timing_cursor_direction = 1.0
		_update_timing_bar_layout()
	else:
		_play_sound("incorrect")
		timing_status_label.text = "¡Fallo! Necesitas 3 aciertos. Conservas los materiales."
		_finish_timing_minigame(false, false)


func _finish_timing_minigame(success: bool, perfect: bool) -> void:
	is_timing_minigame_active = false
	if timing_modal != null:
		timing_modal.queue_free()
	timing_modal = null
	timing_track = null
	timing_cursor = null
	timing_target = null
	timing_perfect_target = null
	timing_status_label = null
	timing_button = null

	if not success:
		status_label.text = "Has fallado el minijuego. Los materiales siguen en tu mano; puedes volver a completar."
		_refresh_interface()
		return

	var game_state: GameState = game_controller.game_state
	var active_player: PlayerState = game_state.get_active_player()
	var crafted_object: CraftedObject = game_controller.craft_selected_cards_for_player(active_player, selected_cards)
	if crafted_object == null:
		_play_sound("incorrect")
		status_label.text = game_controller.crafting_manager.last_error
		_refresh_interface()
		return

	selected_cards.clear()
	_play_sound("correct")
	await _play_craft_reward_animation(crafted_object, active_player)
	var round_finished: bool = game_controller.resolve_player_hand_after_action(active_player)
	if round_finished:
		has_drawn_this_turn = false
		selected_cards.clear()
		if game_state.is_game_over:
			status_label.text = "%s ha ganado la partida al alcanzar los 100 puntos, incluida la bonificación de ronda." % active_player.player_name
		else:
			status_label.text = "%s se ha quedado sin cartas y gana la ronda: obtiene 10 puntos de bonificación. Comienza la ronda %d." % [active_player.player_name, game_state.round_number]
		_start_initial_turn_timer()
	else:
		if perfect:
			status_label.text = "¡Crafteo perfecto! %s ha fabricado %s." % [active_player.player_name, crafted_object.display_name]
		else:
			status_label.text = "%s ha fabricado %s." % [active_player.player_name, crafted_object.display_name]
	_refresh_interface()


func _play_craft_reward_animation(crafted_object: CraftedObject, active_player: PlayerState) -> void:
	if crafted_object == null or active_player == null:
		return

	is_craft_reward_animation_active = true

	var reward_overlay := Control.new()
	reward_overlay.name = "AnimacionRecompensaCrafteo"
	reward_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reward_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	reward_overlay.z_index = 100
	add_child(reward_overlay)

	var dark_background := ColorRect.new()
	dark_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark_background.color = Color(0.0, 0.0, 0.0, 0.76)
	dark_background.mouse_filter = Control.MOUSE_FILTER_STOP
	reward_overlay.add_child(dark_background)

	var reward_column := VBoxContainer.new()
	reward_column.anchor_left = 0.5
	reward_column.anchor_top = 0.5
	reward_column.anchor_right = 0.5
	reward_column.anchor_bottom = 0.5
	reward_column.offset_left = -310.0
	reward_column.offset_top = -290.0
	reward_column.offset_right = 310.0
	reward_column.offset_bottom = 290.0
	reward_column.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_column.add_theme_constant_override("separation", 24)
	reward_overlay.add_child(reward_column)

	var object_title := Label.new()
	object_title.text = crafted_object.display_name.to_upper()
	object_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	object_title.add_theme_font_size_override("font_size", 42)
	reward_column.add_child(object_title)

	var uncrafted_texture: Texture2D = _get_recipe_texture(crafted_object.recipe_id, "uncrafted")
	var crafted_texture: Texture2D = _get_recipe_texture(crafted_object.recipe_id, "crafted")
	var uncrafted_size: Vector2 = uncrafted_texture.get_size() if uncrafted_texture != null else Vector2.ZERO
	var crafted_size: Vector2 = crafted_texture.get_size() if crafted_texture != null else Vector2.ZERO
	var image_container_size := Vector2(
		maxf(uncrafted_size.x, crafted_size.x),
		maxf(uncrafted_size.y, crafted_size.y)
	)

	var object_image_container := Control.new()
	object_image_container.custom_minimum_size = image_container_size
	object_image_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reward_column.add_child(object_image_container)

	var uncrafted_image := TextureRect.new()
	uncrafted_image.anchor_left = 0.5
	uncrafted_image.anchor_top = 0.5
	uncrafted_image.anchor_right = 0.5
	uncrafted_image.anchor_bottom = 0.5
	uncrafted_image.offset_left = -uncrafted_size.x / 2.0
	uncrafted_image.offset_top = -uncrafted_size.y / 2.0
	uncrafted_image.offset_right = uncrafted_size.x / 2.0
	uncrafted_image.offset_bottom = uncrafted_size.y / 2.0
	uncrafted_image.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	uncrafted_image.stretch_mode = TextureRect.STRETCH_KEEP
	uncrafted_image.texture = uncrafted_texture
	uncrafted_image.modulate = Color.WHITE
	uncrafted_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	object_image_container.add_child(uncrafted_image)

	var crafted_image := TextureRect.new()
	crafted_image.anchor_left = 0.5
	crafted_image.anchor_top = 0.5
	crafted_image.anchor_right = 0.5
	crafted_image.anchor_bottom = 0.5
	crafted_image.offset_left = -crafted_size.x / 2.0
	crafted_image.offset_top = -crafted_size.y / 2.0
	crafted_image.offset_right = crafted_size.x / 2.0
	crafted_image.offset_bottom = crafted_size.y / 2.0
	crafted_image.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	crafted_image.stretch_mode = TextureRect.STRETCH_KEEP
	crafted_image.texture = crafted_texture
	crafted_image.modulate = Color(1.0, 1.0, 1.0, 0.0)
	crafted_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	object_image_container.add_child(crafted_image)

	var points_label := Label.new()
	points_label.text = ""
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	points_label.add_theme_font_size_override("font_size", 40)
	points_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.32, 1.0))
	reward_column.add_child(points_label)

	# Ambas versiones permanecen superpuestas y flotan al mismo tiempo.
	var floating_tween := create_tween().set_loops()
	floating_tween.set_trans(Tween.TRANS_SINE)
	floating_tween.set_ease(Tween.EASE_IN_OUT)
	floating_tween.tween_property(uncrafted_image, "offset_top", -12.0, 1.1)
	floating_tween.parallel().tween_property(uncrafted_image, "offset_bottom", -12.0, 1.1)
	floating_tween.parallel().tween_property(crafted_image, "offset_top", -12.0, 1.1)
	floating_tween.parallel().tween_property(crafted_image, "offset_bottom", -12.0, 1.1)
	floating_tween.tween_property(uncrafted_image, "offset_top", 0.0, 1.1)
	floating_tween.parallel().tween_property(uncrafted_image, "offset_bottom", 0.0, 1.1)
	floating_tween.parallel().tween_property(crafted_image, "offset_top", 0.0, 1.1)
	floating_tween.parallel().tween_property(crafted_image, "offset_bottom", 0.0, 1.1)

	await get_tree().create_timer(0.7).timeout

	# La versión crafteada aparece progresivamente por encima de la original.
	var image_tween := create_tween()
	image_tween.tween_property(crafted_image, "modulate:a", 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await image_tween.finished

	await get_tree().create_timer(1.2).timeout

	var final_score: float = active_player.get_score_points()
	var earned_points: float = float(crafted_object.points_x2) / 2.0
	var initial_score: float = final_score - earned_points
	points_label.text = "+%s puntos" % String.num(earned_points, 1).replace(".", ",")

	var score_tween := create_tween()
	score_tween.tween_method(
		func(value: float) -> void:
			points_label.text = "+%s puntos  ·  Total: %s" % [
				String.num(earned_points, 1).replace(".", ","),
				String.num(value, 1).replace(".", ",")
			],
		initial_score,
		final_score,
		1.8
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await score_tween.finished

	await get_tree().create_timer(1.5).timeout

	# El modal completo se desvanece suavemente antes de desaparecer.
	var fade_tween := create_tween()
	fade_tween.set_trans(Tween.TRANS_SINE)
	fade_tween.set_ease(Tween.EASE_IN_OUT)
	fade_tween.tween_property(reward_overlay, "modulate:a", 0.0, 1.2)
	await fade_tween.finished
	floating_tween.kill()
	reward_overlay.queue_free()

	is_craft_reward_animation_active = false


func _on_draw_pressed() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over or has_drawn_this_turn:
		return

	var active_player: PlayerState = game_state.get_active_player()
	if active_player == null:
		return

	var drawn_card: CardInstance = game_controller.draw_card_for_player(active_player)
	if drawn_card == null:
		_play_sound("incorrect")
		status_label.text = "No se pudo robar: comprueba el mazo y el espacio disponible en la mano."
		_refresh_interface()
		return

	has_drawn_this_turn = true
	_play_sound("pickup_card")
	selected_cards.clear()
	status_label.text = "%s ha robado una carta." % active_player.player_name
	_refresh_interface()


func _on_pickup_discard_pressed() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over or has_drawn_this_turn:
		return

	var active_player: PlayerState = game_state.get_active_player()
	if active_player == null:
		return

	var picked_card: CardInstance = game_controller.take_last_discarded_card_for_player(active_player)
	if picked_card == null:
		status_label.text = "No se puede recoger la carta descartada."
		_refresh_interface()
		return

	has_drawn_this_turn = true
	_play_sound("pickup_card")
	selected_cards.clear()
	status_label.text = "%s ha recogido la última carta descartada." % active_player.player_name
	_refresh_interface()


func _on_undo_pressed() -> void:
	if selected_cards.is_empty():
		return

	selected_cards.clear()
	status_label.text = "Se han deseleccionado todas las cartas."
	_refresh_interface()


func _on_discard_pressed() -> void:
	if game_controller == null or game_controller.game_state == null:
		return

	var game_state: GameState = game_controller.game_state
	if game_state.is_game_over or selected_cards.size() != 1:
		return

	var active_player: PlayerState = game_state.get_active_player()
	if active_player == null:
		return

	var discarded_card: CardInstance = selected_cards[0]
	var hand_index: int = active_player.hand.find(discarded_card)
	if hand_index < 0:
		status_label.text = "La carta seleccionada ya no está en tu mano."
		selected_cards.clear()
		_refresh_interface()
		return

	var removed_card: CardInstance = game_controller.discard_card_from_player(active_player, hand_index)
	if removed_card == null:
		_play_sound("incorrect")
		status_label.text = "No se pudo descartar la carta seleccionada."
		_refresh_interface()
		return

	var finished_player_name: String = active_player.player_name
	var round_finished: bool = game_controller.resolve_player_hand_after_action(active_player)
	if not round_finished:
		_advance_to_next_player()
	else:
		has_drawn_this_turn = false
		selected_cards.clear()

	_start_initial_turn_timer()

	if round_finished:
		if game_state.is_game_over:
			status_label.text = "%s ha ganado la partida al alcanzar los 100 puntos, incluida la bonificación de ronda." % finished_player_name
		else:
			status_label.text = "%s se ha quedado sin cartas y gana la ronda: obtiene 10 puntos de bonificación. Comienza la ronda %d." % [finished_player_name, game_state.round_number]
	else:
		var next_player: PlayerState = game_state.get_active_player()
		status_label.text = "%s ha descartado %s. Ahora juega %s." % [
			finished_player_name,
			removed_card.definition.display_name,
			next_player.player_name
		]
	_refresh_interface()


func _configure_visual_resources() -> void:
	var game_theme := Theme.new()
	game_theme.default_font = load("res://assets/fonts/MedievalSharp-Regular.ttf") as Font
	game_theme.default_font_size = 22

	var texto_dorado := Color(1.0, 0.9, 0.62, 1.0)
	var contorno_oscuro := Color(0.05, 0.03, 0.01, 1.0)

	game_theme.set_color("font_color", "Label", texto_dorado)
	game_theme.set_color("font_outline_color", "Label", contorno_oscuro)
	game_theme.set_constant("outline_size", "Label", 5)

	game_theme.set_color("default_color", "RichTextLabel", texto_dorado)
	game_theme.set_color("font_outline_color", "RichTextLabel", contorno_oscuro)
	game_theme.set_constant("outline_size", "RichTextLabel", 5)

	game_theme.set_color("font_color", "Button", texto_dorado)
	game_theme.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.78, 1.0))
	game_theme.set_color("font_pressed_color", "Button", Color(0.9, 0.76, 0.42, 1.0))
	game_theme.set_color("font_disabled_color", "Button", Color(0.72, 0.64, 0.45, 1.0))
	game_theme.set_color("font_outline_color", "Button", contorno_oscuro)
	game_theme.set_constant("outline_size", "Button", 5)

	theme = game_theme


func _configure_audio_resources() -> void:
	sound_player = AudioStreamPlayer.new()
	sound_player.name = "EfectosDeSonido"
	add_child(sound_player)

	music_player = AudioStreamPlayer.new()
	music_player.name = "Musica"
	music_player.volume_db = -12.0
	var music_stream := load("res://assets/Sonds/music/adrihuwu-adrihuwu-mining-and-crafting-209104.mp3") as AudioStreamMP3
	if music_stream != null:
		music_stream.loop = true
		music_player.stream = music_stream
		add_child(music_player)
		music_player.play()


func _play_sound(sound_name: String) -> void:
	if sound_player == null:
		return

	var sound_path: String = "res://assets/Sonds/effects/%s.mp3" % sound_name
	var sound_stream := load(sound_path) as AudioStream
	if sound_stream == null:
		return

	sound_player.stream = sound_stream
	sound_player.play()


func _load_texture(path: String) -> Texture2D:
	if texture_cache.has(path):
		return texture_cache[path] as Texture2D

	if not ResourceLoader.exists(path):
		push_warning("No se encontró el recurso visual: %s" % path)
		return null

	var loaded_texture := load(path) as Texture2D
	if loaded_texture == null:
		push_warning("No se pudo cargar la textura: %s" % path)
		return null

	texture_cache[path] = loaded_texture
	return loaded_texture


func _apply_hand_card_style(card_button: Button) -> void:
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	normal_style.set_corner_radius_all(14)
	normal_style.set_border_width_all(0)

	var hover_style := normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.48, 0.32, 0.12, 0.88)
	hover_style.set_border_width_all(3)
	hover_style.border_color = Color(1.0, 0.82, 0.38, 1.0)
	hover_style.shadow_color = Color(1.0, 0.72, 0.22, 0.55)
	hover_style.shadow_size = 8

	var pressed_style := hover_style.duplicate() as StyleBoxFlat
	var disabled_style := normal_style.duplicate() as StyleBoxFlat

	card_button.add_theme_stylebox_override("normal", normal_style)
	card_button.add_theme_stylebox_override("hover", hover_style)
	card_button.add_theme_stylebox_override("pressed", pressed_style)
	card_button.add_theme_stylebox_override("disabled", disabled_style)

func _add_button_image(target_button: Button, image_texture: Texture2D, inset: float = 0.0, fill_slot: bool = true, horizontal_inset: float = -1.0) -> TextureRect:
	if image_texture == null:
		target_button.text = "Imagen no disponible"
		return null

	target_button.text = ""
	var image := TextureRect.new()
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side_inset := inset
	if horizontal_inset >= 0.0:
		side_inset = horizontal_inset
	image.offset_left = side_inset
	image.offset_top = inset
	image.offset_right = -side_inset
	image.offset_bottom = -inset
	image.texture = image_texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if fill_slot:
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_button.add_child(image)
	return image


func _get_card_texture(card: CardInstance) -> Texture2D:
	if card == null or card.definition == null:
		return null

	var definition: CardDefinition = card.definition
	var texture_path: String = ""

	match definition.card_type:
		CardDefinition.CardType.MATERIAL:
			var material_textures: Dictionary = {
				&"ore": "minerals",
				&"wood": "wood",
				&"cloth": "fabric",
				&"magic_stone": "magical_stone",
				&"rope": "rope",
				&"hide": "leather"
			}
			var material_file: String = material_textures.get(definition.material_id, "")
			if not material_file.is_empty():
				texture_path = "res://assets/sprites/cards/materials/%s.png" % material_file
		CardDefinition.CardType.ENCHANTMENT:
			texture_path = "res://assets/sprites/cards/enchantments/%s.png" % String(definition.recipe_id)
		CardDefinition.CardType.GOLD:
			texture_path = "res://assets/sprites/cards/specials/to_pay.png"
		CardDefinition.CardType.EXCHANGE:
			texture_path = "res://assets/sprites/cards/specials/exchanges.png"
		CardDefinition.CardType.RECYCLING:
			texture_path = "res://assets/sprites/cards/specials/recycle.png"

	if texture_path.is_empty():
		return null

	return _load_texture(texture_path)


func _get_recipe_texture(recipe_id: StringName, visual_state: String) -> Texture2D:
	var texture_path: String = "res://assets/sprites/crafts/%s/%s.png" % [visual_state, String(recipe_id)]
	return _load_texture(texture_path)


func _on_initialization_failed(errors: Array[String]) -> void:
	if errors.is_empty():
		status_label.text = "No se pudo iniciar la partida."
	else:
		status_label.text = "No se pudo iniciar la partida: " + errors[0]

	draw_button.disabled = true
	discard_button.disabled = true
	completion_button.disabled = true
