class_name DeckManager
extends RefCounted

const INITIAL_HAND_SIZE: int = 8


func shuffle_deck(game_state: GameState) -> void:
	if game_state == null:
		return

	game_state.deck.shuffle()


func deal_initial_hands(game_state: GameState, hand_size: int = INITIAL_HAND_SIZE) -> bool:
	if game_state == null or hand_size < 0:
		return false

	if game_state.players.is_empty():
		return false

	if game_state.deck.size() < game_state.players.size() * hand_size:
		return false

	for player in game_state.players:
		if player == null or not player.hand.is_empty():
			return false

	for card_index in range(hand_size):
		for player in game_state.players:
			if not draw_card(game_state, player):
				return false

	return true


func draw_card(game_state: GameState, player: PlayerState) -> CardInstance:
	if game_state == null or player == null:
		return null

	if not player.has_hand_space():
		return null

	if game_state.deck.is_empty():
		return null

	var card: CardInstance = game_state.deck.pop_back()
	if not player.add_card(card):
		game_state.deck.append(card)
		return null

	return card


func take_last_discarded_card(game_state: GameState, player: PlayerState) -> CardInstance:
	if game_state == null or player == null:
		return null

	if not player.has_hand_space():
		return null

	if game_state.discard_pile.is_empty():
		return null

	var card: CardInstance = game_state.discard_pile.pop_back()
	if not player.add_card(card):
		game_state.discard_pile.append(card)
		return null

	for discard_index in range(game_state.discard_pile.size() - 1, -1, -1):
		game_state.deck.push_front(game_state.discard_pile[discard_index])

	game_state.discard_pile.clear()

	return card


func discard_card(game_state: GameState, player: PlayerState, hand_index: int) -> CardInstance:
	if game_state == null or player == null:
		return null

	var card: CardInstance = player.remove_card_at(hand_index)
	if card == null:
		return null

	game_state.discard_pile.append(card)
	return card


func discard_last_card(game_state: GameState, player: PlayerState) -> CardInstance:
	if player == null or player.hand.is_empty():
		return null

	return discard_card(game_state, player, player.hand.size() - 1)
