# ConsolePlaytest.gd - Console-based playtest interface
extends Node

const PlaytestController = preload("res://scripts/PlaytestController.gd")
const Card = preload("res://scripts/Card.gd")
const Ability = preload("res://scripts/Ability.gd")

var controller: PlaytestController
var input_buffer: String = ""
var awaiting_blocker_declaration: bool = false

func _ready():
	print("\n==========")
	print("BEST LAID PLANS - Console Playtest")
	print("==========\n")

	controller = PlaytestController.new()
	controller.ai_enabled = true
	controller.use_random_cards = true
	controller.random_card_count = 50
	add_child(controller)

	controller.connect("game_ready", _on_game_ready)
	controller.connect("turn_changed", _on_turn_changed)
	controller.connect("game_over", _on_game_over)

	print_help()

func print_help():
	print("\n--- CONTROLS ---")
	print("  P [index]          - Play card as power")
	print("  C [index]          - Play card from hand")
	print("  A [idx1 idx2 ...]  - Attack with creatures")
	print("  B [blocker] [attacker] - Declare blocker (during combat)")
	print("  T [index]          - Tap/activate creature ability")
	print("  E                  - End turn / Pass priority")
	print("")
	print("  H                  - Show your hand")
	print("  B                  - Show battlefield")
	print("  O                  - Show opponent's hand")
	print("  G                  - Show graveyards")
	print("  L                  - Show plan layers")
	print("  S                  - Show game state")
	print("  ?                  - Show this help")
	print("  Q                  - Quit")
	print("\nType command and press ENTER. Use BACKSPACE to edit.")
	print("==========\n")

func _on_game_ready():
	print("\n[GAME] Game is ready!")
	show_game_state()
	print("\n> ", input_buffer)

func _on_turn_changed(player_id: int):
	if player_id == 0:  # Human player
		print("\n" + "=".repeat(40))
		print("YOUR TURN")
		print("=".repeat(40))
		show_game_state()
		show_hand()
		print("\n> ", input_buffer)

func _on_game_over(winner_id: int):
	print("\n" + "=".repeat(40))
	print("GAME OVER!")
	if winner_id == 0:
		print("YOU WIN!")
	else:
		print("AI WINS!")
	print("=".repeat(40))
	await get_tree().create_timer(2.0).timeout
	get_tree().quit()

func _input(event):
	if not event is InputEventKey:
		return

	if not event.pressed:
		return

	# Only process on player's turn (unless declaring blockers)
	if controller.game_state.current_player != 0 and not awaiting_blocker_declaration:
		return

	var keycode = event.keycode

	# Handle special keys
	if keycode == KEY_ENTER:
		handle_command()
		return
	elif keycode == KEY_BACKSPACE:
		if input_buffer.length() > 0:
			input_buffer = input_buffer.substr(0, input_buffer.length() - 1)
			print_input_line()
		return
	elif keycode == KEY_ESCAPE:
		input_buffer = ""
		print_input_line()
		return

	# Handle alphanumeric and space
	var key_char = OS.get_keycode_string(keycode)
	if key_char.length() == 1:
		# Allow letters, numbers, and space
		if key_char.to_upper() in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ":
			input_buffer += key_char.to_upper()
			print_input_line()

func print_input_line():
	"""Print the current input line"""
	print("\r> ", input_buffer, "  ")  # Extra spaces to clear previous text

