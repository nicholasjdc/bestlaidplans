# PlaytestController.gd - Basic controller for manual playtesting
extends Node

const GameState = preload("res://scripts/GameState.gd")
const Player = preload("res://scripts/Player.gd")
const Card = preload("res://scripts/Card.gd")
const CardDatabase = preload("res://scripts/CardDatabase.gd")

@export var use_random_cards: bool = true
@export var random_card_count: int = 50
@export var ai_enabled: bool = true

var game_state: GameState
var player1: Player
var player2: Player
var card_db: CardDatabase

signal game_ready
signal turn_changed(player_id: int)
signal card_played(card: Card, player_id: int)
signal game_over(winner_id: int)

func _ready():
	initialize_playtest()

func initialize_playtest():
	"""Set up a playtest game"""
	print("=== Initializing Playtest ===")

	# Create card database
	card_db = CardDatabase.new()
	add_child(card_db)

	# Generate random cards if enabled
	if use_random_cards:
		print("Generating ", random_card_count, " random cards...")
		card_db.generate_random_cards(random_card_count)
		print("Cards in database: ", card_db.cards.size())

	# Create players
	player1 = Player.new()
	player2 = Player.new()
	add_child(player1)
	add_child(player2)

	# Create random decks
	var deck1 = card_db.create_random_deck(40)
	var deck2 = card_db.create_random_deck(40)

	player1.initialize(0, "Player 1", deck1)
	player2.initialize(1, "Player 2 (AI)" if ai_enabled else "Player 2", deck2)

	# Give each player 2 starting plans
	for player in [player1, player2]:
		for i in range(2):
			var plan = Card.new()
			plan.initialize({
				"type": Card.CardType.PLAN,
				"plan_durability": 12,
				"name": "Plan %d" % (i + 1)
			})
			plan.owner_player = player
			player.add_plan(plan)

	# Create game state
	game_state = GameState.new()
	add_child(game_state)

	# Connect signals
	game_state.connect("turn_changed", _on_turn_changed)
	game_state.connect("game_ended", _on_game_ended)

	# Start game
	game_state.initialize_game(player1, player2)

	print("=== Playtest Ready ===")
	print("Player 1 deck: ", player1.deck.size(), " cards")
	print("Player 2 deck: ", player2.deck.size(), " cards")
	print("Player 1 hand: ", player1.hand.size(), " cards")
	print("Player 2 hand: ", player2.hand.size(), " cards")

	emit_signal("game_ready")

func _on_turn_changed(player_id: int):
	"""Handle turn change"""
	print("\n--- Turn ", game_state.turn_number, ": Player ", player_id + 1, "'s turn ---")
	emit_signal("turn_changed", player_id)

	# If AI's turn, let AI play
	if ai_enabled and player_id == 1:
		# Delay AI action slightly so human can see
		await get_tree().create_timer(0.5).timeout
		ai_take_turn()

func _on_game_ended(winner_id: int):
	"""Handle game end"""
	print("\n=== GAME OVER ===")
	print("Winner: Player ", winner_id + 1)
	emit_signal("game_over", winner_id)

func player_play_card_from_hand(player_id: int, card_index: int):
	"""Player plays a card from their hand by index"""
	var player = game_state.players[player_id]

	if card_index < 0 or card_index >= player.hand.size():
		print("Invalid card index: ", card_index)
		return false

	var card = player.hand[card_index]

	# Check if can play
	if not game_state.can_play_card_now(card):
		print("Cannot play card at this time!")
		return false

	if not card.can_be_played(player.current_power, player.current_influence):
		print("Not enough resources!")
		return false

	# Play the card
	game_state.play_card(player_id, card)
	emit_signal("card_played", card, player_id)
	return true

func player_play_power_from_hand(player_id: int, card_index: int):
	"""Player plays a card as power source"""
	var player = game_state.players[player_id]

	if card_index < 0 or card_index >= player.hand.size():
		print("Invalid card index: ", card_index)
		return false

	var card = player.hand[card_index]
	player.play_card_as_power(card)
	print("Player ", player_id + 1, " played power (now ", player.max_power, "/", player.max_power, ")")
	return true

func player_end_turn(player_id: int):
	"""Player ends their turn"""
	if game_state.current_player != player_id:
		print("Not your turn!")
		return false

	game_state.pass_priority(player_id)
	return true

func player_attack(player_id: int, attacker_indices: Array):
	"""Player attacks with selected creatures"""
	var player = game_state.players[player_id]
	var opponent = game_state.players[1 - player_id]

	if attacker_indices.is_empty():
		print("No attackers selected!")
		return false

	var attackers = []
	var targets = {}

	for idx in attacker_indices:
		if idx >= 0 and idx < player.battlefield.size():
			var attacker = player.battlefield[idx]
			attackers.append(attacker)
			# Target opponent's front plan by default
			var target_plan = opponent.get_front_plan()
			if target_plan:
				targets[attacker] = target_plan

	if attackers.is_empty():
		print("No valid attackers!")
		return false

	game_state.start_attack(player_id, attackers, targets)
	print("Player ", player_id + 1, " attacking with ", attackers.size(), " creatures")
	return true

# =============================================================================
# SIMPLE AI
# =============================================================================

func ai_take_turn():
	"""Simple AI takes its turn"""
	var ai_player_id = 1
	var ai = player2

	print("[AI] Taking turn...")

	# Phase 1: Play a power if we can
	if ai.can_play_power_this_turn and not ai.hand.is_empty():
		var power_card = ai.hand[0]  # Just play first card as power
		ai.play_card_as_power(power_card)
		print("[AI] Played power (", ai.max_power, "/", ai.max_power, ")")

	# Phase 2: Play cards from hand if we have power
	if ai.current_power > 0:
		for card in ai.hand:
			if card.can_be_played(ai.current_power, ai.current_influence):
				if game_state.can_play_card_now(card):
					game_state.play_card(ai_player_id, card)
					print("[AI] Played: ", card.card_name)
					break  # Play one card per turn

	# Wait a moment
	await get_tree().create_timer(0.3).timeout

	# Phase 3: Attack if we have creatures and attack token
	if ai.has_attack_token and not ai.battlefield.is_empty():
		var attackers = []
		var targets = {}
		var opponent = player1

		# Attack with all untapped creatures
		for creature in ai.battlefield:
			if not creature.is_tapped:
				attackers.append(creature)
				var target_plan = opponent.get_front_plan()
				if target_plan:
					targets[creature] = target_plan

		if not attackers.is_empty():
			game_state.start_attack(ai_player_id, attackers, targets)
			print("[AI] Attacking with ", attackers.size(), " creatures")
			# Wait for combat
			await get_tree().create_timer(0.3).timeout
			# Pass to resolve combat
			game_state.pass_priority(ai_player_id)
			return

	# Phase 4: End turn
	await get_tree().create_timer(0.2).timeout
	game_state.pass_priority(ai_player_id)
	print("[AI] Ending turn")

func get_game_state_info() -> Dictionary:
	"""Get current game state for UI"""
	return {
		"current_player": game_state.current_player,
		"turn_number": game_state.turn_number,
		"phase": game_state.current_phase,
		"player1_power": "%d/%d" % [player1.current_power, player1.max_power],
		"player2_power": "%d/%d" % [player2.current_power, player2.max_power],
		"player1_hand_size": player1.hand.size(),
		"player2_hand_size": player2.hand.size(),
		"player1_battlefield_size": player1.battlefield.size(),
		"player2_battlefield_size": player2.battlefield.size(),
		"player1_plans": player1.plan_layers.size(),
		"player2_plans": player2.plan_layers.size()
	}
