# AbilityTest.gd
extends GdUnitTestSuite

const Ability = preload("res://scripts/Ability.gd")
const AbilityLibrary = preload("res://scripts/AbilityLibrary.gd")
const Card = preload("res://scripts/Card.gd")
const Player = preload("res://scripts/Player.gd")

var player: Player
var test_cards: Array=[]

func before_test():
	player = auto_free(Player.new())
	player.initialize(0, "Test Player", [])
	player.max_power = 10
	player.current_power = 10

# Test ability initialization
func test_ability_initialization():
	var ability = auto_free(Ability.new())
	ability.ability_name = "Test Ability"
	ability.trigger_type = Ability.TriggerType.ACTIVATED
	ability.speed = Card.Speed.FAST
	ability.power_cost = 2
	
	assert_str(ability.ability_name).is_equal("Test Ability")
	assert_int(ability.trigger_type).is_equal(Ability.TriggerType.ACTIVATED)
	assert_int(ability.speed).is_equal(Card.Speed.FAST)
	assert_int(ability.power_cost).is_equal(2)

# Test damage ability
func create_test_card(data: Dictionary = {}) -> Card:
	"""Helper to create and track cards for cleanup"""
	var card = auto_free(Card.new())
	test_cards.append(card)
	if not data.is_empty():
		card.initialize(data)
	return card

func test_damage_ability():
	var ability = AbilityLibrary.create_damage_ability(3)
	
	var target = create_test_card({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 5
	})
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	assert_int(target.current_health).is_equal(2)

# Test damage ability with amplify
func test_damage_ability_with_amplify():
	var ability = AbilityLibrary.create_damage_ability(2)
	ability.effect_params["amplify_bonus"] = 3

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 10
	})
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	# Should deal 2 + 3 = 5 damage
	assert_int(target.current_health).is_equal(5)

# Test channel ability
func test_channel_ability():
	var ability = AbilityLibrary.create_channel_ability(3)
	ability.controller = player
	
	player.current_power = 5
	ability.effect.call(ability)
	
	assert_int(player.current_power).is_equal(8)

# Test heal ability
func test_heal_ability():
	var ability = AbilityLibrary.create_heal_ability(3)

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 5
	})
	target.take_damage(4)
	
	assert_int(target.current_health).is_equal(1)
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	assert_int(target.current_health).is_equal(4)

# Test stat boost ability
func test_stat_boost_ability():
	var ability = AbilityLibrary.create_stat_boost_ability(2, 1, false)

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 4
	})
	
	assert_int(target.get_total_power()).is_equal(3)
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	assert_int(target.get_total_power()).is_equal(5)
	assert_int(target.get_total_durability()).is_equal(5)

# Test set stats ability (Burst)
func test_set_stats_ability():
	var ability = AbilityLibrary.create_set_stats_ability(4, 4)

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	# Should boost to make it 4/4
	assert_int(target.get_total_power()).is_equal(4)
	assert_int(target.get_total_durability()).is_equal(4)

# Test tap ability
func test_tap_ability():
	var ability = AbilityLibrary.create_tap_ability()

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	
	assert_bool(target.is_tapped).is_false()
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	assert_bool(target.is_tapped).is_true()

# Test fight ability
func test_fight_ability():
	var ability = AbilityLibrary.create_fight_ability()

	var creature1 = auto_free(Card.new())
	creature1.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 4
	})

	var creature2 = auto_free(Card.new())
	creature2.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 5
	})
	
	ability.targets = [creature1, creature2]
	ability.effect.call(ability)
	
	# Each deals damage to the other
	assert_int(creature1.current_health).is_equal(2)  # 4 - 2
	assert_int(creature2.current_health).is_equal(2)  # 5 - 3

# Test draw ability
func test_draw_ability():
	var ability = AbilityLibrary.create_draw_ability(2)
	ability.controller = player

	var card1 = auto_free(Card.new())
	var card2 = auto_free(Card.new())
	var card3 = auto_free(Card.new())
	player.deck = [card1, card2, card3]
	
	assert_array(player.hand).is_empty()
	
	ability.effect.call(ability)
	
	assert_array(player.hand).has_size(2)
	assert_array(player.deck).has_size(1)

# Test fetch ability
func test_fetch_ability():
	var ability = AbilityLibrary.create_fetch_ability(Card.Faction.LANTERN)
	ability.controller = player
	
	assert_array(player.hand).is_empty()
	
	ability.effect.call(ability)
	
	assert_array(player.hand).has_size(1)
	assert_int(player.hand[0].faction).is_equal(Card.Faction.LANTERN)

# Test keyword grant ability
func test_keyword_grant_ability():
	var ability = AbilityLibrary.create_keyword_grant_ability("spillover")

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	
	assert_bool(target.has_spillover).is_false()
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	assert_bool(target.has_spillover).is_true()
	assert_array(target.keywords).contains(["spillover"])

