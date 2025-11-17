# IntegrationTest.gd - Testing actual game flow
extends GdUnitTestSuite

const GameState = preload("res://scripts/GameState.gd")
const Player = preload("res://scripts/Player.gd")
const Card = preload("res://scripts/Card.gd")
const CardDatabase = preload("res://scripts/CardDatabase.gd")
const Ability = preload("res://scripts/Ability.gd")
const AbilityLibrary = preload("res://scripts/AbilityLibrary.gd")

var game_state: GameState
var player1: Player
var player2: Player
var card_db: CardDatabase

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

# Test Turn 1 from sample game
func test_turn_1_play_power():
	game_state.initialize_game(player1, player2)

	# P1 plays D Power
	var d_power = auto_free(Card.new())
	d_power.initialize({
		"faction": Card.Faction.HAND
	})
	player1.hand.append(d_power)

	player1.play_card_as_power(d_power)

	assert_int(player1.max_power).is_equal(1)
	assert_int(player1.current_power).is_equal(1)
	assert_dict(player1.current_influence).contains_key_value(Card.Faction.HAND, 1)
	assert_bool(player1.can_play_power_this_turn).is_false()

# Test P2 plays Power Junkie
func test_turn_1_play_power_junkie():
	game_state.initialize_game(player1, player2)

	# Give P2 resources
	var h_power = Card.new()
	h_power.faction = Card.Faction.HEART
	player2.hand.append(h_power)  # Card must be in hand before playing as power
	player2.play_card_as_power(h_power)

	# Create Power Junkie with ability
	var power_junkie = card_db.create_card_instance("Power Junkie")
	power_junkie.owner_player = player2
	player2.hand.append(power_junkie)

	# End P1's turn to make it P2's turn (Medium cards require it to be your turn)
	game_state.end_turn()  # Now current_player = 1, priority_player = 1
	game_state.play_card(1, power_junkie)
	
	# Should enter battlefield (has Blitz)
	assert_array(player2.battlefield).has_size(1)
	assert_str(power_junkie.card_name).is_equal("Power Junkie")

# Test tapping Power Junkie for mana
func test_tap_power_junkie():
	game_state.initialize_game(player1, player2)
	
	var power_junkie = card_db.create_card_instance("Power Junkie")
	power_junkie.owner_player = player2
	player2.battlefield.append(power_junkie)
	
	player2.current_power = 0
	
	# Get the tap ability
	var tap_ability = power_junkie.activated_abilities[0]
	game_state.activate_ability(1, power_junkie, tap_ability)
	
	assert_int(player2.current_power).is_equal(1)
	assert_bool(power_junkie.is_tapped).is_true()

# Test Growth Tender loses attack token
func test_growth_tender_slow_card():
	game_state.initialize_game(player1, player2)

	var growth_tender = card_db.create_card_instance("Growth Tender")
	growth_tender.owner_player = player2

	# Give P2 enough resources
	player2.max_power = 5
	player2.current_power = 5
	player2.current_influence[Card.Faction.HEART] = 2
	player2.hand.append(growth_tender)

	# End P1's turn to make it P2's turn (Slow cards require it to be your turn)
	game_state.end_turn()  # Now current_player = 1, priority_player = 1

	assert_bool(player2.has_attack_token).is_true()

	game_state.play_card(1, growth_tender)
	
	# Slow card should remove attack token
	assert_bool(player2.has_attack_token).is_false()

# Test Glare spell with damage
func test_glare_spell():
	game_state.initialize_game(player1, player2)
	
	# Create target
	var target = Card.new()
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2
	})
	player2.battlefield.append(target)
	
	# Create Glare
	var glare = card_db.create_card_instance("Glare")
	glare.owner_player = player1
	glare.abilities[0].targets = [target]
	
	# Give P1 resources
	player1.max_power = 2
	player1.current_power = 2
	player1.current_influence[Card.Faction.LANTERN] = 1
	
	game_state.resolve_spell(glare)
	
	# Should deal 2 damage
	assert_int(target.current_health).is_equal(0)

