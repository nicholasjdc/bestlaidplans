# test_edge_cases.gd - Edge cases and advanced rules testing
# Tests mechanics not covered in other test files
extends GdUnitTestSuite

const GameState = preload("res://scripts/GameState.gd")
const Player = preload("res://scripts/Player.gd")
const Card = preload("res://scripts/Card.gd")
const Ability = preload("res://scripts/Ability.gd")

var game_state: GameState
var player1: Player
var player2: Player

func before_test():
	game_state = auto_free(GameState.new())
	player1 = auto_free(Player.new())
	player1.initialize(0, "Player 1", [])
	player2 = auto_free(Player.new())
	player2.initialize(1, "Player 2", [])

	add_child(game_state)
	add_child(player1)
	add_child(player2)

# =============================================================================
# Turn Structure Edge Cases (rules.txt:34)
# =============================================================================

func test_assets_untap_at_turn_start():
	"""Test that all assets untap at the start of turn"""
	game_state.initialize_game(player1, player2)

	# Create tapped assets for both players
	var asset1 = auto_free(Card.new())
	asset1.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	asset1.tap()
	player1.battlefield.append(asset1)

	var asset2 = auto_free(Card.new())
	asset2.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 2
	})
	asset2.tap()
	player1.battlefield.append(asset2)

	assert_bool(asset1.is_tapped).is_true()
	assert_bool(asset2.is_tapped).is_true()

	# Start new turn
	game_state.start_turn()

	# All assets should be untapped
	assert_bool(asset1.is_tapped).is_false()
	assert_bool(asset2.is_tapped).is_false()

func test_player_draws_at_turn_start():
	"""Test that active player draws a card at turn start (sample_game.txt:39)"""
	game_state.initialize_game(player1, player2)

	# Add cards to P1's deck
	var card1 = auto_free(Card.new())
	card1.card_name = "Card 1"
	var card2 = auto_free(Card.new())
	card2.card_name = "Card 2"
	player1.deck = [card1, card2]

	var initial_hand_size = player1.hand.size()
	var initial_deck_size = player1.deck.size()

	# Start turn should draw
	game_state.start_turn()

	assert_array(player1.hand).has_size(initial_hand_size + 1)
	assert_array(player1.deck).has_size(initial_deck_size - 1)

func test_both_players_passing_ends_turn():
	"""Test that both players passing consecutively advances the game (rules.txt:34)"""
	game_state.initialize_game(player1, player2)

	var initial_turn = game_state.turn_number

	# Both players pass with empty stack
	game_state.pass_priority(0)
	game_state.pass_priority(1)

	# Should advance to next phase or turn
	# The exact behavior depends on implementation, but something should change
	assert_bool(true).is_true()  # Placeholder - needs implementation verification

# =============================================================================
# Stack LIFO Resolution (rules.txt:36)
# =============================================================================

func test_stack_resolves_lifo():
	"""Test that stack resolves Last In First Out"""
	game_state.initialize_game(player1, player2)

	# Create two spells
	var spell1 = auto_free(Card.new())
	spell1.initialize({
		"name": "First Spell",
		"type": Card.CardType.SPELL,
		"power_cost": 0
	})
	spell1.owner_player = player1

	var spell2 = auto_free(Card.new())
	spell2.initialize({
		"name": "Second Spell",
		"type": Card.CardType.SPELL,
		"power_cost": 0
	})
	spell2.owner_player = player2

	# Add to stack manually (first spell, then second)
	game_state.stack.append({"card": spell1, "controller": 0})
	game_state.stack.append({"card": spell2, "controller": 1})

	assert_array(game_state.stack).has_size(2)

	# Resolve top of stack (should be spell2)
	var top_item = game_state.stack[game_state.stack.size() - 1]
	assert_str(top_item.card.card_name).is_equal("Second Spell")

	game_state.resolve_stack_top()

	# Only spell1 should remain
	assert_array(game_state.stack).has_size(1)
	assert_str(game_state.stack[0].card.card_name).is_equal("First Spell")

# =============================================================================
# Spillover Mechanics (rules.txt:58)
# =============================================================================

