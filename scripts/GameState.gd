# GameState.gd - Manages the overall game state
extends Node
class_name GameState

signal turn_changed(player)
signal phase_changed(phase)
signal priority_changed(player)
signal game_ended(winner)

enum Phase { START, MAIN, COMBAT, END }
enum Zone { DECK, HAND, BATTLEFIELD, GRAVEYARD, STACK, PLAN_LAYER }

var current_phase: Phase = Phase.START
var current_player: int = 0 # 0 or 1
var priority_player: int = 0
var turn_number: int = 0
var game_started: bool = false # Tracks if initial turn setup is complete

var players: Array = [] # Array of Player nodes
var stack: Array = [] # The stack for spells/abilities
var waiting_for_response: bool = false

func _ready():
	pass

func initialize_game(player1: Node, player2: Node):
	"""Initialize the game with two players"""
	players = [player1, player2]
	current_player = 0
	priority_player = 0
	turn_number = 1

	# Connect to plan destruction signals for win condition checking
	for player in players:
		if player.has_signal("plan_destroyed"):
			player.connect("plan_destroyed", _on_plan_destroyed)

	# Setup starting conditions
	for player in players:
		player.draw_starting_hand()
		player.add_starting_power_sources()

	start_turn()

func start_turn():
	"""Start a new turn"""
	var player = players[current_player]

	# Apply decay effects
	for card in player.battlefield:
		card.apply_decay()

	# Untap all cards
	for card in player.battlefield:
		card.untap()

	# Refresh power
	player.refresh_power()

	# Give attack token
	player.has_attack_token = true

	# Draw card (not on the very first turn, but all subsequent turns)
	if game_started:
		player.draw_card()

	game_started = true  # Mark that the initial turn setup is complete

	current_phase = Phase.MAIN
	emit_signal("turn_changed", current_player)
	emit_signal("phase_changed", current_phase)

	give_priority(current_player)

func give_priority(player_idx: int):
	"""Give priority to a player"""
	priority_player = player_idx
	emit_signal("priority_changed", player_idx)
	waiting_for_response = true

func player_takes_action(player_idx: int, action: Dictionary):
	"""Handle a player taking an action"""
	if priority_player != player_idx:
		print("Not this player's priority!")
		return
	
	var action_type = action.get("type", "")
	
	match action_type:
		"play_card":
			play_card(player_idx, action.get("card"))
		"attack":
			start_attack(player_idx, action.get("attackers"), action.get("targets"))
		"pass":
			pass_priority(player_idx)
		"activate_ability":
			activate_ability(player_idx, action.get("source"), action.get("ability"))

func activate_ability(player_idx: int, source: Card, ability: Ability):
	"""Handle activating a card ability"""
	var player = players[player_idx]

	# Set the ability's controller and source if not already set
	if not ability.controller:
		ability.controller = player
	if not ability.source_card:
		ability.source_card = source

	# Check timing
	if not can_play_card_now_with_speed(ability.speed):
		print("Cannot activate ability at this time!")
		return

	# Check and pay costs
	if ability.power_cost > 0:
		if not player.spend_power(ability.power_cost):
			print("Not enough power!")
			return

	if ability.requires_tap:
		if source.is_tapped:
			print("Source is already tapped!")
			return
		source.tap()

	if ability.requires_sacrifice:
		source.die()

	# Create ability on stack or resolve immediately
	var ability_data = {
		"type": "ability",
		"source": source,
		"ability": ability,
		"controller": player_idx,
		"targets": ability.targets
	}

	if ability.has_blitz:
		resolve_ability(ability_data)
	else:
		stack.append(ability_data)
		give_priority(1 - player_idx)

func resolve_ability(ability_data: Dictionary):
	"""Resolve an activated ability"""
	var ability = ability_data.ability

	# Execute the effect using the Ability's resolve method
	if ability is Ability:
		ability.resolve()
	else:
		# Fallback for Dictionary-based abilities (legacy support)
		var effect = ability.get("effect")
		if effect and effect is Callable:
			effect.call()

	print("Ability resolved: ", ability.ability_name if ability is Ability else ability.get("name", "Unknown"))

func trigger_on_resolution_abilities():
	"""Trigger ON_RESOLUTION abilities on all battlefield cards"""
	for player in players:
		for card in player.battlefield:
			if card.card_type == Card.CardType.ASSET:
				var resolution_abilities = card.trigger_abilities(10)  # ON_RESOLUTION = 10
				for ability in resolution_abilities:
					# These should resolve immediately
					if ability.effect and ability.effect is Callable:
						ability.effect.call(ability)

func can_play_card_now_with_speed(speed: int) -> bool:
	"""Check if a card/ability can be played based on speed"""
	match speed:
		Card.Speed.FAST:
			return true # Can play anytime with priority
		Card.Speed.MEDIUM:
			return priority_player == current_player
		Card.Speed.SLOW:
			return (priority_player == current_player and 
					current_phase != Phase.COMBAT and
					not players[current_player].has_attacked_this_turn)
	return false

