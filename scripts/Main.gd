# Main.gd - Main game scene
extends Node2D

# Autoload these or preload them
const Card = preload("res://scripts/Card.gd")
const Player = preload("res://scripts/Player.gd")
const GameState = preload("res://scripts/GameState.gd")
const CardDatabase = preload("res://scripts/CardDatabase.gd")

# Game nodes
var game_state: GameState
var card_db: CardDatabase
var player1: Player
var player2: Player

# UI References (you'll create these scenes)
@onready var player1_hand_container = $UI/Player1/HandContainer
@onready var player2_hand_container = $UI/Player2/HandContainer
@onready var player1_battlefield = $UI/Player1/Battlefield
@onready var player2_battlefield = $UI/Player2/Battlefield
@onready var player1_plans = $UI/Player1/PlanLayers
@onready var player2_plans = $UI/Player2/PlanLayers
@onready var stack_display = $UI/Stack
@onready var turn_info = $UI/TurnInfo

func _ready():
	initialize_game()

func initialize_game():
	"""Set up a new game"""
	# Create card database
	card_db = CardDatabase.new()
	add_child(card_db)
	
	# Create players
	player1 = Player.new()
	player1.player_name = "Player 1"
	player1.player_id = 0
	add_child(player1)
	
	player2 = Player.new()
	player2.player_name = "Player 2"
	player2.player_id = 1
	add_child(player2)
	
	# Create decks
	var deck1 = card_db.create_starter_deck(Card.Faction.LANTERN)
	var deck2 = card_db.create_starter_deck(Card.Faction.HEART)
	
	player1.initialize(0, "Player 1", deck1)
	player2.initialize(1, "Player 2", deck2)
	
	# Create game state
	game_state = GameState.new()
	add_child(game_state)
	
	# Connect signals
	connect_signals()
	
	# Start game
	game_state.initialize_game(player1, player2)
	
	# Initial UI update
	update_all_ui()

func connect_signals():
	"""Connect game signals to UI updates"""
	game_state.turn_changed.connect(_on_turn_changed)
	game_state.phase_changed.connect(_on_phase_changed)
	game_state.priority_changed.connect(_on_priority_changed)
	game_state.game_ended.connect(_on_game_ended)
	
	player1.card_drawn.connect(_on_player1_card_drawn)
	player2.card_drawn.connect(_on_player2_card_drawn)
	player1.power_changed.connect(_on_player1_power_changed)
	player2.power_changed.connect(_on_player2_power_changed)

func _on_turn_changed(player_idx: int):
	"""Handle turn change"""
	print("Turn %d - Player %d's turn" % [game_state.turn_number, player_idx + 1])
	update_turn_display()

func _on_phase_changed(phase: int):
	"""Handle phase change"""
	var phase_name = ["Start", "Main", "Combat", "End"][phase]
	print("Phase: ", phase_name)
	update_turn_display()

func _on_priority_changed(player_idx: int):
	"""Handle priority change"""
	print("Priority: Player %d" % [player_idx + 1])
	update_priority_indicator()

func _on_game_ended(winner_idx: int):
	"""Handle game end"""
	print("Game Over! Player %d wins!" % [winner_idx + 1])
	show_victory_screen(winner_idx)

func _on_player1_card_drawn(card: Card):
	"""Update UI when player 1 draws"""
	update_hand_display(player1)

func _on_player2_card_drawn(card: Card):
	"""Update UI when player 2 draws"""
	update_hand_display(player2)

func _on_player1_power_changed(current: int, maximum: int):
	"""Update player 1 power display"""
	update_power_display(player1)

func _on_player2_power_changed(current: int, maximum: int):
	"""Update player 2 power display"""
	update_power_display(player2)

# ===== UI UPDATE FUNCTIONS =====

func update_all_ui():
	"""Update entire UI"""
	update_hand_display(player1)
	update_hand_display(player2)
	update_battlefield_display(player1)
	update_battlefield_display(player2)
	update_plan_display(player1)
	update_plan_display(player2)
	update_power_display(player1)
	update_power_display(player2)
	update_turn_display()
	update_stack_display()

func update_hand_display(player: Player):
	"""Update hand display for a player"""
	# Clear existing cards
	var container = player1_hand_container if player == player1 else player2_hand_container
	for child in container.get_children():
		child.queue_free()
	
	# Add card UI elements
	for card in player.hand:
		var card_ui = create_card_ui(card, player)
		container.add_child(card_ui)

func update_battlefield_display(player: Player):
	"""Update battlefield display"""
	var battlefield = player1_battlefield if player == player1 else player2_battlefield
	for child in battlefield.get_children():
		child.queue_free()
	
	for card in player.battlefield:
		var card_ui = create_card_ui(card, player)
		battlefield.add_child(card_ui)

