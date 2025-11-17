# GameStateTest.gd
extends GdUnitTestSuite
const GameState = preload("res://scripts/GameState.gd")
const Player = preload("res://scripts/Player.gd")
const Card = preload("res://scripts/Card.gd")
const Ability = preload("res://scripts/Ability.gd")
const AbilityLibrary = preload("res://scripts/AbilityLibrary.gd")

var test_cards: Array=[]
var game_state: GameState
var player1: Player
var player2: Player

func before_test():
	game_state = auto_free(GameState.new())
	player1 = auto_free(Player.new())
	player1.initialize(0, "Player 1", [])
	player2 = auto_free(Player.new())
	player2.initialize(1, "Player 2", [])
	
	# Add to scene tree so signals work
	add_child(game_state)
	add_child(player1)
	add_child(player2)
func create_test_card(data: Dictionary = {}) -> Card:
	"""Helper to create and track cards for cleanup"""
	var card = auto_free(Card.new())
	test_cards.append(card)
	if not data.is_empty():
		card.initialize(data)
	return card
# Test game initialization
func test_game_initialization():
	game_state.initialize_game(player1, player2)
	
	assert_array(game_state.players).has_size(2)
	assert_int(game_state.current_player).is_equal(0)
	assert_int(game_state.turn_number).is_equal(1)
	assert_bool(player1.has_attack_token).is_true()

# Test turn structure
func test_turn_changes():
	game_state.initialize_game(player1, player2)
	
	assert_int(game_state.current_player).is_equal(0)
	assert_int(game_state.turn_number).is_equal(1)
	
	game_state.end_turn()
	
	assert_int(game_state.current_player).is_equal(1)
	assert_int(game_state.turn_number).is_equal(2)

# Test priority passing
func test_priority_passing():
	game_state.initialize_game(player1, player2)
	
	assert_int(game_state.priority_player).is_equal(0)
	
	game_state.pass_priority(0)
	# When active player passes with empty stack, still their priority
	assert_int(game_state.priority_player).is_equal(0)

# Test playing a card as power
func test_play_card_as_power():
	game_state.initialize_game(player1, player2)
	
	var card = auto_free(Card.new())
	card.initialize({
		"faction": Card.Faction.LANTERN
	})
	player1.hand.append(card)
	
	player1.play_card_as_power(card)
	
	assert_int(player1.max_power).is_equal(1)
	assert_dict(player1.current_influence).contains_key_value(Card.Faction.LANTERN, 1)

# Test slow card removes attack token
func test_slow_card_removes_attack_token():
	game_state.initialize_game(player1, player2)
	
	var slow_card = create_test_card({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.SLOW,
		"power_cost": 0,
		"power": 2,
		"durability": 3
	})
	slow_card.owner_player = player1
	player1.hand.append(slow_card)
	
	assert_bool(player1.has_attack_token).is_true()
	
	game_state.play_card(0, slow_card)
	
	assert_bool(player1.has_attack_token).is_false()

# Test medium card doesn't remove attack token
func test_medium_card_keeps_attack_token():
	game_state.initialize_game(player1, player2)
	
	var medium_card = auto_free(Card.new())
	medium_card.initialize({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.MEDIUM,
		"power_cost": 0,
		"power": 2,
		"durability": 3
	})
	medium_card.owner_player = player1
	player1.hand.append(medium_card)
	
	assert_bool(player1.has_attack_token).is_true()
	
	game_state.play_card(0, medium_card)
	
	assert_bool(player1.has_attack_token).is_true()

# Test playing card with blitz
func test_play_card_with_blitz():
	game_state.initialize_game(player1, player2)
	
	var blitz_card = auto_free(Card.new())
	blitz_card.initialize({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.FAST,
		"power_cost": 0,
		"power": 1,
		"durability": 1,
		"keywords": ["blitz"]
	})
	blitz_card.owner_player = player1
	player1.hand.append(blitz_card)
	
	game_state.play_card(0, blitz_card)
	
	# Should go directly to battlefield, not stack
	assert_array(player1.battlefield).has_size(1)
	assert_array(game_state.stack).is_empty()

