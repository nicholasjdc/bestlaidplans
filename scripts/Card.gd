# Card.gd - Base class for all cards
extends Node2D
class_name Card

# Enums for card properties
enum CardType { ASSET, SPELL, PLAN, POWER_SOURCE }
enum Speed { SLOW, MEDIUM, FAST }
enum Faction { LANTERN, CLOCK, HEART, HAND, SCALES, NEUTRAL }

# Base properties
var card_name: String = ""
var card_type: CardType
var speed: Speed
var faction: Faction
var power_cost: int = 0
var influence_cost: Dictionary = {} # {Faction: count}

# Asset-specific
var power: int = 0
var durability: int = 0
var current_health: int = 0
var is_tapped: bool = false

# Spell-specific
var flux: int = 0
var current_flux: int = 0

# Plan-specific
var plan_durability: int = 0
var current_plan_health: int = 0
var is_obvious: bool = false
var is_front_plan: bool = false

# Keywords
var keywords: Array = []
var has_blitz: bool = false
var has_hunter: bool = false
var has_warded: bool = false
var has_quick_strike: bool = false
var has_quick_attack: bool = false
var has_spillover: bool = false
var has_evasive: bool = false
var has_venomous: bool = false
var has_amplify: bool = false
var amplify_amount: int = 0

# Hidden/Disguise
var is_hidden: bool = false
var is_revealed: bool = false
var hidden_cost: int = 2
var reveal_cost: Dictionary = {}

# Status effects
var regeneration_amount: int = 0
var decay_amount: int = 0
var captured_by: Card = null
var capturing: Array = [] # Cards this card is capturing
var temporary_power_boost: int = 0
var temporary_durability_boost: int = 0

# References
var owner_player: Node = null
var current_zone: String = "deck" # deck, hand, battlefield, graveyard, stack, plan_layer

# Card text/abilities
var card_text: String = ""
var abilities: Array = []  # Array of Ability objects
var triggered_abilities: Array = []  # Abilities that trigger automatically
var activated_abilities: Array = []  # Abilities that can be manually activated
var static_abilities: Array = []  # Continuous effects

signal card_played
signal card_destroyed
signal card_tapped
signal card_untapped
signal damage_taken(amount)
signal health_changed(new_health)
signal ability_triggered(ability)

func _ready():
	if card_type == CardType.ASSET:
		current_health = durability
	elif card_type == CardType.PLAN:
		current_plan_health = plan_durability
	elif card_type == CardType.SPELL:
		current_flux = flux

func initialize(data: Dictionary):
	"""Initialize card from data dictionary"""
	card_name = data.get("name", "")
	card_type = data.get("type", CardType.ASSET)
	speed = data.get("speed", Speed.MEDIUM)
	faction = data.get("faction", Faction.NEUTRAL)
	power_cost = data.get("power_cost", 0)
	influence_cost = data.get("influence_cost", {})
	
	# Type-specific initialization
	match card_type:
		CardType.ASSET:
			power = data.get("power", 0)
			durability = data.get("durability", 0)
			current_health = durability
		CardType.SPELL:
			flux = data.get("flux", 0)
			current_flux = flux
		CardType.PLAN:
			plan_durability = data.get("plan_durability", 0)
			current_plan_health = plan_durability
			is_obvious = data.get("obvious", false)
	
	# Keywords
	parse_keywords(data.get("keywords", []))
	card_text = data.get("text", "")
	
	# Initialize abilities
	if data.has("ability_objects"):
		for ability_data in data.ability_objects:
			add_ability(ability_data)

func add_ability(ability: Ability):
	"""Add an ability to this card"""
	ability.source_card = self
	ability.controller = owner_player
	abilities.append(ability)
	
	# Categorize by trigger type
	match ability.trigger_type:
		Ability.TriggerType.ACTIVATED:
			activated_abilities.append(ability)
		Ability.TriggerType.STATIC:
			static_abilities.append(ability)
		_:
			triggered_abilities.append(ability)

func get_activated_abilities() -> Array:
	"""Get abilities that can be manually activated"""
	return activated_abilities.filter(func(ab): return ab.can_activate())

func trigger_abilities(trigger_type: int, context: Dictionary = {}):
	"""Trigger abilities that match the given type"""
	var triggered = []
	for ability in triggered_abilities:
		if ability.trigger_type == trigger_type:
			emit_signal("ability_triggered", ability)
			triggered.append(ability)
	return triggered  # Return all matching abilities