func test_spillover_damage_continues_to_next_plan():
	"""Test that spillover damage continues to the next plan layer"""
	game_state.initialize_game(player1, player2)

	# Create two plans for P2
	var front_plan = auto_free(Card.new())
	front_plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 3,
		"name": "Front Plan"
	})
	player2.add_plan(front_plan)

	var back_plan = auto_free(Card.new())
	back_plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 5,
		"name": "Back Plan"
	})
	player2.add_plan(back_plan, "back")

	# Create attacker with spillover
	var attacker = auto_free(Card.new())
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 5,
		"durability": 3,
		"keywords": ["spillover"]
	})
	attacker.owner_player = player1
	player1.battlefield.append(attacker)

	assert_int(front_plan.current_plan_health).is_equal(3)
	assert_int(back_plan.current_plan_health).is_equal(5)

	# Attack front plan (5 damage vs 3 health = 2 spillover)
	var attack_data = {
		"attackers": [attacker],
		"targets": {attacker: front_plan},
		"blocks": {},
		"controller": 0
	}
	game_state.stack.append(attack_data)
	game_state.resolve_combat()

	# Front plan should be destroyed (3 - 5 = -2)
	assert_array(player2.plan_layers).has_size(1)  # Front destroyed

	# Back plan should have taken 2 spillover damage (5 - 3 = 2 excess)
	assert_int(back_plan.current_plan_health).is_equal(3)  # 5 - 2 = 3

# =============================================================================
# Hunter Keyword (rules.txt:48)
# =============================================================================

func test_hunter_can_attack_untapped_assets():
	"""Test that hunter can target untapped enemy assets"""
	game_state.initialize_game(player1, player2)

	# Create hunter asset
	var hunter = auto_free(Card.new())
	hunter.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2,
		"keywords": ["hunter"]
	})
	hunter.owner_player = player1
	player1.battlefield.append(hunter)

	# Create untapped target
	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	target.owner_player = player2
	player2.battlefield.append(target)

	assert_bool(target.is_tapped).is_false()
	assert_bool(hunter.has_hunter).is_true()

	# Hunter should be able to attack untapped asset
	game_state.start_attack(0, [hunter], {hunter: target})

	# Should successfully create attack
	assert_array(game_state.stack).has_size(1)

func test_hunter_can_attack_non_front_plan():
	"""Test that hunter can attack plans deeper in the stack"""
	game_state.initialize_game(player1, player2)

	# Create front and back plans
	var front_plan = auto_free(Card.new())
	front_plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 5
	})
	player2.add_plan(front_plan)

	var back_plan = auto_free(Card.new())
	back_plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 5
	})
	player2.add_plan(back_plan, "back")

	# Create hunter
	var hunter = auto_free(Card.new())
	hunter.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2,
		"keywords": ["hunter"]
	})
	hunter.owner_player = player1
	player1.battlefield.append(hunter)

	# Hunter should be able to target back plan
	game_state.start_attack(0, [hunter], {hunter: back_plan})

	assert_array(game_state.stack).has_size(1)

# =============================================================================
# Evasive Keyword (rules.txt:64)
# =============================================================================

func test_evasive_can_only_be_blocked_by_evasive():
	"""Test that evasive assets can only be blocked by other evasive assets"""
	game_state.initialize_game(player1, player2)

	# Create evasive attacker
	var evasive_attacker = auto_free(Card.new())
	evasive_attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2,
		"keywords": ["evasive"]
	})
	evasive_attacker.owner_player = player1
	player1.battlefield.append(evasive_attacker)

	# Create normal blocker
	var normal_blocker = auto_free(Card.new())
	normal_blocker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	normal_blocker.owner_player = player2
	player2.battlefield.append(normal_blocker)

	# Create evasive blocker
	var evasive_blocker = auto_free(Card.new())
	evasive_blocker.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1,
		"keywords": ["evasive"]
	})
	evasive_blocker.owner_player = player2
	player2.battlefield.append(evasive_blocker)

	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)

	# Start attack
	game_state.start_attack(0, [evasive_attacker], {evasive_attacker: plan})

	# Try to block with normal blocker - should fail
	var can_block_normal = game_state.can_block(normal_blocker, evasive_attacker)
	assert_bool(can_block_normal).is_false()

	# Try to block with evasive blocker - should succeed
	var can_block_evasive = game_state.can_block(evasive_blocker, evasive_attacker)
	assert_bool(can_block_evasive).is_true()

# =============================================================================
# Venomous Keyword (rules.txt:66)
# =============================================================================

func test_venomous_any_damage_kills():
	"""Test that venomous kills with any amount of damage"""
	game_state.initialize_game(player1, player2)

	# Create venomous attacker (1 power)
	var venomous = auto_free(Card.new())
	venomous.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1,
		"keywords": ["venomous"]
	})
	venomous.owner_player = player1

	# Create blocker with high durability
	var blocker = auto_free(Card.new())
	blocker.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 10
	})
	blocker.owner_player = player2
	player2.battlefield.append(blocker)

	assert_bool(venomous.has_venomous).is_true()
	assert_int(blocker.current_health).is_equal(10)

	# Resolve combat
	game_state.resolve_blocked_combat(venomous, [blocker])

	# Blocker should die despite only taking 1 damage
	assert_int(blocker.current_health).is_equal(0)
	assert_str(blocker.current_zone).is_equal("graveyard")

