# CardDatabase.gd - Contains all card definitions
extends Node

const Card = preload("res://scripts/Card.gd")
const Ability = preload("res://scripts/Ability.gd")
const AbilityLibrary = preload("res://scripts/AbilityLibrary.gd")

# Card data storage
var cards: Dictionary = {}

func _ready():
	initialize_cards()

func initialize_cards():
	"""Initialize all card data"""
	# LANTERN FACTION
	
	# Assets
	add_card({
		"name": "Shot Caller",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.LANTERN,
		"power_cost": 1,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.MEDIUM,
		"power": 1,
		"durability": 1,
		"keywords": ["blitz"],
		"text": "Tap Fast Blitz - Amplify next spell by 1",
		"ability_objects": [AbilityLibrary.create_shot_caller_ability()]
	})
	
	add_card({
		"name": "Vision Seeker",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.LANTERN,
		"power_cost": 3,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.SLOW,
		"power": 0,
		"durability": 4,
		"text": "Get +2/+0 when a spell or ability resolves",
		"ability_objects": [AbilityLibrary.create_vision_seeker_ability()]
	})
	
	add_card({
		"name": "Master Tactician",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.LANTERN,
		"power_cost": 6,
		"influence_cost": {Card.Faction.LANTERN: 2},
		"speed": Card.Speed.MEDIUM,
		"power": 3,
		"durability": 3,
		"keywords": ["warded", "quick_attack", "hunter"],
		"text": "Attack - Channel 3",
		"ability_objects": [AbilityLibrary.create_master_tactician_attack_ability()]
	})
	
	add_card({
		"name": "Bright Hound",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.LANTERN,
		"power_cost": 3,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.SLOW,
		"power": 3,
		"durability": 3,
		"keywords": [],
		"text": "Quick Attack. Can't Block. Amplify all your spells by one"
	})
	
	# Spells
	add_card({
		"name": "Glare",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.LANTERN,
		"power_cost": 2,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.FAST,
		"flux": 2,
		"text": "Deal 2 to target creature, insubstantia, or plan",
		"ability_objects": [AbilityLibrary.create_damage_ability(2, Ability.TargetType.SINGLE_ASSET)]
	})
	
	add_card({
		"name": "Amplify",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.LANTERN,
		"power_cost": 2,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.FAST,
		"flux": 2,
		"keywords": ["blitz"],
		"text": "Amplify your next spell by 2. Fetch",
		"ability_objects": [
			AbilityLibrary.create_amplify_ability(2),
			AbilityLibrary.create_fetch_ability(Card.Faction.LANTERN)
		]
	})
	
	add_card({
		"name": "Path of Battle",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.LANTERN,
		"power_cost": 2,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.FAST,
		"flux": 3,
		"keywords": ["blitz"],
		"text": "Target asset gets +3/+1 and spillover",
		"ability_objects": [
			AbilityLibrary.create_stat_boost_ability(3, 1, false),
			AbilityLibrary.create_keyword_grant_ability("spillover", Ability.TargetType.SINGLE_ASSET)
		]
	})
	
	# Plans
	add_card({
		"name": "Surger",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.LANTERN,
		"power_cost": 3,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 5,
		"text": "Amplify 1. If this plan's health exceeds 10 amplify 2"
	})
	
	add_card({
		"name": "Fire Trap",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.LANTERN,
		"power_cost": 2,
		"influence_cost": {Card.Faction.LANTERN: 1},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 4,
		"keywords": ["hidden"],
		"text": "Hidden (1L reveal). When this takes damage deal 2 damage to that creature and their plots"
	})
	
	# HEART FACTION
	
	# Assets
	add_card({
		"name": "Power Junkie",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.HEART,
		"power_cost": 1,
		"influence_cost": {Card.Faction.HEART: 1},
		"speed": Card.Speed.MEDIUM,
		"power": 1,
		"durability": 1,
		"keywords": ["blitz"],
		"text": "Tap Fast Blitz - Channel 1",
		"ability_objects": [AbilityLibrary.create_power_junkie_ability()]
	})
	
	add_card({
		"name": "Growth Tender",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.HEART,
		"power_cost": 3,
		"influence_cost": {Card.Faction.HEART: 2},
		"speed": Card.Speed.SLOW,
		"power": 4,
		"durability": 4,
		"keywords": ["blitz"],
		"text": "Tap Fast Blitz - Channel 1. When I attack sacrifice a power",
		"ability_objects": [
			AbilityLibrary.create_growth_tender_tap_ability(),
			AbilityLibrary.create_growth_tender_attack_ability()
		]
	})
	
	add_card({
		"name": "Insectile Ambusher",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.HEART,
		"power_cost": 3,
		"influence_cost": {Card.Faction.HEART: 1},
		"speed": Card.Speed.FAST,
		"power": 2,
		"durability": 4,
		"keywords": ["blitz"],
		"text": "Alternate cost: sacrifice a power and pay 0HHH"
	})
	
	# Spells
	add_card({
		"name": "Pit Fight",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.HEART,
		"power_cost": 2,
		"influence_cost": {Card.Faction.HEART: 1},
		"speed": Card.Speed.FAST,
		"flux": 5,
		"text": "Two Assets deal their power to each other",
		"ability_objects": [AbilityLibrary.create_fight_ability()]
	})
	
	add_card({
		"name": "Burst",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.HEART,
		"power_cost": 2,
		"influence_cost": {Card.Faction.HEART: 1},
		"speed": Card.Speed.FAST,
		"flux": 4,
		"keywords": ["blitz"],
		"text": "Target creature is 4/4 this turn. Fetch",
		"ability_objects": [
			AbilityLibrary.create_set_stats_ability(4, 4),
			AbilityLibrary.create_fetch_ability(Card.Faction.HEART)
		]
	})
	
	# Plans
	add_card({
		"name": "Lure",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.HEART,
		"power_cost": 2,
		"influence_cost": {Card.Faction.HEART: 2},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 1,
		"keywords": ["blitz", "obvious"],
		"text": "Opponent creatures must attack if untapped. Obvious unless you pay 2 more"
	})
	
	add_card({
		"name": "Conjoined Might",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.HEART,
		"power_cost": 3,
		"influence_cost": {Card.Faction.HEART: 2},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 3,
		"keywords": ["hidden"],
		"text": "Hidden (2HH reveal). Your assets get +1/+1"
	})
	
	# CLOCK FACTION
	
	# Assets
	add_card({
		"name": "Ratatoskr",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.CLOCK,
		"power_cost": 2,
		"influence_cost": {Card.Faction.CLOCK: 1},
		"speed": Card.Speed.MEDIUM,
		"power": 1,
		"durability": 1,
		"keywords": ["evasive"],
		"text": "If I damaged an opposing plan you may play a power from the top of your library"
	})
	
	add_card({
		"name": "Time Beast",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.CLOCK,
		"power_cost": 3,
		"influence_cost": {Card.Faction.CLOCK: 2},
		"speed": Card.Speed.SLOW,
		"power": 4,
		"durability": 4,
		"keywords": ["warded", "quick_strike"],
		"text": "Decay 1"
	})
	
	# Spells
	add_card({
		"name": "Crumble",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.CLOCK,
		"power_cost": 2,
		"influence_cost": {Card.Faction.CLOCK: 1},
		"speed": Card.Speed.SLOW,
		"flux": 1,
		"keywords": ["blitz"],
		"text": "Target Asset gets Decay 1. Fetch"
	})
	
	# Plans
	add_card({
		"name": "Body of Stone",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.CLOCK,
		"power_cost": 3,
		"influence_cost": {Card.Faction.CLOCK: 1},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 3,
		"keywords": ["hidden"],
		"text": "Hidden (2C reveal). Target Asset gets +3/+3. If I am obvious they don't untap"
	})
	
	add_card({
		"name": "Endless War",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.CLOCK,
		"power_cost": 3,
		"influence_cost": {Card.Faction.CLOCK: 2},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 3,
		"text": "Attacking does not cause you to lose the attack token"
	})
	
	# HAND FACTION
	
	# Assets
	add_card({
		"name": "Schemer",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.HAND,
		"power_cost": 1,
		"influence_cost": {Card.Faction.HAND: 1},
		"speed": Card.Speed.MEDIUM,
		"power": 1,
		"durability": 1,
		"keywords": ["blitz"],
		"text": "Fast Blitz tap - heal your front plan 1",
		"ability_objects": [AbilityLibrary.create_schemer_ability()]
	})
	
	add_card({
		"name": "Bounty Hunter",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.HAND,
		"power_cost": 3,
		"influence_cost": {Card.Faction.HAND: 1},
		"speed": Card.Speed.SLOW,
		"power": 2,
		"durability": 2,
		"keywords": ["hunter"],
		"text": "Get a free 'Bounty' card in your hand",
		"ability_objects": [AbilityLibrary.create_bounty_hunter_ability()]
	})
	
	add_card({
		"name": "Kidnapper",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.HAND,
		"power_cost": 3,
		"influence_cost": {Card.Faction.HAND: 2},
		"speed": Card.Speed.MEDIUM,
		"power": 1,
		"durability": 2,
		"keywords": ["quick_attack"],
		"text": "If I deal damage to an enemy I capture them"
	})
	
	# Spells
	add_card({
		"name": "Bounty",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.HAND,
		"power_cost": 1,
		"influence_cost": {Card.Faction.HAND: 1},
		"speed": Card.Speed.MEDIUM,
		"flux": 2,
		"text": "Target opponent chooses an asset. If it is killed or captured draw 2"
	})
	
	add_card({
		"name": "Spite",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.HAND,
		"power_cost": 4,
		"influence_cost": {Card.Faction.HAND: 1},
		"speed": Card.Speed.FAST,
		"flux": 4,
		"text": "Deal 8 Damage to the Creature with the most power"
	})
	
	# Plans
	add_card({
		"name": "Hubris",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.HAND,
		"power_cost": 2,
		"influence_cost": {Card.Faction.HAND: 1},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 3,
		"keywords": ["obvious"],
		"text": "Opposing assets must attack alone. Friendly assets get +1/+1 if they attack alone"
	})
	
	# SCALES FACTION
	
	# Assets
	add_card({
		"name": "Spirit of Tithes",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.SCALES,
		"power_cost": 2,
		"influence_cost": {Card.Faction.SCALES: 1},
		"speed": Card.Speed.SLOW,
		"power": 2,
		"durability": 1,
		"text": "Prevent all damage I take unless opponent pays 2"
	})
	
	add_card({
		"name": "Hit Man",
		"type": Card.CardType.ASSET,
		"faction": Card.Faction.SCALES,
		"power_cost": 3,
		"influence_cost": {Card.Faction.SCALES: 1},
		"speed": Card.Speed.MEDIUM,
		"power": 2,
		"durability": 2,
		"keywords": ["hidden", "venomous"],
		"text": "Hidden (2S reveal)"
	})
	
	# Spells
	add_card({
		"name": "Swap",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.SCALES,
		"power_cost": 2,
		"influence_cost": {Card.Faction.SCALES: 1},
		"speed": Card.Speed.FAST,
		"flux": 2,
		"keywords": ["blitz"],
		"text": "Swap two allied positions. Fetch"
	})
	
	add_card({
		"name": "Daze",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.SCALES,
		"power_cost": 1,
		"influence_cost": {Card.Faction.SCALES: 1},
		"speed": Card.Speed.FAST,
		"flux": 1,
		"text": "Tap target Asset and remove it from combat"
	})
	
	add_card({
		"name": "Negate",
		"type": Card.CardType.SPELL,
		"faction": Card.Faction.SCALES,
		"power_cost": 2,
		"influence_cost": {Card.Faction.SCALES: 1},
		"speed": Card.Speed.FAST,
		"flux": 0,
		"text": "Deal X to target insubstantia. X is your S influence"
	})
	
	# Plans
	add_card({
		"name": "Doppelgangers",
		"type": Card.CardType.PLAN,
		"faction": Card.Faction.SCALES,
		"power_cost": 5,
		"influence_cost": {Card.Faction.SCALES: 2},
		"speed": Card.Speed.MEDIUM,
		"plan_durability": 3,
		"text": "Summon 2 0/2 decoys with hunter. Put a temporary 'swap' into your hand now and every turn"
	})