func parse_keywords(keyword_list: Array):
	"""Parse and set keyword abilities"""
	for keyword in keyword_list:
		keywords.append(keyword)
		match keyword.to_lower():
			"blitz":
				has_blitz = true
			"hunter":
				has_hunter = true
			"warded":
				has_warded = true
			"quick_strike", "quick strike":
				has_quick_strike = true
			"quick_attack", "quick attack":
				has_quick_attack = true
			"spillover":
				has_spillover = true
			"evasive":
				has_evasive = true
			"venomous":
				has_venomous = true
			"obvious":
				is_obvious = true

func can_be_played(player_power: int, player_influence: Dictionary) -> bool:
	"""Check if card can be played with current resources"""
	if player_power < power_cost:
		return false
	
	for faction_type in influence_cost.keys():
		var required = influence_cost[faction_type]
		var available = player_influence.get(faction_type, 0)
		if available < required:
			return false
	
	return true

func take_damage(amount: int, source = null):
	"""Apply damage to the card"""
	if has_warded and amount > 0:
		has_warded = false
		emit_signal("damage_taken", 0)
		return

	# Check for venomous (rules.txt:66)
	var is_venomous_damage = false
	if source and source is Card and source.has_venomous and amount > 0:
		is_venomous_damage = true

	match card_type:
		CardType.ASSET:
			if is_venomous_damage:
				# Venomous: any damage kills
				current_health = 0
			else:
				current_health -= amount
			emit_signal("health_changed", current_health)
			if current_health <= 0:
				die()
		CardType.SPELL:
			current_flux -= amount
			if current_flux <= 0:
				fizzle()
		CardType.PLAN:
			current_plan_health -= amount
			emit_signal("health_changed", current_plan_health)
			if current_plan_health <= 0:
				destroy_plan()

	emit_signal("damage_taken", amount)

func heal(amount: int):
	"""Heal the card"""
	if card_type == CardType.ASSET:
		current_health = min(current_health + amount, durability + temporary_durability_boost)
		emit_signal("health_changed", current_health)
	elif card_type == CardType.PLAN:
		# Plans have no healing limit
		current_plan_health += amount
		emit_signal("health_changed", current_plan_health)

func tap():
	"""Tap this card"""
	if not is_tapped and card_type == CardType.ASSET:
		is_tapped = true
		emit_signal("card_tapped")

func untap():
	"""Untap this card"""
	if is_tapped:
		is_tapped = false
		emit_signal("card_untapped")

func apply_regeneration():
	"""Apply regeneration at end of turn"""
	if regeneration_amount > 0:
		heal(regeneration_amount)

func apply_decay():
	"""Apply decay at start of turn"""
	if decay_amount > 0:
		var damage = decay_amount if decay_amount > 0 else current_health
		take_damage(damage)

func die():
	"""Handle card death"""
	if owner_player:
		# Remove from current zone
		if current_zone == "battlefield":
			owner_player.battlefield.erase(self)

		# Add to graveyard
		owner_player.graveyard.append(self)
		current_zone = "graveyard"
	else:
		# Fallback if no owner
		current_zone = "graveyard"

	emit_signal("card_destroyed")
	release_captures()

func fizzle():
	"""Handle spell fizzling"""
	if owner_player:
		# Spells on stack go to graveyard
		owner_player.graveyard.append(self)
		current_zone = "graveyard"
	else:
		# Fallback if no owner
		current_zone = "graveyard"

	emit_signal("card_destroyed")

func destroy_plan():
	"""Handle plan destruction"""
	if owner_player and owner_player.has_method("remove_plan"):
		# Let Player handle the zone change properly
		owner_player.remove_plan(self)
	else:
		# Fallback if no owner
		current_zone = "graveyard"
		emit_signal("card_destroyed")

	release_captures()

func capture_card(target: Card):
	"""Capture another card"""
	if target:
		capturing.append(target)
		target.captured_by = self

func release_captures():
	"""Release all captured cards when this card is removed"""
	for captured in capturing:
		if captured:
			captured.captured_by = null
			# Handle release protocol based on card type
	capturing.clear()

func get_total_power() -> int:
	"""Get current power including temporary boosts"""
	return power + temporary_power_boost

func get_total_durability() -> int:
	"""Get current durability including temporary boosts"""
	return durability + temporary_durability_boost

func disguise():
	"""Play card face-down/hidden"""
	is_hidden = true
	is_revealed = false
	# When hidden, becomes 2/2 for assets or 2 durability for plans
	if card_type == CardType.ASSET:
		power = 2
		durability = 2
		current_health = 2
	elif card_type == CardType.PLAN:
		plan_durability = 2
		current_plan_health = 2

func reveal():
	"""Reveal hidden card"""
	if is_hidden and not is_revealed:
		is_revealed = true
		is_hidden = false
		# Restore original stats
		if card_type == CardType.ASSET:
			current_health = durability