# Test Amplify then Glare
func test_amplify_then_glare():
	game_state.initialize_game(player1, player2)
	
	# Create target
	var target = Card.new()
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 6
	})
	player2.battlefield.append(target)
	
	# Cast Amplify
	var amplify = card_db.create_card_instance("Amplify")
	amplify.owner_player = player1
	game_state.resolve_spell(amplify)
	
	assert_int(player1.pending_amplify).is_equal(2)
	
	# Cast Glare
	var glare = card_db.create_card_instance("Glare")
	glare.owner_player = player1
	glare.abilities[0].targets = [target]
	game_state.resolve_spell(glare)
	
	# Should deal 2 + 2 = 4 damage
	assert_int(target.current_health).is_equal(2)
	assert_int(player1.pending_amplify).is_equal(0)

# Test Vision Seeker ON_RESOLUTION trigger
func test_vision_seeker_resolution():
	game_state.initialize_game(player1, player2)
	
	var vision_seeker = card_db.create_card_instance("Vision Seeker")
	vision_seeker.owner_player = player1
	player1.battlefield.append(vision_seeker)
	
	assert_int(vision_seeker.get_total_power()).is_equal(0)
	
	# Resolve a spell
	var spell = Card.new()
	spell.initialize({
		"type": Card.CardType.SPELL
	})
	spell.owner_player = player1
	game_state.resolve_spell(spell)
	
	# Should trigger ON_RESOLUTION
	assert_int(vision_seeker.get_total_power()).is_equal(2)

# Test attack with Master Tactician
func test_master_tactician_attack():
	game_state.initialize_game(player1, player2)
	
	var tactician = card_db.create_card_instance("Master Tactician")
	tactician.owner_player = player1
	player1.battlefield.append(tactician)
	
	var plan = Card.new()
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)
	
	player1.current_power = 0
	
	game_state.start_attack(0, [tactician], {tactician: plan})
	
	# Should channel 3 from ON_ATTACK
	assert_int(player1.current_power).is_equal(3)

# Test Growth Tender attack sacrifice
func test_growth_tender_attack_sacrifice():
	game_state.initialize_game(player1, player2)
	
	var growth_tender = card_db.create_card_instance("Growth Tender")
	growth_tender.owner_player = player1
	player1.battlefield.append(growth_tender)
	
	# Give player power sources
	player1.max_power = 3
	player1.power_sources = [Card.new(), Card.new(), Card.new()]
	
	var plan = Card.new()
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)
	
	game_state.start_attack(0, [growth_tender], {growth_tender: plan})
	
	# Should sacrifice 1 power
	assert_int(player1.max_power).is_equal(2)
	assert_array(player1.power_sources).has_size(2)

# Test Burst spell setting stats
func test_burst_spell():
	game_state.initialize_game(player1, player2)
	
	var target = Card.new()
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	player1.battlefield.append(target)
	
	var burst = card_db.create_card_instance("Burst")
	burst.owner_player = player1
	burst.abilities[0].targets = [target]
	
	game_state.resolve_spell(burst)
	
	# Should become 4/4
	assert_int(target.get_total_power()).is_equal(4)
	assert_int(target.get_total_durability()).is_equal(4)

# Test Pit Fight
func test_pit_fight():
	game_state.initialize_game(player1, player2)
	
	var creature1 = Card.new()
	creature1.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 5
	})
	player1.battlefield.append(creature1)
	
	var creature2 = Card.new()
	creature2.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 4
	})
	player2.battlefield.append(creature2)
	
	var pit_fight = card_db.create_card_instance("Pit Fight")
	pit_fight.owner_player = player1
	pit_fight.abilities[0].targets = [creature1, creature2]
	
	game_state.resolve_spell(pit_fight)

	# Each deals damage to other
	assert_int(creature1.current_health).is_equal(3)  # 5 - 2 = 3
	assert_int(creature2.current_health).is_equal(1)  # 4 - 3 = 1

