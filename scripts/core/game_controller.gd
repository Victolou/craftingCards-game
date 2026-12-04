class_name GameController
extends Node

signal game_initialized(game_state: GameState)
signal initialization_failed(errors: Array[String])

var game_state: GameState


func initialize_game() -> bool:
	var catalog_errors := GameCatalog.validate_catalog()
	if not catalog_errors.is_empty():
		initialization_failed.emit(catalog_errors)
		return false

	game_state = GameState.new()
	game_state.players.append(PlayerState.new(1, "Jugador 1"))
	game_state.players.append(PlayerState.new(2, "Jugador 2"))
	game_state.deck = GameCatalog.create_deck()
	game_state.deck.shuffle()

	game_initialized.emit(game_state)
	return true
