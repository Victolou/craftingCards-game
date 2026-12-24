class_name ExchangeCardManager
extends RefCounted

var last_error: String = ""


func can_use_exchange_card(game_state: GameState, player: PlayerState, selected_cards: Array[CardInstance]) -> bool:
	if game_state == null or player == null or game_state.is_game_over:
		return false

	if not game_state.players.has(player) or selected_cards.size() != 3:
		return false

	var opponent: PlayerState = game_state.get_opponent_of(player)
	if opponent == null or opponent.hand.size() < 2:
		return false

	var exchange_count: int = 0
	for card in selected_cards:
		if card == null or card.definition == null or not player.hand.has(card):
			return false
		if card.definition.card_type == CardDefinition.CardType.EXCHANGE:
			exchange_count += 1

	return exchange_count == 1


func use_exchange_card(game_state: GameState, player: PlayerState, selected_cards: Array[CardInstance]) -> bool:
	last_error = ""

	if game_state == null or player == null:
		last_error = "No se ha podido acceder a la partida o al jugador."
		return false

	if game_state.is_game_over or not game_state.players.has(player):
		last_error = "No se puede utilizar Intercambios en este momento."
		return false

	if selected_cards.size() != 3:
		last_error = "Debes colocar Intercambios y otras dos cartas en el área de completar."
		return false

	var opponent: PlayerState = game_state.get_opponent_of(player)
	if opponent == null or opponent.hand.size() < 2:
		last_error = "El rival necesita tener al menos dos cartas para realizar el intercambio."
		return false

	var exchange_card: CardInstance
	var cards_to_exchange: Array[CardInstance] = []

	for card in selected_cards:
		if card == null or card.definition == null or not player.hand.has(card):
			last_error = "Una de las cartas seleccionadas ya no está en tu mano."
			return false

		if card.definition.card_type == CardDefinition.CardType.EXCHANGE:
			if exchange_card != null:
				last_error = "Solo puedes utilizar una carta Intercambios."
				return false
			exchange_card = card
		else:
			if card.definition.card_type != CardDefinition.CardType.MATERIAL:
				last_error = "Intercambios solo puede combinarse con dos cartas de material."
				return false
			cards_to_exchange.append(card)

	if exchange_card == null or cards_to_exchange.size() != 2:
		last_error = "Debes seleccionar una carta Intercambios y otras dos cartas."
		return false

	var opponent_first_card: CardInstance = opponent.hand[0]
	var opponent_last_card: CardInstance = opponent.hand[opponent.hand.size() - 1]

	player.hand.erase(exchange_card)
	for card in cards_to_exchange:
		player.hand.erase(card)

	opponent.hand.remove_at(opponent.hand.size() - 1)
	opponent.hand.remove_at(0)

	for card in cards_to_exchange:
		opponent.add_card(card)

	player.add_card(opponent_first_card)
	player.add_card(opponent_last_card)

	return true