func handle_command():
	"""Parse and execute the command in input_buffer"""
	var cmd = input_buffer.strip_edges()
	input_buffer = ""

	if cmd.is_empty():
		print_input_line()
		return

	# Smart parsing: handle both "P6" and "P 6" formats
	var parts = []
	if cmd.length() >= 2 and cmd[0] in "PCT" and cmd[1].is_valid_int():
		# Single letter command followed immediately by number (e.g., "P6", "C3", "T0")
		parts.append(cmd[0])  # Command letter
		parts.append(cmd.substr(1))  # Everything after the letter
	elif cmd.length() >= 2 and cmd[0] == "A" and cmd[1].is_valid_int():
		# Attack command: "A012" → ["A", "0", "1", "2"]
		parts.append("A")
		for i in range(1, cmd.length()):
			if cmd[i].is_valid_int():
				parts.append(cmd[i])
			elif cmd[i] == " ":
				continue  # Skip spaces
			else:
				break  # Stop at non-digit
	else:
		# Standard space-separated parsing
		parts = cmd.split(" ", false)  # Split by space, skip empty

	var command = parts[0] if parts.size() > 0 else ""

	match command:
		"?":
			print_help()
		"H":
			show_hand()
		"B":
			if parts.size() == 1:
				show_battlefield()
			elif parts.size() == 3:
				# Block command: B [blocker_idx] [attacker_idx]
				handle_block_command(parts[1], parts[2])
			else:
				print("Invalid block command. Use: B [blocker_idx] [attacker_idx]")
		"O":
			show_opponent_hand()
		"G":
			show_graveyards()
		"L":
			show_plan_layers()
		"S":
			show_game_state()
		"E":
			controller.player_end_turn(0)
		"Q":
			get_tree().quit()
		"P":
			if parts.size() < 2:
				print("Usage: P [index]")
			else:
				handle_play_power_command(parts[1])
		"C":
			if parts.size() < 2:
				print("Usage: C [index]")
			else:
				handle_play_card_command(parts[1])
		"A":
			if parts.size() < 2:
				print("Usage: A [idx1 idx2 ...]")
			else:
				var indices = []
				for i in range(1, parts.size()):
					indices.append(parts[i])
				handle_attack_command(indices)
		"T":
			if parts.size() < 2:
				print("Usage: T [index]")
			else:
				handle_tap_ability_command(parts[1])
		_:
			print("Unknown command: '", command, "'. Type ? for help.")

	print_input_line()

# =============================================================================
# COMMAND HANDLERS
# =============================================================================

func handle_play_power_command(index_str: String):
	"""Handle P [index] command"""
	var index = index_str.to_int()
	var player = controller.player1

	if index < 0 or index >= player.hand.size():
		print("Invalid index. You have ", player.hand.size(), " cards (0-", player.hand.size()-1, ")")
		return

	if not player.can_play_power_this_turn:
		print("You've already played a power this turn!")
		return

	var card = player.hand[index]
	if controller.player_play_power_from_hand(0, index):
		print("✓ Played ", card.card_name, " as power")

func handle_play_card_command(index_str: String):
	"""Handle C [index] command"""
	var index = index_str.to_int()
	var player = controller.player1

	if index < 0 or index >= player.hand.size():
		print("Invalid index. You have ", player.hand.size(), " cards (0-", player.hand.size()-1, ")")
		return

	var card = player.hand[index]
	if controller.player_play_card_from_hand(0, index):
		print("✓ Played ", card.card_name)
	else:
		print("✗ Cannot play ", card.card_name)

func handle_attack_command(index_strs: Array):
	"""Handle A [idx1 idx2 ...] command"""
	var indices = []
	for idx_str in index_strs:
		var idx = str(idx_str).to_int()
		indices.append(idx)

	if controller.player_attack(0, indices):
		print("✓ Attacking with ", indices.size(), " creature(s)")
		awaiting_blocker_declaration = true
		print("\n[COMBAT] Opponent may declare blockers...")
		print("You can use 'B [blocker_idx] [attacker_idx]' to block (for testing)")
		print("Or press 'E' to pass and resolve combat")
	else:
		print("✗ Attack failed")

func handle_block_command(blocker_str: String, attacker_str: String):
	"""Handle B [blocker_idx] [attacker_idx] command"""
	var blocker_idx = blocker_str.to_int()
	var attacker_idx = attacker_str.to_int()

	# This would need integration with GameState blocking
	# For now, just acknowledge
	print("Blocking not fully implemented yet in GameState")
	# TODO: Implement blocking through controller
	awaiting_blocker_declaration = false

