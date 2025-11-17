# PlayerTest.gd
extends GdUnitTestSuite

const Player = preload("res://scripts/Player.gd")
const Card = preload("res://scripts/Card.gd")

var player: Player

func before_test():
	player = auto_free(Player.new())
	player.initialize(0, "Test Player", [])

# Test player initialization
func test_player_initialization():
	assert_str(player.player_name).is_equal("Test Player")
	assert_int(player.player_id).is_equal(0)
	assert_int(player.max_power).is_equal(0)
	assert_int(player.current_power).is_equal(0)
	assert_array(player.hand).is_empty()
	assert_array(player.battlefield).is_empty()
	assert_array(player.graveyard).is_empty()
	assert_array(player.plan_layers).is_empty()

# Test drawing cards
func test_draw_card():
	var card1 = auto_free(Card.new())
	card1.card_name = "Card 1"
	var card2 = auto_free(Card.new())
	card2.card_name = "Card 2"
	
	player.deck = [card1, card2]
	
	assert_array(player.hand).is_empty()
	assert_array(player.deck).has_size(2)
	
	var drawn = player.draw_card()
	assert_object(drawn).is_equal(card1)
	assert_array(player.hand).has_size(1)
	assert_array(player.deck).has_size(1)
	assert_str(drawn.current_zone).is_equal("hand")

# Test playing card as power
func test_play_card_as_power():
	var card = auto_free(Card.new())
	card.initialize({
		"name": "Power Card",
		"faction": Card.Faction.LANTERN
	})
	player.hand.append(card)
	
	assert_int(player.max_power).is_equal(0)
	assert_bool(player.can_play_power_this_turn).is_true()
	
	player.play_card_as_power(card)
	
	assert_int(player.max_power).is_equal(1)
	assert_dict(player.current_influence).contains_key_value(Card.Faction.LANTERN, 1)
	assert_array(player.power_sources).has_size(1)
	assert_array(player.hand).is_empty()
	assert_bool(player.can_play_power_this_turn).is_false()

# Test refresh power
func test_refresh_power():
	player.max_power = 5
	player.current_power = 2
	player.can_play_power_this_turn = false
	
	player.refresh_power()
	
	assert_int(player.current_power).is_equal(5)
	assert_bool(player.can_play_power_this_turn).is_true()

# Test spend power
func test_spend_power():
	player.max_power = 5
	player.current_power = 5
	
	var success = player.spend_power(3)
	assert_bool(success).is_true()
	assert_int(player.current_power).is_equal(2)
	
	success = player.spend_power(3)
	assert_bool(success).is_false()
	assert_int(player.current_power).is_equal(2)

# Test channel power
func test_channel_power():
	player.max_power = 3
	player.current_power = 3
	
	player.channel_power(2)
	assert_int(player.current_power).is_equal(5)
	assert_int(player.max_power).is_equal(3)  # Max doesn't change

# Test sacrifice power
func test_sacrifice_power():
	var power1 = auto_free(Card.new())
	power1.faction = Card.Faction.LANTERN
	var power2 = auto_free(Card.new())
	power2.faction = Card.Faction.HEART
	
	player.power_sources = [power1, power2]
	player.max_power = 2
	player.current_power = 2
	player.current_influence = {
		Card.Faction.LANTERN: 1,
		Card.Faction.HEART: 1
	}
	
	var success = player.sacrifice_power(1)
	assert_bool(success).is_true()
	assert_int(player.max_power).is_equal(1)
	assert_int(player.current_power).is_equal(1)
	assert_array(player.power_sources).has_size(1)
	assert_array(player.graveyard).has_size(1)

# Test multiple influence of same faction
func test_multiple_influence():
	var card1 = auto_free(Card.new())
	card1.faction = Card.Faction.LANTERN
	var card2 = auto_free(Card.new())
	card2.faction = Card.Faction.LANTERN
	
	player.hand = [card1, card2]
	
	player.play_card_as_power(card1)
	assert_dict(player.current_influence).contains_key_value(Card.Faction.LANTERN, 1)
	
	player.can_play_power_this_turn = true  # Allow second power for test
	player.play_card_as_power(card2)
	assert_dict(player.current_influence).contains_key_value(Card.Faction.LANTERN, 2)