func update_plan_display(player: Player):
	"""Update plan layer display"""
	var plans = player1_plans if player == player1 else player2_plans
	for child in plans.get_children():
		child.queue_free()
	
	for i in range(player.plan_layers.size()):
		var plan = player.plan_layers[i]
		var plan_ui = create_card_ui(plan, player)
		# Mark front plan
		if i == 0:
			plan_ui.modulate = Color(1, 0.8, 0.8) # Highlight front
		plans.add_child(plan_ui)

func update_power_display(player: Player):
	"""Update power and influence display"""
	# You'll implement this based on your UI layout
	pass

func update_turn_display():
	"""Update turn/phase information"""
	if turn_info:
		var phase_names = ["Start", "Main", "Combat", "End"]
		var text = "Turn %d - Player %d - Phase: %s" % [
			game_state.turn_number,
			game_state.current_player + 1,
			phase_names[game_state.current_phase]
		]
		turn_info.text = text

func update_priority_indicator():
	"""Show which player has priority"""
	# Highlight the active player's area
	pass

func update_stack_display():
	"""Display the current stack"""
	for child in stack_display.get_children():
		child.queue_free()
	
	for item in game_state.stack:
		if "card" in item:
			var card_ui = create_card_ui(item.card, null)
			stack_display.add_child(card_ui)

func create_card_ui(card: Card, owner: Player) -> Control:
	"""Create a UI representation of a card"""
	# This is a placeholder - you'll create a proper CardUI scene
	var card_ui = Panel.new()
	card_ui.custom_minimum_size = Vector2(100, 140)
	
	var vbox = VBoxContainer.new()
	card_ui.add_child(vbox)
	
	# Card name
	var name_label = Label.new()
	name_label.text = card.card_name
	vbox.add_child(name_label)
	
	# Cost
	var cost_label = Label.new()
	cost_label.text = "Cost: %d" % card.power_cost
	vbox.add_child(cost_label)
	
	# Type-specific info
	match card.card_type:
		Card.CardType.ASSET:
			var stats = Label.new()
			stats.text = "%d/%d" % [card.get_total_power(), card.current_health]
			if card.is_tapped:
				stats.text += " (Tapped)"
			vbox.add_child(stats)
		Card.CardType.SPELL:
			var flux_label = Label.new()
			flux_label.text = "Flux: %d" % card.current_flux
			vbox.add_child(flux_label)
		Card.CardType.PLAN:
			var dur_label = Label.new()
			dur_label.text = "Durability: %d" % card.current_plan_health
			vbox.add_child(dur_label)
	
	# Keywords
	if not card.keywords.is_empty():
		var keywords_label = Label.new()
		keywords_label.text = ", ".join(card.keywords)
		vbox.add_child(keywords_label)
	
	# Make clickable
	card_ui.gui_input.connect(_on_card_clicked.bind(card, owner))
	
	return card_ui

func _on_card_clicked(event: InputEvent, card: Card, owner: Player):
	"""Handle card click"""
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		handle_card_selection(card, owner)

func handle_card_selection(card: Card, owner: Player):
	"""Handle selecting a card"""
	# This is where you'd implement card playing logic
	# For now, just print info
	print("Selected: ", card.card_name)
	
	# Example: Try to play the card
	if owner == game_state.players[game_state.priority_player]:
		if card.current_zone == "hand":
			# Check if we can play it
			if card.can_be_played(owner.current_power, owner.current_influence):
				game_state.player_takes_action(owner.player_id, {
					"type": "play_card",
					"card": card
				})
				update_all_ui()

func show_victory_screen(winner_idx: int):
	"""Show victory screen"""
	var popup = AcceptDialog.new()
	popup.dialog_text = "Player %d Wins!" % [winner_idx + 1]
	popup.title = "Game Over"
	add_child(popup)
	popup.popup_centered()

# ===== INPUT HANDLING =====

func _input(event: InputEvent):
	"""Handle global input"""
	if event.is_action_pressed("ui_accept"):
		# Pass priority
		var current_player_obj = game_state.players[game_state.priority_player]
		game_state.player_takes_action(game_state.priority_player, {
			"type": "pass"
		})
		update_all_ui()
	
	if event.is_action_pressed("ui_cancel"):
		# End turn shortcut
		game_state.end_turn()
		update_all_ui()

# ===== EXAMPLE ATTACK FUNCTION =====

func start_attack_with_selected(attackers: Array):
	"""Example of starting an attack"""
	var current_player_obj = game_state.players[game_state.current_player]
	
	# Create targets dictionary (default to front plan)
	var targets = {}
	for attacker in attackers:
		var opponent = game_state.players[1 - game_state.current_player]
		targets[attacker] = opponent.get_front_plan()
	
	game_state.player_takes_action(game_state.current_player, {
		"type": "attack",
		"attackers": attackers,
		"targets": targets
	})
	
	update_all_ui()