func handle_tap_ability_command(index_str: String):
	"""Handle T [index] command - activate creature ability"""
	var index = index_str.to_int()
	var player = controller.player1

	if index < 0 or index >= player.battlefield.size():
		print("Invalid index. You have ", player.battlefield.size(), " creatures (0-", player.battlefield.size()-1, ")")
		return

	var creature = player.battlefield[index]

	# Check for activated abilities
	if creature.activated_abilities.is_empty():
		print("✗ ", creature.card_name, " has no activated abilities")
		return

	# Show available abilities
	print("\n--- Abilities for ", creature.card_name, " ---")
	for i in range(creature.activated_abilities.size()):
		var ability = creature.activated_abilities[i]
		var can_use = ability.can_activate()
		var status = "✓" if can_use else "✗"
		print("  [", i, "] ", status, " ", ability.ability_name)

	if creature.activated_abilities.size() == 1:
		# Auto-select if only one ability
		var ability = creature.activated_abilities[0]
		if ability.can_activate():
			activate_ability_with_targeting(creature, ability)
		else:
			print("✗ Cannot activate ability")
	else:
		print("\nUse: T [creature_idx] [ability_idx]")

func activate_ability_with_targeting(source: Card, ability: Ability):
	"""Activate an ability, handling targeting if needed"""
	# Check if targeting is needed
	if ability.target_type == Ability.TargetType.NONE:
		# No targeting needed, just activate
		controller.game_state.activate_ability(0, source, ability)
		print("✓ Activated ", ability.ability_name)
		return

	# Get valid targets
	var valid_targets = ability.get_valid_targets()
	if valid_targets.is_empty():
		print("✗ No valid targets for ", ability.ability_name)
		return

	# Show targets
	print("\n--- Select Target ---")
	for i in range(valid_targets.size()):
		var target = valid_targets[i]
		print("  [", i, "] ", target.card_name, " - ", get_stats_string(target))

	print("\nTargeting not yet implemented - would need sub-prompt")
	# TODO: Implement targeting sub-prompt

# =============================================================================
# DISPLAY FUNCTIONS
# =============================================================================

func show_hand():
	var player = controller.player1
	print("\n--- YOUR HAND ---")
	if player.hand.is_empty():
		print("  (empty)")
		return

	for i in range(player.hand.size()):
		var card = player.hand[i]
		var cost_str = "Cost: %d" % card.power_cost
		if not card.influence_cost.is_empty():
			var inf_str = ""
			for faction in card.influence_cost:
				inf_str += "%s:%d " % [get_faction_name(faction), card.influence_cost[faction]]
			cost_str += " (" + inf_str.strip_edges() + ")"
		var type_str = get_type_string(card)
		var stats = get_stats_string(card)
		print("  [%d] %s - %s | %s" % [i, card.card_name, cost_str, type_str])
		if stats:
			print("      Stats: %s" % stats)
		if not card.keywords.is_empty():
			print("      Keywords: %s" % ", ".join(card.keywords))

func show_opponent_hand():
	var opponent = controller.player2
	print("\n--- OPPONENT'S HAND ---")
	if opponent.hand.is_empty():
		print("  (empty)")
		return

	for i in range(opponent.hand.size()):
		var card = opponent.hand[i]
		print("  [%d] %s - %s" % [i, card.card_name, get_type_string(card)])

func show_battlefield():
	var player = controller.player1
	print("\n--- YOUR BATTLEFIELD ---")
	if player.battlefield.is_empty():
		print("  (empty)")
	else:
		for i in range(player.battlefield.size()):
			var card = player.battlefield[i]
			var stats = get_stats_string(card)
			var tapped = " [TAPPED]" if card.is_tapped else ""
			var abilities = " (%d abilities)" % card.activated_abilities.size() if card.activated_abilities.size() > 0 else ""
			print("  [%d] %s - %s%s%s" % [i, card.card_name, stats, tapped, abilities])

	var opponent = controller.player2
	print("\n--- OPPONENT'S BATTLEFIELD ---")
	if opponent.battlefield.is_empty():
		print("  (empty)")
	else:
		for i in range(opponent.battlefield.size()):
			var card = opponent.battlefield[i]
			var stats = get_stats_string(card)
			var tapped = " [TAPPED]" if card.is_tapped else ""
			print("  [%d] %s - %s%s" % [i, card.card_name, stats, tapped])