func play_card(player_idx: int, card: Card):
	"""Handle playing a card"""
	var player = players[player_idx]

	# Check if player has priority
	if player_idx != priority_player:
		print("Player does not have priority!")
		return

	# Check if card can be played based on speed
	if not can_play_card_now(card):
		print("Cannot play card at this speed!")
		return

	# Check resources
	if not card.can_be_played(player.current_power, player.current_influence):
		print("Not enough resources!")
		return
	
	# Spend resources
	player.spend_power(card.power_cost)
	
	# Playing a Slow card causes loss of attack token
	if card.speed == Card.Speed.SLOW:
		player.has_attack_token = false
	
	# Move card from hand
	player.hand.erase(card)
	
	# Handle based on card type and speed
	if card.has_blitz:
		resolve_card_immediately(card)
	else:
		# Add to stack
		stack.append({
			"card": card,
			"controller": player_idx,
			"targets": []
		})
		card.current_zone = "stack"
		
		# Give opponent priority to respond
		give_priority(1 - player_idx)

func can_play_card_now(card: Card) -> bool:
	"""Check if a card can be played based on speed and phase"""
	match card.speed:
		Card.Speed.FAST:
			return true # Can play anytime with priority
		Card.Speed.MEDIUM:
			return priority_player == current_player
		Card.Speed.SLOW:
			return (priority_player == current_player and 
					current_phase != Phase.COMBAT and
					not players[current_player].has_attacked_this_turn)
	return false

func resolve_card_immediately(card: Card):
	"""Resolve a card with Blitz immediately"""
	match card.card_type:
		Card.CardType.ASSET:
			var player = players[card.owner_player.player_id]
			player.battlefield.append(card)
			card.current_zone = "battlefield"
			# Trigger ON_PLAY abilities (only triggered abilities, not activated)
			var on_play_abilities = card.trigger_abilities(Ability.TriggerType.ON_PLAY)
			for ability in on_play_abilities:
				if ability.has_blitz:
					resolve_ability({"ability": ability, "source": card, "controller": player.player_id})
				else:
					# Add to stack
					stack.append({"type": "ability", "ability": ability, "source": card, "controller": player.player_id})
		Card.CardType.SPELL:
			resolve_spell(card)
		Card.CardType.PLAN:
			var player = players[card.owner_player.player_id]
			player.add_plan(card)

func pass_priority(player_idx: int):
	"""Player passes priority"""
	if stack.is_empty():
		# Both players passed with empty stack
		if priority_player != current_player:
			# Non-active player passed, give back to active player
			give_priority(current_player)
		else:
			# Active player passed, move to next phase or end turn
			advance_phase()
	else:
		# Give priority to other player
		var other_player = 1 - player_idx
		give_priority(other_player)
		
		# If both players pass with stack, resolve top of stack
		if not waiting_for_response:
			resolve_stack_top()

func resolve_stack_top():
	"""Resolve the top item on the stack"""
	if stack.is_empty():
		return
	
	var stack_item = stack.pop_back()
	
	# Check if it's an ability or a card
	if stack_item.has("type") and stack_item.type == "ability":
		resolve_ability(stack_item)
	else:
		var card = stack_item.card
		
		match card.card_type:
			Card.CardType.SPELL:
				resolve_spell(card)
			Card.CardType.ASSET:
				var player = players[stack_item.controller]
				player.battlefield.append(card)
				card.current_zone = "battlefield"
				# Trigger ON_PLAY abilities (only triggered, not activated)
				var on_play_abilities = card.trigger_abilities(Ability.TriggerType.ON_PLAY)
				for ability in on_play_abilities:
					if ability.has_blitz:
						resolve_ability({"ability": ability, "source": card, "controller": player.player_id})
					else:
						stack.append({"type": "ability", "ability": ability, "source": card, "controller": player.player_id})
			Card.CardType.PLAN:
				var player = players[stack_item.controller]
				player.add_plan(card)
	
	# Check for ON_RESOLUTION triggers on all battlefield cards
	trigger_on_resolution_abilities()
	
	# After resolution, give priority again
	if not stack.is_empty():
		give_priority(current_player)
	else:
		waiting_for_response = false

func resolve_spell(spell: Card):
	"""Resolve a spell's effect"""
	var player = players[spell.owner_player.player_id]

	# Apply amplification before resolving
	var amplify_bonus = 0
	if player.pending_amplify > 0:
		amplify_bonus = player.pending_amplify
		player.pending_amplify = 0  # Consume amplify
		print("Amplifying spell by ", amplify_bonus)

	# Execute spell abilities with amplification
	for ability in spell.abilities:
		# Ensure controller is set
		if not ability.controller:
			ability.controller = player

		# Store amplify bonus in effect_params
		ability.effect_params["amplify_bonus"] = amplify_bonus
		if ability.effect and ability.effect is Callable:
			ability.effect.call(ability)

	# After resolving, spell goes to graveyard
	spell.current_zone = "graveyard"
	player.graveyard.append(spell)

	# Trigger ON_RESOLUTION abilities on all battlefield assets
	trigger_on_resolution_abilities()

