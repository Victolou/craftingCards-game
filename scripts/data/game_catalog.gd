class_name GameCatalog
extends RefCounted

const EXPECTED_DECK_SIZE: int = 42
const GOLD_CARD_COUNT: int = 3
const EXCHANGE_CARD_COUNT: int = 2
const RECYCLING_CARD_COUNT: int = 1

const MATERIAL_ORE: StringName = &"ore"
const MATERIAL_WOOD: StringName = &"wood"
const MATERIAL_CLOTH: StringName = &"cloth"
const MATERIAL_MAGIC_STONE: StringName = &"magic_stone"
const MATERIAL_ROPE: StringName = &"rope"
const MATERIAL_HIDE: StringName = &"hide"


static func get_material_definitions() -> Array[MaterialDefinition]:
	var materials: Array[MaterialDefinition] = []

	materials.append(_make_material(MATERIAL_ORE, "Mineral", 4, 7))
	materials.append(_make_material(MATERIAL_WOOD, "Madera", 4, 4))
	materials.append(_make_material(MATERIAL_CLOTH, "Tela", 7, 4))
	materials.append(_make_material(MATERIAL_MAGIC_STONE, "Piedra mágica", 8, 5))
	materials.append(_make_material(MATERIAL_ROPE, "Cuerda", 3, 2))
	materials.append(_make_material(MATERIAL_HIDE, "Piel", 6, 5))

	return materials


static func get_recipe_definitions() -> Array[RecipeDefinition]:
	var recipes: Array[RecipeDefinition] = []

	recipes.append(_make_recipe(&"sword", "Espada", {MATERIAL_ORE: 2, MATERIAL_WOOD: 1}))
	recipes.append(_make_recipe(&"shield", "Escudo", {MATERIAL_ORE: 2, MATERIAL_HIDE: 1}))
	recipes.append(_make_recipe(&"bow", "Arco", {MATERIAL_WOOD: 2, MATERIAL_ROPE: 1}))
	recipes.append(_make_recipe(&"staff", "Bastón", {MATERIAL_WOOD: 1, MATERIAL_MAGIC_STONE: 2}))
	recipes.append(_make_recipe(&"robe", "Toga", {MATERIAL_CLOTH: 3}))
	recipes.append(_make_recipe(&"helmet", "Yelmo", {MATERIAL_ORE: 2, MATERIAL_HIDE: 1}))
	recipes.append(_make_recipe(&"leather_boots", "Botas de cuero", {MATERIAL_HIDE: 2, MATERIAL_ROPE: 1}))
	recipes.append(_make_recipe(&"mystic_pendant", "Colgante místico", {MATERIAL_MAGIC_STONE: 2, MATERIAL_ORE: 1}))
	recipes.append(_make_recipe(&"mystic_bracelet", "Brazalete místico", {MATERIAL_CLOTH: 1, MATERIAL_MAGIC_STONE: 1, MATERIAL_HIDE: 1}))

	return recipes


static func create_deck() -> Array[CardInstance]:
	var deck: Array[CardInstance] = []

	for material in get_material_definitions():
		for copy_index in range(material.card_count):
			var card := CardDefinition.new()
			card.card_id = StringName("%s_%02d" % [material.material_id, copy_index + 1])
			card.display_name = material.display_name
			card.card_type = CardDefinition.CardType.MATERIAL
			card.material_id = material.material_id
			card.points_x2 = material.points_x2
			deck.append(CardInstance.new(card))

	for recipe in get_recipe_definitions():
		var enchantment := CardDefinition.new()
		enchantment.card_id = StringName("enchantment_%s" % recipe.recipe_id)
		enchantment.display_name = "Encantamiento: %s" % recipe.display_name
		enchantment.card_type = CardDefinition.CardType.ENCHANTMENT
		enchantment.recipe_id = recipe.recipe_id
		enchantment.points_x2 = 8
		deck.append(CardInstance.new(enchantment))

	for copy_index in range(GOLD_CARD_COUNT):
		var gold := CardDefinition.new()
		gold.card_id = StringName("gold_%02d" % [copy_index + 1])
		gold.display_name = "Pagar"
		gold.card_type = CardDefinition.CardType.GOLD
		deck.append(CardInstance.new(gold))

	for copy_index in range(EXCHANGE_CARD_COUNT):
		var exchange := CardDefinition.new()
		exchange.card_id = StringName("exchange_%02d" % [copy_index + 1])
		exchange.display_name = "Intercambios"
		exchange.card_type = CardDefinition.CardType.EXCHANGE
		deck.append(CardInstance.new(exchange))

	for copy_index in range(RECYCLING_CARD_COUNT):
		var recycling := CardDefinition.new()
		recycling.card_id = StringName("recycling_%02d" % [copy_index + 1])
		recycling.display_name = "Reciclar"
		recycling.card_type = CardDefinition.CardType.RECYCLING
		deck.append(CardInstance.new(recycling))

	return deck


static func validate_catalog() -> Array[String]:
	var errors: Array[String] = []
	var materials := get_material_definitions()
	var recipes := get_recipe_definitions()
	var deck := create_deck()
	var material_ids: Array[StringName] = []

	for material in materials:
		material_ids.append(material.material_id)

	if deck.size() != EXPECTED_DECK_SIZE:
		errors.append("El mazo debe tener %d cartas; actualmente tiene %d." % [EXPECTED_DECK_SIZE, deck.size()])

	if materials.size() != 6:
		errors.append("Deben existir exactamente 6 materiales.")

	if recipes.size() != 9:
		errors.append("Deben existir exactamente 9 recetas.")

	for recipe in recipes:
		for material_id in recipe.required_materials:
			if not material_ids.has(material_id):
				errors.append("La receta %s utiliza un material desconocido: %s." % [recipe.recipe_id, material_id])

	return errors


static func _make_material(material_id: StringName, display_name: String, points_x2: int, card_count: int) -> MaterialDefinition:
	var material := MaterialDefinition.new()
	material.material_id = material_id
	material.display_name = display_name
	material.points_x2 = points_x2
	material.card_count = card_count
	return material


static func _make_recipe(recipe_id: StringName, display_name: String, required_materials: Dictionary) -> RecipeDefinition:
	var recipe := RecipeDefinition.new()
	recipe.recipe_id = recipe_id
	recipe.display_name = display_name
	for material_id in required_materials:
		recipe.required_materials[material_id] = required_materials[material_id]
	return recipe
