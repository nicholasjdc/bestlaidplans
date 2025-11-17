# test_end_to_end.gd - Comprehensive end-to-end game test
extends GdUnitTestSuite

const GameState = preload("res://scripts/GameState.gd")
const Player = preload("res://scripts/Player.gd")
const Card = preload("res://scripts/Card.gd")
const CardDatabase = preload("res://scripts/CardDatabase.gd")
const Ability = preload("res://scripts/Ability.gd")

var game_state: GameState
var player1: Player
var player2: Player
var card_db: CardDatabase
var game_ended: bool = false
var winner: int = -1

func before_test():
	card_db = auto_free(CardDatabase.new())
	add_child(card_db)

	game_state = auto_free(GameState.new())
	player1 = auto_free(Player.new())
	player1.initialize(0, "Player 1", [])
	player2 = auto_free(Player.new())
	player2.initialize(1, "Player 2", [])

	add_child(game_state)
	add_child(player1)
	add_child(player2)

	# Connect to game_ended signal
	game_state.connect("game_ended", _on_game_ended)
	game_ended = false
	winner = -1

func _on_game_ended(winning_player: int):
	"""Track when game ends"""
	game_ended = true
	winner = winning_player
	print("[E2E TEST] Game ended! Winner: Player ", winning_player + 1)

# =============================================================================
# TEST 1: Full Game - Single Plan Destruction to Win
# =============================================================================
func test_full_game_single_plan():
	"""Play a complete game from start to finish with win condition"""
	print("\n=== TEST: Full Game Single Plan ===")

	# Setup: Give each player one plan
	var p1_plan = Card.new()
	p1_plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 5,
		"name": "P1 Master Plan"
	})
	p1_plan.owner_player = player1
	player1.add_plan(p1_plan)

	var p2_plan = Card.new()
	p2_plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 5,
		"name": "P2 Master Plan"
	})
	p2_plan.owner_player = player2
	player2.add_plan(p2_plan)

	# Initialize game
	game_state.initialize_game(player1, player2)

	# Verify setup
	assert_array(player1.plan_layers).has_size(1)
	assert_array(player2.plan_layers).has_size(1)
	assert_bool(game_ended).is_false()

	# Turn 1: P1 plays power
	var p1_power = Card.new()
	p1_power.faction = Card.Faction.LANTERN
	player1.hand.append(p1_power)
	player1.play_card_as_power(p1_power)
	assert_int(player1.max_power).is_equal(1)

	game_state.end_turn()

	# Turn 2: P2 plays power
	var p2_power = Card.new()
	p2_power.faction = Card.Faction.HEART
	player2.hand.append(p2_power)
	player2.play_card_as_power(p2_power)
	assert_int(player2.max_power).is_equal(1)

	game_state.end_turn()

	# Turn 3: P1 plays an attacker
	var attacker = Card.new()
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 2,
		"power_cost": 1,
		"speed": Card.Speed.MEDIUM
	})
	attacker.owner_player = player1
	attacker.has_blitz = true  # Give it Blitz so it resolves immediately
	player1.hand.append(attacker)
	player1.current_power = 1

	game_state.play_card(0, attacker)
	assert_array(player1.battlefield).has_size(1)

	game_state.end_turn()
	game_state.end_turn()

	# Turn 5: P1 attacks P2's plan
	player1.current_power = 2  # Refresh
	assert_bool(player1.has_attack_token).is_true()

	# Attack the plan with the attacker
	game_state.start_attack(0, [attacker], {attacker: p2_plan})

	# P2 doesn't block, just passes
	game_state.pass_priority(1)

	# Resolve combat
	game_state.resolve_combat()

	# Plan should have taken 3 damage (5 - 3 = 2 health remaining)
	assert_int(p2_plan.current_plan_health).is_equal(2)
	assert_bool(game_ended).is_false()  # Game not over yet

	game_state.end_turn()
	game_state.end_turn()

	# Turn 7: P1 attacks again to destroy the plan
	game_state.start_attack(0, [attacker], {attacker: p2_plan})
	game_state.pass_priority(1)
	game_state.resolve_combat()

	# Plan should be destroyed (2 - 3 = -1)
	assert_array(player2.plan_layers).has_size(0)
	assert_bool(player2.graveyard.has(p2_plan)).is_true()
	assert_str(p2_plan.current_zone).is_equal("graveyard")

	# Game should have ended with P1 winning
	assert_bool(game_ended).is_true()
	assert_int(winner).is_equal(0)  # Player 1 wins

	print("[E2E TEST] ✓ Full game completed successfully!")

