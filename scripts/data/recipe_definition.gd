class_name RecipeDefinition
extends Resource

@export var recipe_id: StringName
@export var display_name: String
@export var required_materials: Dictionary[StringName, int] = {}