func show_graveyards():
	print("\n--- YOUR GRAVEYARD ---")
	var player = controller.player1
	if player.graveyard.is_empty():
		print("  (empty)")
	else:
		for card in player.graveyard:
			print("  - %s (%s)" % [card.card_name, get_type_string(card)])

	print("\n--- OPPONENT'S GRAVEYARD ---")
	var opponent = controller.player2
	if opponent.graveyard.is_empty():
		print("  (empty)")
	else:
		for card in opponent.graveyard:
			print("  - %s (%s)" % [card.card_name, get_type_string(card)])

func show_plan_layers():
	var player = controller.player1
	print("\n--- YOUR PLAN LAYERS ---")
	if player.plan_layers.is_empty():
		print("  (none)")
	else:
		for i in range(player.plan_layers.size()):
			var plan = player.plan_layers[i]
			var front = " [FRONT]" if i == 0 else ""
			print("  [%d] %s - %d HP%s" % [i, plan.card_name, plan.current_plan_health, front])

	var opponent = controller.player2
	print("\n--- OPPONENT'S PLAN LAYERS ---")
	if opponent.plan_layers.is_empty():
		print("  (none)")
	else:
		for i in range(opponent.plan_layers.size()):
			var plan = opponent.plan_layers[i]
			var front = " [FRONT]" if i == 0 else ""
			print("  [%d] %s - %d HP%s" % [i, plan.card_name, plan.current_plan_health, front])

func show_game_state():
	var info = controller.get_game_state_info()
	var player = controller.player1
	var opponent = controller.player2

	print("\n--- GAME STATE ---")
	print("Turn %d | Phase: %s | Priority: Player %d" % [
		info.turn_number,
		get_phase_name(info.phase),
		info.current_player + 1
	])
	print("")
	print("YOU:")
	print("  Power: %s | Attack Token: %s" % [
		info.player1_power,
		"Yes" if player.has_attack_token else "No"
	])
	print("  Hand: %d | Battlefield: %d | Graveyard: %d" % [
		info.player1_hand_size,
		info.player1_battlefield_size,
		player.graveyard.size()
	])
	print("  Plans: %d" % info.player1_plans)
	if not player.plan_layers.is_empty():
		var front = player.get_front_plan()
		print("    Front: %s (%d HP)" % [front.card_name, front.current_plan_health])
	print("")
	print("OPPONENT:")
	print("  Power: %s | Attack Token: %s" % [
		info.player2_power,
		"Yes" if opponent.has_attack_token else "No"
	])
	print("  Hand: %d | Battlefield: %d | Graveyard: %d" % [
		info.player2_hand_size,
		info.player2_battlefield_size,
		opponent.graveyard.size()
	])
	print("  Plans: %d" % info.player2_plans)
	if not opponent.plan_layers.is_empty():
		var front = opponent.get_front_plan()
		print("    Front: %s (%d HP)" % [front.card_name, front.current_plan_health])

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

func get_type_string(card: Card) -> String:
	match card.card_type:
		Card.CardType.ASSET:
			return "Creature"
		Card.CardType.SPELL:
			return "Spell"
		Card.CardType.PLAN:
			return "Plan"
		Card.CardType.POWER_SOURCE:
			return "Power"
		_:
			return "Unknown"

func get_stats_string(card: Card) -> String:
	match card.card_type:
		Card.CardType.ASSET:
			return "%d/%d" % [card.get_total_power(), card.current_health]
		Card.CardType.PLAN:
			return "%d HP" % card.current_plan_health
		Card.CardType.SPELL:
			return "Flux: %d" % card.flux
		_:
			return ""

func get_phase_name(phase: int) -> String:
	match phase:
		0: return "START"
		1: return "MAIN"
		2: return "COMBAT"
		3: return "END"
		_: return "UNKNOWN"

func get_faction_name(faction: int) -> String:
	match faction:
		Card.Faction.LANTERN: return "L"
		Card.Faction.CLOCK: return "C"
		Card.Faction.HEART: return "H"
		Card.Faction.HAND: return "D"
		Card.Faction.SCALES: return "S"
		_: return "?"