func start_attack(player_idx: int, attackers: Array, targets: Dictionary):
	"""Start an attack with given attackers"""
	var player = players[player_idx]
	
	if not player.has_attack_token:
		print("No attack token!")
		return
	
	if current_phase != Phase.MAIN:
		print("Wrong phase for attacking!")
		return
	
	# Tap attackers and trigger ON_ATTACK abilities
	for attacker in attackers:
		if not attacker.is_tapped:
			attacker.tap()
		
		# Trigger ON_ATTACK abilities
		var attack_abilities = attacker.trigger_abilities(2)  # ON_ATTACK = 2
		for ability in attack_abilities:
			# ON_ATTACK abilities resolve immediately
			if ability.effect and ability.effect is Callable:
				ability.controller = player
				ability.effect.call(ability)
	
	# Create attack on stack
	var attack_data = {
		"attackers": attackers,
		"targets": targets,
		"controller": player_idx,
		"blocked": false
	}
	
	stack.append(attack_data)
	player.has_attack_token = false
	player.has_attacked_this_turn = true
	
	current_phase = Phase.COMBAT
	emit_signal("phase_changed", current_phase)
	
	# Give opponent priority to block or respond
	give_priority(1 - player_idx)

func declare_blockers(player_idx: int, blocks: Dictionary):
	"""Declare blockers for an attack"""
	# blocks format: {attacker: [blockers]}
	if stack.is_empty():
		return

	var attack_data = stack[-1]
	attack_data["blocks"] = blocks
	attack_data["blocked"] = true

	# Continue with combat resolution
	pass_priority(player_idx)

func can_block(blocker: Card, attacker: Card) -> bool:
	"""Check if a blocker can block an attacker (rules.txt:64)"""
	# Evasive can only be blocked by evasive
	if attacker.has_evasive and not blocker.has_evasive:
		return false

	# By default, can block
	return true

func resolve_combat():
	"""Resolve combat damage"""
	if stack.is_empty():
		return
	
	var attack_data = stack.pop_back()
	var attackers = attack_data.attackers
	var blocks = attack_data.get("blocks", {})
	var targets = attack_data.targets
	
	# Resolve each attacker
	for attacker in attackers:
		if attacker in blocks and not blocks[attacker].is_empty():
			# Blocked combat
			var blockers = blocks[attacker]
			resolve_blocked_combat(attacker, blockers)
		else:
			# Unblocked - deal damage to target
			var target = targets.get(attacker)
			if target:
				deal_combat_damage(attacker, target)

func resolve_blocked_combat(attacker: Card, blockers: Array):
	"""Resolve combat between attacker and blockers"""
	# Handle quick strike
	if attacker.has_quick_strike or attacker.has_quick_attack:
		for blocker in blockers:
			blocker.take_damage(attacker.get_total_power(), attacker)

	# Regular combat damage
	var total_blocker_power = 0
	for blocker in blockers:
		# Only apply damage from blockers that are still alive
		if blocker.current_health > 0:
			total_blocker_power += blocker.get_total_power()
			if not attacker.has_quick_strike and not attacker.has_quick_attack:
				blocker.take_damage(attacker.get_total_power(), attacker)

	attacker.take_damage(total_blocker_power)

func deal_combat_damage(attacker: Card, target):
	"""Deal unblocked combat damage to target"""
	var damage = attacker.get_total_power()

	if target is Card:
		# Save original health and next plan BEFORE dealing damage (rules.txt:58)
		var original_health = 0
		var next_plan = null
		if target.card_type == Card.CardType.PLAN:
			original_health = target.current_plan_health
			# Get next plan before target is destroyed and removed from plan_layers
			var player = players[1 - current_player]
			next_plan = player.get_next_plan_after(target)

		target.take_damage(damage, attacker)

		# Check for spillover (target may now be destroyed)
		if attacker.has_spillover and target.card_type == Card.CardType.PLAN:
			var excess = damage - original_health
			if excess > 0 and next_plan:
				next_plan.take_damage(excess, attacker)

func advance_phase():
	"""Move to next phase"""
	match current_phase:
		Phase.START:
			current_phase = Phase.MAIN
		Phase.MAIN:
			current_phase = Phase.END
		Phase.COMBAT:
			current_phase = Phase.END
		Phase.END:
			end_turn()
	
	emit_signal("phase_changed", current_phase)

func end_turn():
	"""End the current turn"""
	var player = players[current_player]
	
	# Apply regeneration
	for card in player.battlefield:
		card.apply_regeneration()
	
	# Reset temporary boosts
	for card in player.battlefield:
		card.temporary_power_boost = 0
		card.temporary_durability_boost = 0
	
	player.has_attacked_this_turn = false
	
	# Switch to other player
	current_player = 1 - current_player
	turn_number += 1
	
	start_turn()

func check_win_condition():
	"""Check if any player has won"""
	for i in range(players.size()):
		var player = players[i]
		if player.plan_layers.is_empty():
			emit_signal("game_ended", 1 - i)
			return true
	return false

func _on_plan_destroyed(_plan: Card):
	"""Called when a plan is destroyed - check for win condition"""
	check_win_condition()
