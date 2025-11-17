# CardTest.gd
extends GdUnitTestSuite

# Load the classes we need
const Card = preload("res://scripts/Card.gd")
const Ability = preload("res://scripts/Ability.gd")
const AbilityLibrary = preload("res://scripts/AbilityLibrary.gd")

# Test card initialization
func test_card_initialization():
	var card = auto_free(Card.new())
	var data = {
		"name": "Test Asset",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.LANTERN,
		"power_cost": 3,
		"influence_cost": {Card.Faction.LANTERN: 2},
		"speed": Card.Speed.MEDIUM,
		"power": 2,
		"durability": 3,
		"keywords": ["hunter", "warded"]
	}
	card.initialize(data)
	
	assert_str(card.card_name).is_equal("Test Asset")
	assert_int(card.card_type).is_equal(Card.CardType.ASSET)
	assert_int(card.faction).is_equal(Card.Faction.LANTERN)
	assert_int(card.power_cost).is_equal(3)
	assert_int(card.power).is_equal(2)
	assert_int(card.durability).is_equal(3)
	assert_int(card.current_health).is_equal(3)
	assert_bool(card.has_hunter).is_true()
	assert_bool(card.has_warded).is_true()

# Test damage handling
func test_card_takes_damage():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 5
	})
	
	assert_int(card.current_health).is_equal(5)
	
	card.take_damage(2)
	assert_int(card.current_health).is_equal(3)
	
	card.take_damage(3)
	assert_int(card.current_health).is_equal(0)

# Test warded blocks first damage
func test_warded_blocks_damage():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 5,
		"keywords": ["warded"]
	})
	
	assert_bool(card.has_warded).is_true()
	assert_int(card.current_health).is_equal(5)
	
	# First damage is blocked
	card.take_damage(3)
	assert_bool(card.has_warded).is_false()
	assert_int(card.current_health).is_equal(5)
	
	# Second damage goes through
	card.take_damage(2)
	assert_int(card.current_health).is_equal(3)

# Test healing
func test_card_healing():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 5
	})
	
	card.take_damage(3)
	assert_int(card.current_health).is_equal(2)
	
	card.heal(2)
	assert_int(card.current_health).is_equal(4)
	
	# Can't heal above max durability
	card.heal(5)
	assert_int(card.current_health).is_equal(5)

# Test tapping and untapping
func test_tap_untap():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	
	assert_bool(card.is_tapped).is_false()
	
	card.tap()
	assert_bool(card.is_tapped).is_true()
	
	card.untap()
	assert_bool(card.is_tapped).is_false()

# Test temporary stat boosts
func test_temporary_stat_boosts():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	
	assert_int(card.get_total_power()).is_equal(2)
	assert_int(card.get_total_durability()).is_equal(3)
	
	card.temporary_power_boost = 3
	card.temporary_durability_boost = 1
	
	assert_int(card.get_total_power()).is_equal(5)
	assert_int(card.get_total_durability()).is_equal(4)

# Test spell flux damage
func test_spell_flux_damage():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.SPELL,
		"flux": 5
	})
	
	assert_int(card.current_flux).is_equal(5)
	
	card.take_damage(2)
	assert_int(card.current_flux).is_equal(3)
	
	# Spell fizzles at 0
	card.take_damage(3)
	assert_int(card.current_flux).is_equal(0)

# Test plan durability
func test_plan_durability():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 6
	})
	
	assert_int(card.current_plan_health).is_equal(6)
	
	card.take_damage(3)
	assert_int(card.current_plan_health).is_equal(3)
	
	# Plans can heal above max (no limit)
	card.heal(10)
	assert_int(card.current_plan_health).is_equal(13)

# Test regeneration
func test_regeneration():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 7
	})
	
	card.regeneration_amount = 2
	card.take_damage(4)
	assert_int(card.current_health).is_equal(3)
	
	card.apply_regeneration()
	assert_int(card.current_health).is_equal(5)

# Test decay
func test_decay():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 4,
		"durability": 4
	})
	
	card.decay_amount = 1
	assert_int(card.current_health).is_equal(4)
	
	card.apply_decay()
	assert_int(card.current_health).is_equal(3)
	
	card.apply_decay()
	assert_int(card.current_health).is_equal(2)

