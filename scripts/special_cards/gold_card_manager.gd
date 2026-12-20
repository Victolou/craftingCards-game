class_name GoldCardManager
extends RefCounted

const GOLD_COST_X2: int = 6
const REQUIRED_FREE_HAND_SLOTS: int = 2
const MAX_CARDS_TO_DRAW: int = 2
const VICTORY_SCORE_X2: int = 70

var last_error: String = ""


func can_use_gold_card(game_state: GameState, player: PlayerState, gold_card: CardInstance) -> bool:
	if game_state == null or player == null or gold_card == null:
		return false

	if game_state.is_game_over or not game_state.players.has(player):
		return false

	if not player.hand.has(gold_card) or gold_card.definition == null:
		return false

	if gold_card.definition.card_type != CardDefinition.CardType.GOLD:
		return false

	if player.get_score_points() < 3.0:
		return false

	if not player.has_hand_space(REQUIRED_FREE_HAND_SLOTS):
		return false

	return not game_state.deck.is_empty()


func use_gold_card(game_state: GameState, player: PlayerState, gold_card: CardInstance) -> int:
	last_error = ""

	if game_state == null or player == null:
		last_error = "No se ha podido acceder a la partida o al jugador."
		return -1

	if game_state.is_game_over:
		last_error = "La partida ya ha terminado."
		return -1

	if not game_state.players.has(player):
		last_error = "El jugador no pertenece a esta partida."
		return -1

	if gold_card == null or gold_card.definition == null:
		last_error = "No se ha seleccionado una moneda de oro válida."
		return -1

	if not player.hand.has(gold_card):
		last_error = "La moneda de oro ya no está en tu mano."
		return -1

	if gold_card.definition.card_type != CardDefinition.CardType.GOLD:
		last_error = "La carta seleccionada no es una moneda de oro."
		return -1

	if player.get_score_points() < 3.0:
		last_error = "Necesitas al menos 3 puntos para utilizar una moneda de oro."
		return -1

	if not player.has_hand_space(REQUIRED_FREE_HAND_SLOTS):
		last_error = "Necesitas al menos 2 espacios libres en tu mano antes de utilizar la moneda."
		return -1

	if game_state.deck.is_empty():
		last_error = "No quedan cartas en el mazo para robar."
		return -1

	player.hand.erase(gold_card)
	player.add_points(-GOLD_COST_X2)

	var cards_drawn: int = 0
	var cards_to_draw: int = mini(MAX_CARDS_TO_DRAW, game_state.deck.size())

	for draw_index in range(cards_to_draw):
		var drawn_card: CardInstance = game_state.deck.pop_back()
		if player.add_card(drawn_card):
			cards_drawn += 1
		else:
			game_state.deck.append(drawn_card)
			break

	if cards_drawn == 0:
		last_error = "No se ha podido robar ninguna carta."
		return -1

	return cards_drawn