# =============================================================================
# TEST 2: Asset Death and Graveyard
# =============================================================================
func test_asset_death_to_graveyard():
	"""Test that assets properly die and go to graveyard"""
	print("\n=== TEST: Asset Death to Graveyard ===")

	# Give players plans so game can continue
	var p1_plan = Card.new()
	p1_plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 10})
	p1_plan.owner_player = player1
	player1.add_plan(p1_plan)

	var p2_plan = Card.new()
	p2_plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 10})
	p2_plan.owner_player = player2
	player2.add_plan(p2_plan)

	game_state.initialize_game(player1, player2)

	# Create an asset for P2
	var creature = Card.new()
	creature.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	creature.owner_player = player2
	player2.battlefield.append(creature)
	creature.current_zone = "battlefield"

	# Verify setup
	assert_array(player2.battlefield).has_size(1)
	assert_array(player2.graveyard).has_size(0)

	# Deal lethal damage
	creature.take_damage(3)

	# Verify it died and went to graveyard
	assert_array(player2.battlefield).has_size(0)  # Removed from battlefield
	assert_array(player2.graveyard).has_size(1)    # Added to graveyard
	assert_bool(player2.graveyard.has(creature)).is_true()
	assert_str(creature.current_zone).is_equal("graveyard")

	print("[E2E TEST] ✓ Asset death handled correctly!")

# =============================================================================
# TEST 3: Multiple Turn Cycle with Resources
# =============================================================================
func test_multiple_turns_with_resources():
	"""Test multiple turns with power accumulation"""
	print("\n=== TEST: Multiple Turn Cycle ===")

	# Give players plans
	for player in [player1, player2]:
		var plan = Card.new()
		plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 20})
		plan.owner_player = player
		player.add_plan(plan)

	game_state.initialize_game(player1, player2)

	# Turn 1: P1 plays power
	var power1 = Card.new()
	power1.faction = Card.Faction.LANTERN
	player1.hand.append(power1)
	player1.play_card_as_power(power1)
	assert_int(player1.max_power).is_equal(1)
	assert_bool(player1.can_play_power_this_turn).is_false()

	game_state.end_turn()

	# Turn 2: P2 plays power
	var power2 = Card.new()
	power2.faction = Card.Faction.HEART
	player2.hand.append(power2)
	player2.play_card_as_power(power2)
	assert_int(player2.max_power).is_equal(1)

	game_state.end_turn()

	# Turn 3: P1 gets power refreshed and plays another
	assert_bool(player1.can_play_power_this_turn).is_true()  # Refreshed
	assert_int(player1.current_power).is_equal(1)  # Refreshed

	var power3 = Card.new()
	power3.faction = Card.Faction.CLOCK
	player1.hand.append(power3)
	player1.play_card_as_power(power3)

	assert_int(player1.max_power).is_equal(2)
	assert_int(player1.current_power).is_equal(2)  # Should have 2 available

	print("[E2E TEST] ✓ Multi-turn resource management working!")

# =============================================================================
# TEST 4: Combat with Blocking
# =============================================================================
func test_combat_with_blocking():
	"""Test combat with attacker and blocker"""
	print("\n=== TEST: Combat with Blocking ===")

	# Give players plans
	for player in [player1, player2]:
		var plan = Card.new()
		plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 20})
		plan.owner_player = player
		player.add_plan(plan)

	game_state.initialize_game(player1, player2)

	# Create attacker for P1
	var attacker = Card.new()
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	attacker.owner_player = player1
	player1.battlefield.append(attacker)

	# Create blocker for P2
	var blocker = Card.new()
	blocker.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 4
	})
	blocker.owner_player = player2
	player2.battlefield.append(blocker)

	# Start attack
	var target_plan = player2.plan_layers[0]
	game_state.start_attack(0, [attacker], {attacker: target_plan})

	# Declare blocker
	game_state.declare_blockers(1, {attacker: [blocker]})

	# Resolve combat
	game_state.resolve_combat()

	# Check results
	assert_int(attacker.current_health).is_equal(1)  # 3 - 2 = 1
	assert_int(blocker.current_health).is_equal(1)   # 4 - 3 = 1
	assert_int(target_plan.current_plan_health).is_equal(20)  # Blocked, no damage

	print("[E2E TEST] ✓ Combat with blocking working!")

# =============================================================================
# TEST 5: Spell Resolution with Amplify
# =============================================================================
func test_spell_with_amplify():
	"""Test spell casting with amplify mechanic"""
	print("\n=== TEST: Spell with Amplify ===")

	# Give players plans
	for player in [player1, player2]:
		var plan = Card.new()
		plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 20})
		plan.owner_player = player
		player.add_plan(plan)

	game_state.initialize_game(player1, player2)

	# Create a target
	var target = Card.new()
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 6
	})
	target.owner_player = player2
	player2.battlefield.append(target)

	# Set up amplify
	player1.pending_amplify = 2

	# Cast damage spell
	var damage_spell = card_db.create_card_instance("Glare")
	damage_spell.owner_player = player1
	damage_spell.abilities[0].targets = [target]

	game_state.resolve_spell(damage_spell)

	# Should deal 2 + 2 amplify = 4 damage
	assert_int(target.current_health).is_equal(2)  # 6 - 4 = 2
	assert_int(player1.pending_amplify).is_equal(0)  # Consumed

	print("[E2E TEST] ✓ Spell with amplify working!")