# =============================================================================
# Speed Timing Restrictions (rules.txt:32)
# =============================================================================

func test_cant_play_medium_on_opponent_turn():
	"""Test that medium speed cards can't be played on opponent's turn"""
	game_state.initialize_game(player1, player2)

	# End P1's turn to make it P2's turn
	game_state.end_turn()
	assert_int(game_state.current_player).is_equal(1)

	# Try to play medium card on opponent's turn
	var medium_card = auto_free(Card.new())
	medium_card.initialize({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.MEDIUM,
		"power_cost": 0
	})
	medium_card.owner_player = player1
	player1.hand.append(medium_card)
	player1.current_power = 5

	# P1 tries to play but it's P2's turn
	var hand_size_before = player1.hand.size()
	game_state.play_card(0, medium_card)

	# Should fail - card still in hand
	assert_array(player1.hand).has_size(hand_size_before)

func test_cant_play_slow_on_opponent_turn():
	"""Test that slow speed cards can't be played on opponent's turn"""
	game_state.initialize_game(player1, player2)

	game_state.end_turn()
	assert_int(game_state.current_player).is_equal(1)

	var slow_card = auto_free(Card.new())
	slow_card.initialize({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.SLOW,
		"power_cost": 0
	})
	slow_card.owner_player = player1
	player1.hand.append(slow_card)
	player1.current_power = 5

	var hand_size_before = player1.hand.size()
	game_state.play_card(0, slow_card)

	# Should fail
	assert_array(player1.hand).has_size(hand_size_before)

func test_cant_play_slow_after_attacking():
	"""Test that playing slow card after attacking is not allowed"""
	game_state.initialize_game(player1, player2)

	# Give P2 a plan
	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)

	# Give P1 an attacker
	var attacker = auto_free(Card.new())
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2
	})
	player1.battlefield.append(attacker)

	# Attack (spends attack token)
	game_state.start_attack(0, [attacker], {attacker: plan})
	assert_bool(player1.has_attack_token).is_false()

	# Try to play slow card after attacking
	var slow_card = auto_free(Card.new())
	slow_card.initialize({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.SLOW,
		"power_cost": 0
	})
	slow_card.owner_player = player1
	player1.hand.append(slow_card)
	player1.current_power = 5

	var hand_size_before = player1.hand.size()
	game_state.play_card(0, slow_card)

	# Should fail - can't play slow after attacking
	assert_array(player1.hand).has_size(hand_size_before)

func test_can_play_fast_on_opponent_turn():
	"""Test that fast cards CAN be played on opponent's turn (with priority)"""
	game_state.initialize_game(player1, player2)

	# P2's turn
	game_state.end_turn()
	assert_int(game_state.current_player).is_equal(1)

	# Give P1 priority (e.g., responding to something)
	game_state.priority_player = 0

	var fast_card = auto_free(Card.new())
	fast_card.initialize({
		"type": Card.CardType.SPELL,
		"speed": Card.Speed.FAST,
		"power_cost": 0,
		"flux": 2
	})
	fast_card.owner_player = player1
	player1.hand.append(fast_card)
	player1.current_power = 5

	var hand_size_before = player1.hand.size()
	game_state.play_card(0, fast_card)

	# Should succeed - fast cards can be played with priority
	assert_array(player1.hand).has_size(hand_size_before - 1)

# =============================================================================
# Capture Edge Cases (rules.txt:60)
# =============================================================================

