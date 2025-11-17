# Ability.gd - Base class for card abilities
extends RefCounted
class_name Ability

enum TriggerType {
	ACTIVATED,      # Player manually activates
	ON_PLAY,        # When card enters battlefield
	ON_ATTACK,      # When card attacks
	ON_BLOCK,       # When card blocks
	ON_DAMAGE,      # When card deals/takes damage
	ON_DEATH,       # When card dies
	ON_TURN_START,  # Start of turn
	ON_TURN_END,    # End of turn
	STATIC,         # Continuous effect
	ON_SPELL_CAST,  # When a spell is cast
	ON_RESOLUTION,  # When spell resolves
}

enum TargetType {
	NONE,
	SINGLE_ASSET,
	SINGLE_PLAN,
	SINGLE_INSUBSTANTIA,
	SINGLE_PLAYER,
	MULTIPLE_ASSETS,
	SELF,
	ALL_ASSETS,
	ALL_ENEMY_ASSETS,
	ALL_FRIENDLY_ASSETS,
}

# Basic properties
var ability_name: String = ""
var ability_text: String = ""
var trigger_type: TriggerType = TriggerType.ACTIVATED
var speed: int = 0  # Card.Speed enum
var has_blitz: bool = false

# Costs
var power_cost: int = 0
var requires_tap: bool = false
var requires_sacrifice: bool = false
var sacrifice_count: int = 0
var sacrifice_type: String = ""  # "power", "asset", etc.
var additional_costs: Array = []

# Targeting
var target_type: TargetType = TargetType.NONE
var target_count: int = 1
var targets: Array = []
var target_filter: Callable  # Function to filter valid targets

# Effect
var effect: Callable  # Main effect function
var effect_params: Dictionary = {}

# Source card
var source_card: Card = null
var controller: Node = null  # Player who controls this ability

# State
var is_on_stack: bool = false
var can_be_countered: bool = true

signal ability_activated
signal ability_resolved
signal targets_selected(targets: Array)

func _init():
	pass

func can_activate() -> bool:
	"""Check if ability can be activated"""
	if not source_card or not controller:
		return false
	
	# Check if source is valid
	if requires_tap and source_card.is_tapped:
		return false
	
	# Check costs
	if power_cost > 0 and controller.current_power < power_cost:
		return false
	
	# Check if there are valid targets
	if target_type != TargetType.NONE:
		var valid_targets = get_valid_targets()
		if valid_targets.size() < target_count:
			return false
	
	return true

func activate(selected_targets: Array = []):
	"""Activate this ability"""
	if not can_activate():
		print("Cannot activate ability: ", ability_name)
		return false
	
	# Validate targets
	if target_type != TargetType.NONE:
		if selected_targets.size() < target_count:
			print("Not enough targets selected!")
			return false
		targets = selected_targets
	
	# Pay costs
	if not pay_costs():
		return false
	
	emit_signal("ability_activated")
	return true

func pay_costs() -> bool:
	"""Pay the costs for this ability"""
	# Power cost
	if power_cost > 0:
		if not controller.spend_power(power_cost):
			return false
	
	# Tap cost
	if requires_tap:
		source_card.tap()
	
	# Sacrifice costs
	if requires_sacrifice:
		if sacrifice_type == "self":
			source_card.die()
		elif sacrifice_type == "power":
			controller.sacrifice_power(sacrifice_count)
	
	return true

func resolve():
	"""Resolve the ability effect"""
	if effect and effect is Callable:
		var result = effect.call(self)
		emit_signal("ability_resolved")
		return result
	return null

func get_valid_targets() -> Array:
	"""Get all valid targets for this ability"""
	var valid = []
	var game_state = get_game_state()
	
	if not game_state:
		return valid
	
	match target_type:
		TargetType.NONE:
			return []
		TargetType.SELF:
			return [source_card]
		TargetType.SINGLE_ASSET:
			for player in game_state.players:
				for card in player.battlefield:
					if card.card_type == Card.CardType.ASSET:
						if not target_filter or target_filter.call(card):
							valid.append(card)
		TargetType.ALL_ASSETS:
			for player in game_state.players:
				for card in player.battlefield:
					if card.card_type == Card.CardType.ASSET:
						if not target_filter or target_filter.call(card):
							valid.append(card)
		TargetType.ALL_ENEMY_ASSETS:
			var opponent_idx = 1 - controller.player_id
			var opponent = game_state.players[opponent_idx]
			for card in opponent.battlefield:
				if card.card_type == Card.CardType.ASSET:
					if not target_filter or target_filter.call(card):
						valid.append(card)
		TargetType.ALL_FRIENDLY_ASSETS:
			for card in controller.battlefield:
				if card.card_type == Card.CardType.ASSET:
					if not target_filter or target_filter.call(card):
						valid.append(card)
		TargetType.SINGLE_PLAN:
			for player in game_state.players:
				for plan in player.plan_layers:
					if not target_filter or target_filter.call(plan):
						valid.append(plan)
		TargetType.SINGLE_INSUBSTANTIA:
			for item in game_state.stack:
				if "card" in item:
					var card = item.card
					if not target_filter or target_filter.call(card):
						valid.append(card)
	
	return valid

func get_game_state() -> Node:
	"""Get the game state node"""
	if controller:
		return controller.get_parent()  # Assuming GameState is parent
	return null

func create_copy() -> Ability:
	"""Create a copy of this ability"""
	var copy = Ability.new()
	copy.ability_name = ability_name
	copy.ability_text = ability_text
	copy.trigger_type = trigger_type
	copy.speed = speed
	copy.has_blitz = has_blitz
	copy.power_cost = power_cost
	copy.requires_tap = requires_tap
	copy.requires_sacrifice = requires_sacrifice
	copy.target_type = target_type
	copy.target_count = target_count
	copy.target_filter = target_filter
	copy.effect = effect
	copy.effect_params = effect_params.duplicate()
	return copy