# Test create token ability
func test_create_token_ability():
	var ability = AbilityLibrary.create_create_token_ability(2, 2, 3)
	ability.controller = player
	
	assert_array(player.battlefield).is_empty()
	
	ability.effect.call(ability)
	
	assert_array(player.battlefield).has_size(3)
	assert_int(player.battlefield[0].power).is_equal(2)
	assert_int(player.battlefield[0].durability).is_equal(2)

# Test can_activate with power cost
func test_can_activate_power_cost():
	var source = auto_free(Card.new())
	source.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1
	})

	var ability = auto_free(Ability.new())
	ability.power_cost = 5
	ability.source_card = source
	ability.controller = player

	player.current_power = 4
	assert_bool(ability.can_activate()).is_false()

	player.current_power = 5
	assert_bool(ability.can_activate()).is_true()

# Test can_activate with tap requirement
func test_can_activate_tap_requirement():
	var source = auto_free(Card.new())
	source.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})

	var ability = auto_free(Ability.new())
	ability.requires_tap = true
	ability.source_card = source
	ability.controller = player
	
	assert_bool(ability.can_activate()).is_true()
	
	source.tap()
	assert_bool(ability.can_activate()).is_false()

# Test activate ability
func test_activate_ability():
	var source = auto_free(Card.new())
	source.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1
	})

	var ability = auto_free(Ability.new())
	ability.power_cost = 2
	ability.requires_tap = true
	ability.source_card = source
	ability.controller = player
	ability.target_type = Ability.TargetType.NONE
	
	player.current_power = 10
	
	var success = ability.activate()
	
	assert_bool(success).is_true()
	assert_int(player.current_power).is_equal(8)
	assert_bool(source.is_tapped).is_true()

# Test amplify ability
func test_amplify_ability():
	var ability = AbilityLibrary.create_amplify_ability(2)
	ability.controller = player
	
	player.pending_amplify = 0
	ability.effect.call(ability)
	
	assert_int(player.pending_amplify).is_equal(2)

# Test vision seeker ability (ON_RESOLUTION)
func test_vision_seeker_ability():
	var vision_seeker = auto_free(Card.new())
	vision_seeker.initialize({
		"type": Card.CardType.ASSET,
		"power": 0,
		"durability": 4
	})
	
	var ability = AbilityLibrary.create_vision_seeker_ability()
	ability.source_card = vision_seeker
	
	assert_int(vision_seeker.get_total_power()).is_equal(0)
	
	# Simulate resolution
	ability.effect.call(ability)
	assert_int(vision_seeker.get_total_power()).is_equal(2)
	
	# Another resolution
	ability.effect.call(ability)
	assert_int(vision_seeker.get_total_power()).is_equal(4)

# Test growth tender attack ability
func test_growth_tender_attack_ability():
	var ability = AbilityLibrary.create_growth_tender_attack_ability()
	ability.controller = player
	
	player.max_power = 5
	player.current_power = 5
	player.power_sources = [auto_free(Card.new()), auto_free(Card.new()), auto_free(Card.new())]
	
	ability.effect.call(ability)
	
	assert_int(player.max_power).is_equal(4)
	assert_array(player.power_sources).has_size(2)

# Test shot caller ability
func test_shot_caller_ability():
	var ability = AbilityLibrary.create_shot_caller_ability()
	ability.controller = player
	
	player.pending_amplify = 0
	ability.effect.call(ability)
	
	assert_int(player.pending_amplify).is_equal(1)

# Test ability with blitz
func test_ability_with_blitz():
	var ability = auto_free(Ability.new())
	ability.has_blitz = true
	ability.target_type = Ability.TargetType.NONE
	
	assert_bool(ability.has_blitz).is_true()

# Test ability copy
func test_ability_copy():
	var original = auto_free(Ability.new())
	original.ability_name = "Original"
	original.power_cost = 3
	original.target_type = Ability.TargetType.SINGLE_ASSET

	var copy = auto_free(original.create_copy())

	assert_str(copy.ability_name).is_equal("Original")
	assert_int(copy.power_cost).is_equal(3)
	assert_int(copy.target_type).is_equal(Ability.TargetType.SINGLE_ASSET)
	assert_object(copy).is_not_same(original)

# Test destroy ability
func test_destroy_ability():
	var ability = AbilityLibrary.create_destroy_ability()

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 5
	})
	
	target.current_zone = "battlefield"
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	assert_str(target.current_zone).is_equal("graveyard")

# Test untap ability
func test_untap_ability():
	var ability = AbilityLibrary.create_untap_ability()

	var target = auto_free(Card.new())
	target.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 3
	})
	target.tap()
	
	assert_bool(target.is_tapped).is_true()
	
	ability.targets = [target]
	ability.effect.call(ability)
	
	assert_bool(target.is_tapped).is_false()