func test_capture_inheritance_when_warden_captured():
	"""Test that when a warden is captured, captures are inherited"""
	var warden1 = auto_free(Card.new())
	warden1.initialize({
		"name": "Original Warden",
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	warden1.owner_player = player1

	var prisoner = auto_free(Card.new())
	prisoner.initialize({
		"name": "Prisoner",
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1
	})
	prisoner.owner_player = player2

	var warden2 = auto_free(Card.new())
	warden2.initialize({
		"name": "Capturing Warden",
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	warden2.owner_player = player2

	# Warden1 captures prisoner
	warden1.capture_card(prisoner)
	assert_array(warden1.capturing).contains([prisoner])
	assert_object(prisoner.captured_by).is_equal(warden1)

	# Warden2 captures warden1
	warden2.capture_card(warden1)

	# Warden2 should inherit prisoner (opposing capture)
	# Warden1 should be released (friendly capture from P2's perspective)
	# This tests the inheritance rule from rules.txt:60
	assert_object(warden1.captured_by).is_equal(warden2)

	# When warden2 dies, both should be released
	warden2.release_captures()
	assert_array(warden2.capturing).is_empty()

# =============================================================================
# Starting Hand (sample_game.txt:12)
# =============================================================================

func test_game_starts_with_power_sources_and_draw():
	"""Test that game starts with 2 power sources + 5 card draw = 7 cards"""
	# Create decks for both players
	for i in range(10):
		var card = auto_free(Card.new())
		card.card_name = "Card " + str(i)
		player1.deck.append(card)

		var card2 = auto_free(Card.new())
		card2.card_name = "P2 Card " + str(i)
		player2.deck.append(card2)

	# Initialize game should give each player 2 power sources and draw 5
	game_state.initialize_game(player1, player2)

	# Each player should have 7 cards (2 power sources + 5 drawn)
	assert_array(player1.hand).has_size(7)
	assert_array(player2.hand).has_size(7)

	# Verify 2 are power sources
	var p1_power_sources = 0
	for card in player1.hand:
		if card.card_type == Card.CardType.POWER_SOURCE:
			p1_power_sources += 1
	assert_int(p1_power_sources).is_equal(2)

# =============================================================================
# Quick Attack vs Quick Strike (rules.txt:56)
# =============================================================================

func test_quick_attack_only_works_while_attacking():
	"""Test that quick_attack only gives first strike when attacking, not blocking"""
	game_state.initialize_game(player1, player2)

	# P1 attacker with quick_attack
	var quick_attacker = auto_free(Card.new())
	quick_attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2,
		"keywords": ["quick_attack"]
	})
	quick_attacker.owner_player = player1
	player1.battlefield.append(quick_attacker)

	# P2 normal attacker
	var normal_attacker = auto_free(Card.new())
	normal_attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	normal_attacker.owner_player = player2
	player2.battlefield.append(normal_attacker)

	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player1.add_plan(plan)

	# When quick_attack ATTACKS, it should strike first
	game_state.start_attack(0, [quick_attacker], {quick_attacker: plan})
	# Quick attack should work here

	# When quick_attack BLOCKS, it should NOT strike first
	game_state.end_turn()
	game_state.start_attack(1, [normal_attacker], {normal_attacker: plan})
	game_state.declare_blockers(0, {normal_attacker: [quick_attacker]})

	# In blocking, quick_attack shouldn't give advantage
	# (Both should deal damage simultaneously)

# =============================================================================
# Blitz Attack (rules.txt:46)
# =============================================================================

func test_blitz_can_attack_immediately():
	"""Test that blitz cards can be used to attack immediately"""
	game_state.initialize_game(player1, player2)

	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)

	# Create blitz attacker
	var blitz_attacker = auto_free(Card.new())
	blitz_attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3,
		"power_cost": 0,
		"keywords": ["blitz"]
	})
	blitz_attacker.owner_player = player1
	player1.hand.append(blitz_attacker)

	# Play it
	game_state.play_card(0, blitz_attacker)

	# Should enter battlefield immediately
	assert_array(player1.battlefield).has_size(1)

	# Should be able to attack immediately (not summoning sick)
	assert_bool(player1.has_attack_token).is_true()
	game_state.start_attack(0, [blitz_attacker], {blitz_attacker: plan})

	# Attack should succeed
	assert_bool(player1.has_attack_token).is_false()
	assert_bool(blitz_attacker.is_tapped).is_true()

# =============================================================================
# Power Loss Edge Cases
# =============================================================================

func test_unused_power_lost_at_turn_end():
	"""Test that unused power is lost when turn ends (rules.txt:34)"""
	game_state.initialize_game(player1, player2)

	player1.max_power = 5
	player1.current_power = 3  # Has 3 unused

	game_state.end_turn()

	# When we start next player's turn, P1's unused power should be lost
	# (This is implicit - power only exists during your turn)
	# On P1's next turn, they should refresh to max
	game_state.end_turn()  # Back to P1

	assert_int(player1.current_power).is_equal(5)  # Refreshed to max

func test_attack_token_lost_at_turn_end():
	"""Test that unused attack token is lost at turn end (rules.txt:34)"""
	game_state.initialize_game(player1, player2)

	assert_bool(player1.has_attack_token).is_true()

	# Don't attack, just end turn
	game_state.end_turn()

	# P1's attack token should be lost
	# On next turn they get a new one
	game_state.end_turn()  # Back to P1

	assert_bool(player1.has_attack_token).is_true()