# =============================================================================
# TEST 6: ON_PLAY and ON_RESOLUTION Triggers
# =============================================================================
func test_triggered_abilities():
	"""Test ON_PLAY and ON_RESOLUTION ability triggers"""
	print("\n=== TEST: Triggered Abilities ===")

	# Give players plans
	for player in [player1, player2]:
		var plan = Card.new()
		plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 20})
		plan.owner_player = player
		player.add_plan(plan)

	game_state.initialize_game(player1, player2)

	# Create Vision Seeker (gets +2/+0 on resolution)
	var vision_seeker = card_db.create_card_instance("Vision Seeker")
	vision_seeker.owner_player = player1
	player1.battlefield.append(vision_seeker)

	assert_int(vision_seeker.get_total_power()).is_equal(0)

	# Resolve a spell to trigger ON_RESOLUTION
	var spell = Card.new()
	spell.initialize({"type": Card.CardType.SPELL})
	spell.owner_player = player1
	game_state.resolve_spell(spell)

	# Vision Seeker should have gained power
	assert_int(vision_seeker.get_total_power()).is_equal(2)

	print("[E2E TEST] ✓ Triggered abilities working!")

# =============================================================================
# TEST 7: Complete Game to Victory
# =============================================================================
func test_complete_game_to_victory():
	"""Play a complete game with multiple mechanics to victory"""
	print("\n=== TEST: Complete Game to Victory ===")

	# Setup: P1 has 2 plans, P2 has 1 plan
	var p1_plan1 = Card.new()
	p1_plan1.initialize({"type": Card.CardType.PLAN, "plan_durability": 10, "name": "P1 Plan 1"})
	p1_plan1.owner_player = player1
	player1.add_plan(p1_plan1)

	var p1_plan2 = Card.new()
	p1_plan2.initialize({"type": Card.CardType.PLAN, "plan_durability": 10, "name": "P1 Plan 2"})
	p1_plan2.owner_player = player1
	player1.add_plan(p1_plan2)

	var p2_plan = Card.new()
	p2_plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 6, "name": "P2 Plan"})
	p2_plan.owner_player = player2
	player2.add_plan(p2_plan)

	game_state.initialize_game(player1, player2)

	# Build up resources over several turns
	for turn in range(4):
		var current_player_obj = game_state.players[game_state.current_player]
		var power = Card.new()
		power.faction = Card.Faction.HEART
		current_player_obj.hand.append(power)
		current_player_obj.play_card_as_power(power)
		game_state.end_turn()

	# P1's turn: Play a strong attacker
	var attacker = Card.new()
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 4,
		"durability": 4,
		"power_cost": 2,
		"speed": Card.Speed.MEDIUM
	})
	attacker.owner_player = player1
	attacker.has_blitz = true  # Can attack immediately
	player1.hand.append(attacker)

	game_state.play_card(0, attacker)
	assert_array(player1.battlefield).has_size(1)

	# Attack P2's plan (6 health)
	game_state.start_attack(0, [attacker], {attacker: p2_plan})
	game_state.pass_priority(1)  # P2 doesn't block
	game_state.resolve_combat()

	# Plan takes 4 damage (6 - 4 = 2 left)
	assert_int(p2_plan.current_plan_health).is_equal(2)
	assert_bool(game_ended).is_false()

	game_state.end_turn()
	game_state.end_turn()

	# P1 attacks again to finish it
	game_state.start_attack(0, [attacker], {attacker: p2_plan})
	game_state.pass_priority(1)
	game_state.resolve_combat()

	# P2's last plan destroyed - P1 wins!
	assert_array(player2.plan_layers).has_size(0)
	assert_bool(game_ended).is_true()
	assert_int(winner).is_equal(0)

	print("[E2E TEST] ✓ Complete game to victory successful!")

# =============================================================================
# TEST 8: Plan Layers and Front Plan
# =============================================================================
func test_plan_layers():
	"""Test plan layering and front plan mechanics"""
	print("\n=== TEST: Plan Layers ===")

	game_state.initialize_game(player1, player2)

	# Add multiple plans to P2
	var front_plan = Card.new()
	front_plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 5, "name": "Front"})
	front_plan.owner_player = player2
	player2.add_plan(front_plan, "front")

	var back_plan = Card.new()
	back_plan.initialize({"type": Card.CardType.PLAN, "plan_durability": 5, "name": "Back"})
	back_plan.owner_player = player2
	player2.add_plan(back_plan, "back")

	# Verify front plan
	assert_object(player2.get_front_plan()).is_equal(front_plan)
	assert_bool(front_plan.is_front_plan).is_true()
	assert_bool(back_plan.is_front_plan).is_false()

	# Destroy front plan
	front_plan.destroy_plan()

	# Back plan should now be front
	assert_object(player2.get_front_plan()).is_equal(back_plan)
	assert_bool(back_plan.is_front_plan).is_true()
	assert_bool(player2.graveyard.has(front_plan)).is_true()

	print("[E2E TEST] ✓ Plan layers working correctly!")
