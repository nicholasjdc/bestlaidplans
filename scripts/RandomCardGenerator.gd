# RandomCardGenerator.gd - Generate random cards for playtesting
extends Node
class_name RandomCardGenerator

const Card = preload("res://scripts/Card.gd")
const Ability = preload("res://scripts/Ability.gd")
const CardDatabase = preload("res://scripts/CardDatabase.gd")
# Random card name components
var adjectives = ["Swift", "Dark", "Blazing", "Ancient", "Cunning", "Reckless",
				  "Silent", "Mighty", "Clever", "Wild", "Frozen", "Burning",
				  "Mystic", "Savage", "Noble", "Twisted", "Golden", "Shadow"]

var nouns = ["Dragon", "Scout", "Warrior", "Mage", "Assassin", "Guardian",
			 "Beast", "Spirit", "Knight", "Sage", "Thief", "Champion",
			 "Golem", "Phantom", "Ranger", "Berserker", "Oracle", "Demon"]

var spell_names = ["Bolt", "Strike", "Blast", "Wave", "Storm", "Rage",
				   "Fury", "Shield", "Ward", "Curse", "Blessing", "Vision",
				   "Flame", "Frost", "Thunder", "Quake", "Gale", "Torrent"]

var plan_names = ["Conquest", "Dominion", "Scheme", "Plot", "Gambit", "Strategy",
				  "Design", "Vision", "Ambition", "Empire", "Legacy", "Destiny"]

func generate_random_cards(card_db: CardDatabase, count: int = 50):
	"""Generate random cards and add to database"""
	print("Generating ", count, " random cards...")

	randomize()

	var cards_created = 0

	# Generate mix of card types
	var assets_count = int(count * 0.5)  # 50% assets
	var spells_count = int(count * 0.3)  # 30% spells
	var plans_count = count - assets_count - spells_count  # 20% plans

	# Generate Assets
	for i in range(assets_count):
		var card_data = generate_random_asset(i)
		card_db.add_custom_card(card_data)
		cards_created += 1

	# Generate Spells
	for i in range(spells_count):
		var card_data = generate_random_spell(i)
		card_db.add_custom_card(card_data)
		cards_created += 1

	# Generate Plans
	for i in range(plans_count):
		var card_data = generate_random_plan(i)
		card_db.add_custom_card(card_data)
		cards_created += 1

	print("Generated ", cards_created, " random cards!")
	return cards_created

func generate_random_asset(id: int) -> Dictionary:
	"""Generate a random asset card"""
	var name = adjectives[randi() % adjectives.size()] + " " + nouns[randi() % nouns.size()] + " #" + str(id)
	var faction = randi() % 5  # 5 factions
	var power = randi() % 5 + 1  # 1-5
	var durability = randi() % 6 + 1  # 1-6
	var cost = max(1, int((power + durability) / 2.5) + randi() % 2)  # Rough cost calculation
	var speed = [Card.Speed.FAST, Card.Speed.MEDIUM, Card.Speed.SLOW][randi() % 3]

	var card_data = {
		"name": name,
		"type": Card.CardType.ASSET,
		"faction": faction,
		"power": power,
		"durability": durability,
		"power_cost": cost,
		"speed": speed,
		"text": "A randomly generated creature for testing.",
		"keywords": []
	}

	# Add random keywords (30% chance each)
	if randf() < 0.3:
		card_data.keywords.append("Blitz")
	if randf() < 0.2:
		card_data.keywords.append("Quick Strike")
	if randf() < 0.15:
		card_data.keywords.append("Evasive")
	if randf() < 0.15:
		card_data.keywords.append("Warded")
	if randf() < 0.1:
		card_data.keywords.append("Hunter")

	# Add random ability (40% chance)
	if randf() < 0.4:
		card_data["ability_objects"] = [generate_random_asset_ability()]

	return card_data

func generate_random_spell(id: int) -> Dictionary:
	"""Generate a random spell card"""
	var name = adjectives[randi() % adjectives.size()] + " " + spell_names[randi() % spell_names.size()] + " #" + str(id)
	var faction = randi() % 5
	var cost = randi() % 4 + 1  # 1-4
	var speed = [Card.Speed.FAST, Card.Speed.MEDIUM][randi() % 2]  # Spells are usually Fast or Medium
	var flux = randi() % 3 + 1  # 1-3

	var card_data = {
		"name": name,
		"type": Card.CardType.SPELL,
		"faction": faction,
		"power_cost": cost,
		"speed": speed,
		"flux": flux,
		"text": "A randomly generated spell for testing.",
		"ability_objects": [generate_random_spell_ability()]
	}

	return card_data

