# Player.gd - Represents a player in the game
extends Node
class_name Player

signal power_changed(current, max)
signal influence_changed(influence_dict)
signal card_drawn(card)
signal plan_destroyed(plan)

# Resources
var max_power: int = 0
var current_power: int = 0
var current_influence: Dictionary = {} # {Faction: count}
var power_sources: Array = [] # Cards used as power

# Zones
var deck: Array = []
var hand: Array = []
var battlefield: Array = []
var graveyard: Array = []
var plan_layers: Array = [] # Ordered from front to back

# Turn state
var has_attack_token: bool = false
var has_attacked_this_turn: bool = false
var can_play_power_this_turn: bool = true
var pending_amplify: int = 0  # For amplify abilities

# Player info
var player_name: String = ""
var player_id: int = 0

func _ready():
	pass

func initialize(id: int, name: String, deck_list: Array):
	"""Initialize player with deck"""
	player_id = id
	player_name = name
	deck = deck_list.duplicate()
	shuffle_deck()

func shuffle_deck():
	"""Shuffle the deck"""
	deck.shuffle()

func draw_starting_hand():
	"""Draw starting hand (5 cards + 2 power sources = 7 total, sample_game.txt:12)"""
	for i in range(5):
		draw_card()

func add_starting_power_sources():
	"""Add 2 starting power sources to hand"""
	for i in range(2):
		# Create a basic power source card
		var power_card = create_power_source(Card.Faction.NEUTRAL)
		hand.append(power_card)

func create_power_source(faction: int) -> Card:
	"""Create a power source card"""
	var card = Card.new()
	card.card_type = Card.CardType.POWER_SOURCE
	card.faction = faction
	card.card_name = "Power Source"
	card.owner_player = self
	return card

func draw_card() -> Card:
	"""Draw a card from deck"""
	if deck.is_empty():
		# Handle deck-out condition
		print("Deck is empty!")
		return null
	
	var card = deck.pop_front()
	hand.append(card)
	card.current_zone = "hand"
	emit_signal("card_drawn", card)
	return card

func play_card_as_power(card: Card):
	"""Play a card from hand as a power source"""
	if not can_play_power_this_turn:
		print("Already played power this turn!")
		return

	if not hand.has(card):
		print("Card not in hand!")
		return

	# Remove from hand
	hand.erase(card)

	# Add to power sources
	power_sources.append(card)
	card.current_zone = "power"

	# Increase max power and current power
	max_power += 1
	current_power += 1  # Power sources give power immediately (except Rainbow Source)

	# Add influence of this card's faction
	var faction = card.faction
	if faction in current_influence:
		current_influence[faction] += 1
	else:
		current_influence[faction] = 1
	
	can_play_power_this_turn = false
	
	emit_signal("power_changed", current_power, max_power)
	emit_signal("influence_changed", current_influence)

func refresh_power():
	"""Refresh power at start of turn"""
	current_power = max_power
	can_play_power_this_turn = true
	emit_signal("power_changed", current_power, max_power)

func spend_power(amount: int) -> bool:
	"""Spend power to play a card"""
	if current_power >= amount:
		current_power -= amount
		emit_signal("power_changed", current_power, max_power)
		return true
	return false

func channel_power(amount: int):
	"""Add temporary power (Channel mechanic)"""
	current_power += amount
	emit_signal("power_changed", current_power, max_power)

func sacrifice_power(amount: int) -> bool:
	"""Sacrifice permanent power"""
	if max_power >= amount:
		max_power -= amount
		current_power = min(current_power, max_power)
		
		# Remove power sources
		for i in range(amount):
			if not power_sources.is_empty():
				var source = power_sources.pop_back()
				graveyard.append(source)
		
		# Recalculate influence
		recalculate_influence()
		
		emit_signal("power_changed", current_power, max_power)
		return true
	return false

func recalculate_influence():
	"""Recalculate influence from power sources"""
	current_influence.clear()
	for source in power_sources:
		var faction = source.faction
		if faction in current_influence:
			current_influence[faction] += 1
		else:
			current_influence[faction] = 1
	
	emit_signal("influence_changed", current_influence)