# Test plan layer management
func test_add_plan_front():
	var plan1 = auto_free(Card.new())
	plan1.initialize({
		"name": "Plan 1",
		"type": Card.CardType.PLAN,
		"plan_durability": 5
	})
	var plan2 = auto_free(Card.new())
	plan2.initialize({
		"name": "Plan 2",
		"type": Card.CardType.PLAN,
		"plan_durability": 3
	})
	
	player.add_plan(plan1, "front")
	assert_array(player.plan_layers).has_size(1)
	assert_bool(plan1.is_front_plan).is_true()
	
	player.add_plan(plan2, "front")
	assert_array(player.plan_layers).has_size(2)
	assert_bool(plan2.is_front_plan).is_true()
	assert_bool(plan1.is_front_plan).is_false()

# Test plan layer back
func test_add_plan_back():
	var plan1 = auto_free(Card.new())
	plan1.initialize({
		"name": "Plan 1",
		"type": Card.CardType.PLAN,
		"plan_durability": 5
	})
	var plan2 = auto_free(Card.new())
	plan2.initialize({
		"name": "Plan 2",
		"type": Card.CardType.PLAN,
		"plan_durability": 3
	})
	
	player.add_plan(plan1, "front")
	player.add_plan(plan2, "back")
	
	assert_array(player.plan_layers).has_size(2)
	assert_object(player.plan_layers[0]).is_equal(plan1)
	assert_object(player.plan_layers[1]).is_equal(plan2)
	assert_bool(plan1.is_front_plan).is_true()
	assert_bool(plan2.is_front_plan).is_false()

# Test obvious plans must be in front
func test_obvious_plan():
	var plan1 = auto_free(Card.new())
	plan1.initialize({
		"name": "Plan 1",
		"type": Card.CardType.PLAN,
		"plan_durability": 5
	})
	var obvious_plan = auto_free(Card.new())
	obvious_plan.initialize({
		"name": "Obvious Plan",
		"type": Card.CardType.PLAN,
		"plan_durability": 3,
		"obvious": true
	})
	
	player.add_plan(plan1, "front")
	player.add_plan(obvious_plan, "back")  # Try to add to back
	
	# Should be forced to front
	assert_object(player.plan_layers[0]).is_equal(obvious_plan)
	assert_bool(obvious_plan.is_front_plan).is_true()

# Test get front plan
func test_get_front_plan():
	assert_object(player.get_front_plan()).is_null()
	
	var plan = auto_free(Card.new())
	plan.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 5
	})
	
	player.add_plan(plan)
	assert_object(player.get_front_plan()).is_equal(plan)

# Test remove plan
func test_remove_plan():
	var plan1 = auto_free(Card.new())
	plan1.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 5
	})
	var plan2 = auto_free(Card.new())
	plan2.initialize({
		"type": Card.CardType.PLAN,
		"plan_durability": 3
	})
	
	player.add_plan(plan1)
	player.add_plan(plan2)
	
	assert_array(player.plan_layers).has_size(2)
	
	player.remove_plan(plan2)
	
	assert_array(player.plan_layers).has_size(1)
	assert_array(player.graveyard).has_size(1)
	assert_str(plan2.current_zone).is_equal("graveyard")

# Test get next plan (spillover)
func test_get_next_plan():
	var plan1 = auto_free(Card.new())
	plan1.card_name = "Plan 1"
	plan1.card_type = Card.CardType.PLAN
	var plan2 = auto_free(Card.new())
	plan2.card_name = "Plan 2"
	plan2.card_type = Card.CardType.PLAN
	var plan3 = auto_free(Card.new())
	plan3.card_name = "Plan 3"
	plan3.card_type = Card.CardType.PLAN
	
	player.plan_layers = [plan1, plan2, plan3]
	
	assert_object(player.get_next_plan_after(plan1)).is_equal(plan2)
	assert_object(player.get_next_plan_after(plan2)).is_equal(plan3)
	assert_object(player.get_next_plan_after(plan3)).is_null()

