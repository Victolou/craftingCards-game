class_name CardDefinition
extends Resource

enum CardType {
	MATERIAL,
	ENCHANTMENT,
	GOLD,
	EXCHANGE,
	RECYCLING
}

@export var card_id: StringName
@export var display_name: String
@export var card_type: CardType = CardType.MATERIAL
@export var material_id: StringName
@export var recipe_id: StringName
@export var points_x2: int = 0