func add_card(data: Dictionary):
	"""Add a card definition to the database"""
	var name = data.get("name", "")
	cards[name] = data

func get_card(name: String) -> Dictionary:
	"""Get card data by name"""
	return cards.get(name, {})

func create_card_instance(name: String) -> Card:
	"""Create a card instance from database"""
	var data = get_card(name)
	if data.is_empty():
		print("Card not found: ", name)
		return null
	
	var card = Card.new()
	card.initialize(data)
	return card

func get_all_card_names() -> Array:
	"""Get list of all card names"""
	return cards.keys()

func get_cards_by_faction(faction: int) -> Array:
	"""Get all cards of a specific faction"""
	var result = []
	for card_name in cards.keys():
		var data = cards[card_name]
		if data.get("faction") == faction:
			result.append(card_name)
	return result

func add_custom_card(data: Dictionary):
	"""Add a custom/generated card to database"""
	add_card(data)

func generate_random_cards(count: int = 50):
	"""Generate random cards for playtesting"""
	var generator = load("res://scripts/RandomCardGenerator.gd").new()
	generator.generate_random_cards(self, count)

func create_random_deck(size: int = 40) -> Array:
	"""Create a random deck for playtesting"""
	var deck = []
	var all_cards = cards.keys()

	if all_cards.is_empty():
		print("No cards in database!")
		return deck

	# Create random deck by picking random cards
	for i in range(size):
		var random_card_name = all_cards[randi() % all_cards.size()]
		var card = create_card_instance(random_card_name)
		if card:
			deck.append(card)

	return deck

func create_starter_deck(faction: int) -> Array:
	"""Create a basic starter deck for a faction"""
	var deck = []
	var faction_cards = get_cards_by_faction(faction)

	# Add some copies of each card
	for card_name in faction_cards:
		for i in range(2): # 2 copies of each
			var card = create_card_instance(card_name)
			if card:
				deck.append(card)
	
	return deck