# Test get plan at depth (hunter)
func test_get_plan_at_depth():
	var plan1 = auto_free(Card.new())
	plan1.card_name = "Plan 1"
	var plan2 = auto_free(Card.new())
	plan2.card_name = "Plan 2"
	var plan3 = auto_free(Card.new())
	plan3.card_name = "Plan 3"
	
	player.plan_layers = [plan1, plan2, plan3]
	
	assert_object(player.get_plan_at_depth(0)).is_equal(plan1)
	assert_object(player.get_plan_at_depth(1)).is_equal(plan2)
	assert_object(player.get_plan_at_depth(2)).is_equal(plan3)
	assert_object(player.get_plan_at_depth(3)).is_null()

# Test has influence check
func test_has_influence():
	player.current_influence = {
		Card.Faction.LANTERN: 2,
		Card.Faction.HEART: 1
	}
	
	# Has exact
	var has = player.has_influence({Card.Faction.LANTERN: 2})
	assert_bool(has).is_true()
	
	# Has more than required
	has = player.has_influence({Card.Faction.LANTERN: 1})
	assert_bool(has).is_true()
	
	# Doesn't have enough
	has = player.has_influence({Card.Faction.LANTERN: 3})
	assert_bool(has).is_false()
	
	# Multiple factions
	has = player.has_influence({
		Card.Faction.LANTERN: 2,
		Card.Faction.HEART: 1
	})
	assert_bool(has).is_true()
	
	has = player.has_influence({
		Card.Faction.LANTERN: 2,
		Card.Faction.HEART: 2
	})
	assert_bool(has).is_false()

# Test discard card
func test_discard_card():
	var card = auto_free(Card.new())
	card.card_name = "Discard Me"
	player.hand = [card]
	
	player.discard_card(card)
	
	assert_array(player.hand).is_empty()
	assert_array(player.graveyard).has_size(1)
	assert_str(card.current_zone).is_equal("graveyard")

# Test get untapped assets
func test_get_untapped_assets():
	var asset1 = auto_free(Card.new())
	asset1.initialize({
		"type": Card.CardType.ASSET,
		"power": 2,
		"durability": 2
	})
	var asset2 = auto_free(Card.new())
	asset2.initialize({
		"type": Card.CardType.ASSET,
		"power": 3,
		"durability": 3
	})
	asset2.tap()
	var asset3 = auto_free(Card.new())
	asset3.initialize({
		"type": Card.CardType.ASSET,
		"power": 1,
		"durability": 1
	})
	
	player.battlefield = [asset1, asset2, asset3]
	
	var untapped = player.get_untapped_assets()
	assert_array(untapped).has_size(2)
	assert_array(untapped).contains([asset1, asset3])

# Test get assets with keyword
func test_get_assets_with_keyword():
	var hunter1 = auto_free(Card.new())
	hunter1.initialize({
		"type": Card.CardType.ASSET,
		"keywords": ["hunter"]
	})
	var hunter2 = auto_free(Card.new())
	hunter2.initialize({
		"type": Card.CardType.ASSET,
		"keywords": ["hunter", "warded"]
	})
	var normal = auto_free(Card.new())
	normal.initialize({
		"type": Card.CardType.ASSET
	})
	
	player.battlefield = [hunter1, normal, hunter2]
	
	var hunters = player.get_assets_with_keyword("hunter")
	assert_array(hunters).has_size(2)
	assert_array(hunters).contains([hunter1, hunter2])

# Test fetch power source
func test_fetch_power_source():
	assert_array(player.hand).is_empty()
	
	player.fetch_power_source(Card.Faction.LANTERN)
	
	assert_array(player.hand).has_size(1)
	assert_int(player.hand[0].faction).is_equal(Card.Faction.LANTERN)
	assert_int(player.hand[0].card_type).is_equal(Card.CardType.POWER_SOURCE)
	
	# Register the power source for auto_free
	auto_free(player.hand[0])

# Test pending amplify
func test_pending_amplify():
	assert_int(player.pending_amplify).is_equal(0)
	
	player.pending_amplify = 2
	assert_int(player.pending_amplify).is_equal(2)
	
	# Consume amplify
	player.pending_amplify = 0
	assert_int(player.pending_amplify).is_equal(0)