func add_plan(plan: Card, position: String = "front"):
	"""Add a plan to plan layers"""
	plan.owner_player = self  # Set owner so destroy_plan() can remove it
	plan.current_zone = "plan_layer"

	if position == "front" or plan.is_obvious:
		plan_layers.push_front(plan)
		plan.is_front_plan = true
	else:
		plan_layers.push_back(plan)

	# Update front plan status
	update_front_plan()

func update_front_plan():
	"""Update which plan is in front"""
	for i in range(plan_layers.size()):
		plan_layers[i].is_front_plan = (i == 0)

func remove_plan(plan: Card):
	"""Remove a plan from layers"""
	plan_layers.erase(plan)
	graveyard.append(plan)
	plan.current_zone = "graveyard"
	update_front_plan()
	emit_signal("plan_destroyed", plan)

func get_front_plan() -> Card:
	"""Get the front plan (vulnerable to attacks)"""
	if not plan_layers.is_empty():
		return plan_layers[0]
	return null

func get_next_plan_after(plan: Card) -> Card:
	"""Get the next plan in layers after given plan (for spillover)"""
	var idx = plan_layers.find(plan)
	if idx >= 0 and idx < plan_layers.size() - 1:
		return plan_layers[idx + 1]
	return null

func get_plan_at_depth(depth: int) -> Card:
	"""Get plan at specific depth (for Hunter)"""
	if depth >= 0 and depth < plan_layers.size():
		return plan_layers[depth]
	return null

func has_influence(required: Dictionary) -> bool:
	"""Check if player has required influence"""
	for faction in required.keys():
		var need = required[faction]
		var have = current_influence.get(faction, 0)
		if have < need:
			return false
	return true

func discard_card(card: Card):
	"""Discard a card from hand"""
	if hand.has(card):
		hand.erase(card)
		graveyard.append(card)
		card.current_zone = "graveyard"

func get_assets_with_keyword(keyword: String) -> Array:
	"""Get all battlefield assets with a specific keyword"""
	var result = []
	for card in battlefield:
		if card.card_type == Card.CardType.ASSET and keyword in card.keywords:
			result.append(card)
	return result

func get_untapped_assets() -> Array:
	"""Get all untapped assets"""
	var result = []
	for card in battlefield:
		if card.card_type == Card.CardType.ASSET and not card.is_tapped:
			result.append(card)
	return result

func get_tapped_assets() -> Array:
	"""Get all tapped assets"""
	var result = []
	for card in battlefield:
		if card.card_type == Card.CardType.ASSET and card.is_tapped:
			result.append(card)
	return result

func reveal_hand(count: int) -> Array:
	"""Reveal X cards from hand (Reveal mechanic)"""
	var revealed = []
	var unrevealed = hand.duplicate()
	
	for i in range(min(count, unrevealed.size())):
		revealed.append(unrevealed[i])
	
	return revealed

func predict(count: int):
	"""Look at top X cards and reorder (Predict mechanic)"""
	var looked = []
	for i in range(min(count, deck.size())):
		looked.append(deck[i])
	
	return looked

func reorder_top_deck(cards: Array):
	"""Reorder cards on top of deck after Predict"""
	# Remove the cards from deck
	for card in cards:
		deck.erase(card)
	
	# Add them back in order
	for i in range(cards.size() - 1, -1, -1):
		deck.push_front(cards[i])

func fetch_power_source(faction: int):
	"""Add a power source of faction to hand (Fetch mechanic)"""
	var power_card = create_power_source(faction)
	hand.append(power_card)

func capture_card(card: Card, warden: Card):
	"""Capture a card with a warden"""
	if card.current_zone == "hand":
		hand.erase(card)
	elif card.current_zone == "battlefield":
		battlefield.erase(card)
	
	card.captured_by = warden
	warden.capturing.append(card)

func release_card(card: Card):
	"""Release a captured card"""
	if card.captured_by:
		card.captured_by.capturing.erase(card)
		card.captured_by = null
	
	# Return to appropriate zone based on card type
	match card.card_type:
		Card.CardType.ASSET:
			battlefield.append(card)
			card.current_zone = "battlefield"
		Card.CardType.SPELL:
			hand.append(card)
			card.current_zone = "hand"
		Card.CardType.POWER_SOURCE:
			power_sources.append(card)
			card.current_zone = "power"