# Test playing card without blitz goes on stack
func test_play_card_goes_on_stack():
	game_state.initialize_game(player1, player2)

	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.MEDIUM,
		"power_cost": 0,
		"power": 2,
		"durability": 3
	})
	card.owner_player = player1
	player1.hand.append(card)
	
	game_state.play_card(0, card)
	
	assert_array(game_state.stack).has_size(1)
	assert_array(player1.battlefield).is_empty()

# Test stack resolution
func test_stack_resolution():
	game_state.initialize_game(player1, player2)
	
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"speed": Card.Speed.MEDIUM,
		"power_cost": 0,
		"power": 2,
		"durability": 3
	})
	card.owner_player = player1

	game_state.stack.append({
		"card": card,
		"controller": 0
	})
	
	game_state.resolve_stack_top()
	
	assert_array(game_state.stack).is_empty()
	assert_array(player1.battlefield).has_size(1)

# Test spell with amplify
func test_spell_with_amplify():
	game_state.initialize_game(player1, player2)
	
	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 10
	})
	player2.battlefield.append(target)

	var damage_spell = auto_free(Card.new())
	damage_spell.initialize({
		"type": Card.CardType.SPELL,
		"power_cost": 0
	})
	damage_spell.owner_player = player1
	var damage_ability = AbilityLibrary.create_damage_ability(2)
	damage_ability.targets = [target]
	damage_spell.add_ability(damage_ability)
	
	# Set amplify
	player1.pending_amplify = 3
	
	game_state.resolve_spell(damage_spell)
	
	# Should deal 2 + 3 = 5 damage
	assert_int(target.current_health).is_equal(5)
	assert_int(player1.pending_amplify).is_equal(0)

# Test ON_RESOLUTION triggers
func test_on_resolution_triggers():
	game_state.initialize_game(player1, player2)
	
	var vision_seeker = auto_free(Card.new())
	vision_seeker.initialize({
		"type": Card.CardType.ASSET,
		"power": 0,
		"durability": 4
	})
	var ability = AbilityLibrary.create_vision_seeker_ability()
	vision_seeker.add_ability(ability)
	player1.battlefield.append(vision_seeker)
	
	assert_int(vision_seeker.get_total_power()).is_equal(0)
	
	# Resolve something (trigger ON_RESOLUTION)
	game_state.trigger_on_resolution_abilities()
	
	assert_int(vision_seeker.get_total_power()).is_equal(2)

# Test attack declaration
func test_attack_declaration():
	game_state.initialize_game(player1, player2)
	
	var attacker = auto_free(Card.new())
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	player1.battlefield.append(attacker)

	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)
	
	assert_bool(player1.has_attack_token).is_true()
	assert_bool(attacker.is_tapped).is_false()
	
	game_state.start_attack(0, [attacker], {attacker: plan})
	
	assert_bool(player1.has_attack_token).is_false()
	assert_bool(attacker.is_tapped).is_true()
	assert_int(game_state.current_phase).is_equal(GameState.Phase.COMBAT)
	assert_array(game_state.stack).has_size(1)

# Test ON_ATTACK triggers
func test_on_attack_triggers():
	game_state.initialize_game(player1, player2)
	
	var growth_tender = auto_free(Card.new())
	growth_tender.initialize({
		"type": Card.CardType.ASSET,
		"power": 4,
		"durability": 4
	})
	var attack_ability = AbilityLibrary.create_growth_tender_attack_ability()
	growth_tender.add_ability(attack_ability)
	player1.battlefield.append(growth_tender)
	
	player1.max_power = 3
	player1.power_sources = [auto_free(Card.new()), auto_free(Card.new()), auto_free(Card.new())]

	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)
	
	game_state.start_attack(0, [growth_tender], {growth_tender: plan})
	
	# Should have sacrificed a power
	assert_int(player1.max_power).is_equal(2)
	assert_array(player1.power_sources).has_size(2)

# Test unblocked combat damage
func test_unblocked_combat_damage():
	game_state.initialize_game(player1, player2)
	
	var attacker = auto_free(Card.new())
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})

	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)
	
	var attack_data = {
		"attackers": [attacker],
		"targets": {attacker: plan},
		"blocks": {},
		"controller": 0
	}
	game_state.stack.append(attack_data)
	
	game_state.resolve_combat()
	
	assert_int(plan.current_plan_health).is_equal(7)