func generate_random_plan(id: int) -> Dictionary:
	"""Generate a random plan card"""
	var name = adjectives[randi() % adjectives.size()] + " " + plan_names[randi() % plan_names.size()] + " #" + str(id)
	var faction = randi() % 5
	var cost = randi() % 3 + 2  # 2-4
	var durability = randi() % 8 + 8  # 8-15 (plans need to be durable)

	var card_data = {
		"name": name,
		"type": Card.CardType.PLAN,
		"faction": faction,
		"power_cost": cost,
		"plan_durability": durability,
		"speed": Card.Speed.MEDIUM,  # Plans are usually Medium
		"text": "A randomly generated plan for testing.",
		"obvious": randf() < 0.3  # 30% chance of being Obvious
	}

	# Maybe add an ability (30% chance)
	if randf() < 0.3:
		card_data["ability_objects"] = [generate_random_plan_ability()]

	return card_data

func generate_random_asset_ability() -> Ability:
	"""Generate a random ability for an asset"""
	var ability_type = randi() % 5
	var ability = Ability.new()

	match ability_type:
		0:  # Tap ability for power
			ability.ability_name = "Generate Power"
			ability.trigger_type = Ability.TriggerType.ACTIVATED
			ability.requires_tap = true
			ability.speed = Card.Speed.FAST
			ability.has_blitz = true
			ability.effect = func(ab):
				if ab.controller:
					ab.controller.channel_power(1)
		1:  # ON_PLAY draw/power
			ability.ability_name = "On Play Bonus"
			ability.trigger_type = Ability.TriggerType.ON_PLAY
			ability.has_blitz = true
			ability.effect = func(ab):
				if ab.controller:
					ab.controller.channel_power(1)
		2:  # ON_ATTACK power boost
			ability.ability_name = "Battle Rage"
			ability.trigger_type = Ability.TriggerType.ON_ATTACK
			ability.effect = func(ab):
				if ab.source_card:
					ab.source_card.temporary_power_boost += 1
		3:  # Activated damage ability
			ability.ability_name = "Shock"
			ability.trigger_type = Ability.TriggerType.ACTIVATED
			ability.power_cost = 1
			ability.speed = Card.Speed.FAST
			ability.target_type = Ability.TargetType.SINGLE_ASSET
			ability.effect = func(ab):
				if ab.targets and not ab.targets.is_empty():
					ab.targets[0].take_damage(1)
		_:  # ON_RESOLUTION buff
			ability.ability_name = "Spell Mastery"
			ability.trigger_type = Ability.TriggerType.ON_RESOLUTION
			ability.effect = func(ab):
				if ab.source_card:
					ab.source_card.temporary_power_boost += 1

	return ability

func generate_random_spell_ability() -> Ability:
	"""Generate a random ability for a spell"""
	var ability_type = randi() % 4
	var ability = Ability.new()

	match ability_type:
		0:  # Damage spell
			ability.ability_name = "Deal Damage"
			ability.trigger_type = Ability.TriggerType.ACTIVATED
			ability.target_type = Ability.TargetType.SINGLE_ASSET
			ability.effect = func(ab):
				var dmg = 2 + randi() % 3
				var amplify = ab.effect_params.get("amplify_bonus", 0)
				if ab.targets and not ab.targets.is_empty():
					ab.targets[0].take_damage(dmg + amplify)
		1:  # Buff spell
			ability.ability_name = "Enhance"
			ability.trigger_type = Ability.TriggerType.ACTIVATED
			ability.target_type = Ability.TargetType.SINGLE_ASSET
			ability.effect = func(ab):
				if ab.targets and not ab.targets.is_empty():
					ab.targets[0].temporary_power_boost += 2
					ab.targets[0].temporary_durability_boost += 2
		2:  # Draw/Ramp
			ability.ability_name = "Accelerate"
			ability.trigger_type = Ability.TriggerType.ACTIVATED
			ability.target_type = Ability.TargetType.NONE
			ability.effect = func(ab):
				if ab.controller:
					ab.controller.channel_power(2)
		_:  # Mass damage
			ability.ability_name = "Shockwave"
			ability.trigger_type = Ability.TriggerType.ACTIVATED
			ability.target_type = Ability.TargetType.ALL_ENEMY_ASSETS
			ability.effect = func(ab):
				var dmg = 1 + randi() % 2
				# Would need to get enemy assets here
				pass

	return ability

func generate_random_plan_ability() -> Ability:
	"""Generate a random ability for a plan"""
	var ability_type = randi() % 3
	var ability = Ability.new()

	match ability_type:
		0:  # Passive power generation
			ability.ability_name = "Power Generator"
			ability.trigger_type = Ability.TriggerType.ON_RESOLUTION
			ability.effect = func(ab):
				if ab.controller:
					ab.controller.channel_power(1)
		1:  # Buff your creatures
			ability.ability_name = "Inspiring Presence"
			ability.trigger_type = Ability.TriggerType.ON_RESOLUTION
			ability.effect = func(ab):
				if ab.controller:
					for card in ab.controller.battlefield:
						card.temporary_power_boost += 1
		_:  # Draw effect
			ability.ability_name = "Strategic Insight"
			ability.trigger_type = Ability.TriggerType.ON_PLAY
			ability.has_blitz = true
			ability.effect = func(ab):
				if ab.controller:
					ab.controller.draw_card()

	return ability