# Test multiple spells on Vision Seeker
func test_vision_seeker_multiple_resolutions():
	game_state.initialize_game(player1, player2)
	
	var vision_seeker = card_db.create_card_instance("Vision Seeker")
	vision_seeker.owner_player = player1
	player1.battlefield.append(vision_seeker)
	
	assert_int(vision_seeker.get_total_power()).is_equal(0)
	
	# Resolve 3 spells
	for i in range(3):
		var spell = Card.new()
		spell.initialize({"type": Card.CardType.SPELL})
		spell.owner_player = player1
		game_state.resolve_spell(spell)
	
	# Should be 0 + 2 + 2 + 2 = 6
	assert_int(vision_seeker.get_total_power()).is_equal(6)

# Test attack then respond with spell
func test_attack_stack_interaction():
	game_state.initialize_game(player1, player2)
	
	var attacker = Card.new()
	attacker.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	player1.battlefield.append(attacker)
	
	var plan = Card.new()
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 10
	})
	player2.add_plan(plan)
	
	# Attack
	game_state.start_attack(0, [attacker], {attacker: plan})
	
	# Attack should be on stack
	assert_array(game_state.stack).has_size(1)
	assert_int(game_state.current_phase).is_equal(GameState.Phase.COMBAT)

# Test plan taking damage
func test_plan_damage():
	game_state.initialize_game(player1, player2)
	
	var plan = Card.new()
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 12
	})
	player1.add_plan(plan)
	
	plan.take_damage(1)
	assert_int(plan.current_plan_health).is_equal(11)

# Test complete turn cycle
func test_complete_turn_cycle():
	game_state.initialize_game(player1, player2)
	
	var initial_turn = game_state.turn_number
	var initial_player = game_state.current_player
	
	# Both players pass
	game_state.pass_priority(0)
	
	# This should advance turn
	game_state.advance_phase()
	
	if game_state.current_phase == GameState.Phase.END:
		game_state.end_turn()
		
		assert_int(game_state.current_player).is_equal(1 - initial_player)
		assert_int(game_state.turn_number).is_equal(initial_turn + 1)

# Test resource management across turns
func test_resource_management():
	game_state.initialize_game(player1, player2)

	# P1 plays power
	var power = Card.new()
	power.faction = Card.Faction.LANTERN
	player1.hand.append(power)
	player1.play_card_as_power(power)

	assert_int(player1.max_power).is_equal(1)
	assert_int(player1.current_power).is_equal(1)

	# Spend it
	player1.spend_power(1)
	assert_int(player1.current_power).is_equal(0)

	# End P1's turn, then end P2's turn to get back to P1
	game_state.end_turn()  # Now P2's turn
	game_state.end_turn()  # Back to P1's turn

	# P1's power should refresh when their turn starts
	assert_int(player1.current_power).is_equal(1)

# Test Shot Caller ability
func test_shot_caller_amplify():
	game_state.initialize_game(player1, player2)
	
	var shot_caller = card_db.create_card_instance("Shot Caller")
	shot_caller.owner_player = player1
	player1.battlefield.append(shot_caller)
	
	player1.pending_amplify = 0
	
	var ability = shot_caller.activated_abilities[0]
	game_state.activate_ability(0, shot_caller, ability)
	
	assert_int(player1.pending_amplify).is_equal(1)

# Test card entering battlefield triggers ON_PLAY
func test_on_play_trigger():
	game_state.initialize_game(player1, player2)

	var card_with_on_play = Card.new()
	card_with_on_play.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2
	})
	card_with_on_play.owner_player = player1

	var on_play_ability = Ability.new()
	on_play_ability.trigger_type = Ability.TriggerType.ON_PLAY
	on_play_ability.has_blitz = true
	# Instead of using local variable, modify card's power as proof of trigger
	on_play_ability.effect = func(ab):
		if ab.source_card:
			ab.source_card.temporary_power_boost = 99  # Obvious marker
	card_with_on_play.add_ability(on_play_ability)

	game_state.resolve_card_immediately(card_with_on_play)

	# Check if the ability fired by checking the power boost
	assert_int(card_with_on_play.temporary_power_boost).is_equal(99)

# Test power source creation
func test_create_power_source():
	var power_source = player1.create_power_source(Card.Faction.HEART)
	
	assert_int(power_source.card_type).is_equal(Card.CardType.POWER_SOURCE)
	assert_int(power_source.faction).is_equal(Card.Faction.HEART)
	assert_str(power_source.card_name).is_equal("Power Source")