# Test blocked combat damage
func test_blocked_combat_damage():
	game_state.initialize_game(player1, player2)
	
	var attacker = auto_free(Card.new())
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 4
	})

	var blocker = auto_free(Card.new())
	blocker.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	
	var attack_data = {
		"attackers": [attacker],
		"targets": {},
		"blocks": {attacker: [blocker]},
		"controller": 0
	}
	game_state.stack.append(attack_data)
	
	game_state.resolve_combat()
	
	# Attacker takes 2 damage
	assert_int(attacker.current_health).is_equal(2)
	# Blocker takes 3 damage and dies
	assert_int(blocker.current_health).is_equal(0)

# Test quick strike damage timing
func test_quick_strike():
	game_state.initialize_game(player1, player2)

	var attacker = auto_free(Card.new())
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 1,
		"keywords": ["quick_strike"]
	})

	var blocker = auto_free(Card.new())
	blocker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})

	game_state.resolve_blocked_combat(attacker, [blocker])

	# Attacker (2 power, quick strike) deals first: blocker takes 2 damage (3-2 = 1)
	assert_int(blocker.current_health).is_equal(1)
	# Blocker (3 power) is still alive and deals back: attacker takes 3 damage (1-3 = -2)
	assert_int(attacker.current_health).is_equal(-2)

# Test activated ability
func test_activated_ability():
	game_state.initialize_game(player1, player2)
	
	var power_junkie = auto_free(Card.new())
	power_junkie.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1
	})
	var channel_ability = AbilityLibrary.create_channel_ability(1)
	channel_ability.trigger_type = Ability.TriggerType.ACTIVATED
	channel_ability.requires_tap = true
	channel_ability.has_blitz = true
	power_junkie.add_ability(channel_ability)
	player1.battlefield.append(power_junkie)
	
	player1.current_power = 0
	
	game_state.activate_ability(0, power_junkie, channel_ability)
	
	assert_int(player1.current_power).is_equal(1)
	assert_bool(power_junkie.is_tapped).is_true()

# Test can't play fast card without priority
func test_cant_play_without_priority():
	game_state.initialize_game(player1, player2)
	game_state.priority_player = 1

	var fast_card = auto_free(Card.new())
	fast_card.initialize({
		"type": Card.CardType.SPELL,
		"speed": Card.Speed.FAST,
		"power_cost": 0
	})
	fast_card.owner_player = player1
	player1.hand.append(fast_card)

	# Player 1 tries to play but doesn't have priority
	var hand_size_before = player1.hand.size()
	game_state.play_card(0, fast_card)

	# Should fail (card should still be in hand)
	assert_array(player1.hand).has_size(hand_size_before)

# Test power refresh on turn start
func test_power_refresh():
	game_state.initialize_game(player1, player2)
	
	player1.max_power = 5
	player1.current_power = 2
	
	game_state.start_turn()
	
	assert_int(player1.current_power).is_equal(5)

# Test decay application
func test_decay_on_turn_start():
	game_state.initialize_game(player1, player2)
	
	var creature = auto_free(Card.new())
	creature.initialize({
		"type": Card.CardType.ASSET,
		"power": 4,
		"durability": 4
	})
	creature.decay_amount = 1
	player1.battlefield.append(creature)
	
	game_state.start_turn()
	
	# Decay should have applied
	assert_int(creature.current_health).is_equal(3)

# Test regeneration on turn end
func test_regeneration_on_turn_end():
	game_state.initialize_game(player1, player2)
	
	var creature = auto_free(Card.new())
	creature.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 7
	})
	creature.regeneration_amount = 2
	creature.take_damage(4)
	player1.battlefield.append(creature)
	
	assert_int(creature.current_health).is_equal(3)
	
	game_state.end_turn()
	
	# Regeneration should have applied
	assert_int(creature.current_health).is_equal(5)

# Test temporary boosts reset on turn end
func test_temporary_boosts_reset():
	game_state.initialize_game(player1, player2)
	
	var creature = auto_free(Card.new())
	creature.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	creature.temporary_power_boost = 3
	creature.temporary_durability_boost = 1
	player1.battlefield.append(creature)
	
	assert_int(creature.get_total_power()).is_equal(5)
	
	game_state.end_turn()
	
	assert_int(creature.temporary_power_boost).is_equal(0)
	assert_int(creature.temporary_durability_boost).is_equal(0)
	assert_int(creature.get_total_power()).is_equal(2)