# Test disguise/hidden
func test_hidden_card():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 5
	})
	
	card.disguise()
	
	assert_bool(card.is_hidden).is_true()
	assert_bool(card.is_revealed).is_false()
	assert_int(card.power).is_equal(2)
	assert_int(card.durability).is_equal(2)
	assert_int(card.current_health).is_equal(2)
	
	card.reveal()
	assert_bool(card.is_revealed).is_true()
	assert_bool(card.is_hidden).is_false()

# Test capture mechanics
func test_capture():
	var warden = auto_free(Card.new())
	warden.initialize({
		"name": "Warden",
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	
	var prisoner = auto_free(Card.new())
	prisoner.initialize({
		"name": "Prisoner",
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 2
	})
	
	warden.capture_card(prisoner)
	
	assert_array(warden.capturing).contains([prisoner])
	assert_object(prisoner.captured_by).is_equal(warden)
	
	# Release when warden dies
	warden.release_captures()
	assert_array(warden.capturing).is_empty()
	assert_object(prisoner.captured_by).is_null()

# Test keyword parsing
func test_keyword_parsing():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"keywords": ["blitz", "hunter", "spillover", "evasive", "venomous"]
	})
	
	assert_bool(card.has_blitz).is_true()
	assert_bool(card.has_hunter).is_true()
	assert_bool(card.has_spillover).is_true()
	assert_bool(card.has_evasive).is_true()
	assert_bool(card.has_venomous).is_true()

# Test ability addition
func test_adding_abilities():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1
	})
	
	var activated_ability = Ability.new()
	activated_ability.trigger_type = Ability.TriggerType.ACTIVATED
	activated_ability.ability_name = "Test Activated"
	
	var triggered_ability = Ability.new()
	triggered_ability.trigger_type = Ability.TriggerType.ON_PLAY
	triggered_ability.ability_name = "Test Triggered"
	
	card.add_ability(activated_ability)
	card.add_ability(triggered_ability)
	
	assert_array(card.abilities).has_size(2)
	assert_array(card.activated_abilities).has_size(1)
	assert_array(card.triggered_abilities).has_size(1)

# Test triggering abilities
func test_trigger_abilities():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1
	})
	
	var on_play_ability = Ability.new()
	on_play_ability.trigger_type = Ability.TriggerType.ON_PLAY
	on_play_ability.ability_name = "On Play Effect"
	
	var on_attack_ability = Ability.new()
	on_attack_ability.trigger_type = Ability.TriggerType.ON_ATTACK
	on_attack_ability.ability_name = "On Attack Effect"
	
	card.add_ability(on_play_ability)
	card.add_ability(on_attack_ability)
	
	# Trigger ON_PLAY abilities
	var triggered = card.trigger_abilities(Ability.TriggerType.ON_PLAY)
	assert_array(triggered).has_size(1)
	assert_str(triggered[0].ability_name).is_equal("On Play Effect")
	
	# Trigger ON_ATTACK abilities
	triggered = card.trigger_abilities(Ability.TriggerType.ON_ATTACK)
	assert_array(triggered).has_size(1)
	assert_str(triggered[0].ability_name).is_equal("On Attack Effect")

# Test can_be_played checks
func test_can_be_played():
	var card = auto_free(Card.new())
	card.initialize({
		"type": Card.CardType.ASSET,
		"power_cost": 3,
		"influence_cost": {Card.Faction.LANTERN: 2}
	})
	
	# Not enough resources
	var can_play = card.can_be_played(2, {Card.Faction.LANTERN: 1})
	assert_bool(can_play).is_false()
	
	# Enough power, not enough influence
	can_play = card.can_be_played(3, {Card.Faction.LANTERN: 1})
	assert_bool(can_play).is_false()
	
	# Enough influence, not enough power
	can_play = card.can_be_played(2, {Card.Faction.LANTERN: 2})
	assert_bool(can_play).is_false()
	
	# Enough of everything
	can_play = card.can_be_played(3, {Card.Faction.LANTERN: 2})
	assert_bool(can_play).is_true()
	
	# More than enough
	can_play = card.can_be_played(5, {Card.Faction.LANTERN: 3})
	assert_bool(can_play).is_true()
