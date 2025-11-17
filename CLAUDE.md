# Best Laid Plans - Developer Documentation for Claude

## Quick Start
This is a Godot 4 project for a digital card game called "Best Laid Plans". Read this document first when approaching this codebase fresh.

**First Steps When Working on This Project:**
1. Read `rules.txt` for complete game mechanics
2. Read `sample_game.txt` for a practical example of gameplay
3.. This file (CLAUDE.md) for codebase architecture

**IMPORTANT**: 
	NEVER run Godot commands (`godot`, `godot --headless`, etc.) in this project. The user will run tests and the game themselves. 
	NEVER edit a .tscn file. It is fine to read them, just never directly edit them.

## Game Overview

### Win Condition
Destroy all of your opponent's plans. Plans are defensive layers that protect players from defeat.

### Core Resources
- **Power**: Refreshes each turn, spent to play cards
- **Influence**: Permanent resource gained from playing cards as power sources, required to meet card costs
- **Attack Token**: One per turn, spent when attacking

### Card Types
1. **Assets** (creatures/operatives): Power/Durability, can attack/block
2. **Spells**: One-time effects with Flux (health-like property)
3. **Plans**: Defensive layers with durability, create persistent effects
4. **Power Sources**: Cards played as resources (any card can become a power source)

### Five Factions
- **Flaying Lantern** (L): Aggressive spells, amplification, burn
- **Stone Clock** (C): Control, ramp, temporary powerful effects
- **Heart of Nectar** (H): Creature-based, combat tricks, recursion
- **Handprint on Glass** (D/Hand): Control, capture, removal
- **Bloody Scales** (S): Card advantage, choice-based effects, counterspells

### Key Mechanics
- **Priority System**: Alternating actions between players
- **The Stack**: LIFO resolution (last in, first out)
- **Speed**: Fast (anytime), Medium (your turn), Slow (your turn, before attacking)
- **Blitz**: Resolves immediately, bypasses stack
- **Plan Layers**: Stacked defenses (front plan is vulnerable)

## Project Structure

```
bestlaidplans/
├── scripts/               # Core game logic (GDScript)
│   ├── Card.gd           # Base card class
│   ├── Player.gd         # Player state and resources
│   ├── GameState.gd      # Game flow, turn management, stack
│   ├── Ability.gd        # Ability base class
│   ├── AbilityLibrary.gd # Factory for common abilities
│   ├── CardDatabase.gd   # All card definitions
│   └── Main.gd           # Main game scene and UI
├── scenes/
│   └── Main.tscn         # Main scene file
├── test/                 # GdUnit tests
│   ├── test_card.gd
│   ├── test_player.gd
│   ├── test_gamestate.gd
│   ├── test_ability.gd
│   └── test_integration.gd
├── addons/               # GDMUT C# testing framework
├── rules.txt             # Complete game rules
├── sample_game.txt       # Example game walkthrough
├── ABILITY_REVIEW.md     # Ability system documentation
└── CLAUDE.md             # This file
```

## Core Architecture

### 1. Card.gd (scripts/Card.gd:1)
**Purpose**: Represents all card types in the game

**Key Properties**:
```gdscript
- card_name, card_type, speed, faction
- power_cost, influence_cost (Dictionary)
- power, durability, current_health (Assets)
- flux, current_flux (Spells)
- plan_durability, current_plan_health (Plans)
- keywords (Array of strings)
- abilities (Array of Ability objects)
- current_zone (deck/hand/battlefield/graveyard/stack/plan_layer)
- owner_player (Player reference)
```

**Key Methods**:
- `initialize(data: Dictionary)`: Set up card from data
- `add_ability(ability: Ability)`: Add and categorize abilities
- `can_be_played(power, influence)`: Check if playable
- `take_damage(amount, source)`: Handle damage (different for each type)
- `heal(amount)`: Restore health
- `tap()/untap()`: Asset tapping
- `trigger_abilities(trigger_type, context)`: Fire triggered abilities
- `die()/fizzle()/destroy_plan()`: Removal effects

**Important**: Cards are Node2D objects to support visual representation.

### 2. Player.gd (scripts/Player.gd:1)
**Purpose**: Manages player state, resources, and zones

**Key Properties**:
```gdscript
- max_power, current_power
- current_influence (Dictionary: {Faction: count})
- power_sources (Array of cards used as power)
- deck, hand, battlefield, graveyard (Arrays)
- plan_layers (Array, ordered front-to-back)
- has_attack_token, has_attacked_this_turn
- can_play_power_this_turn
- pending_amplify (for amplify mechanic)
```

**Key Methods**:
- `initialize(id, name, deck_list)`: Set up player
- `draw_card()`: Draw from deck
- `play_card_as_power(card)`: Convert card to power source
- `refresh_power()`: Reset power at turn start
- `spend_power(amount)`: Pay for cards
- `channel_power(amount)`: Temporary power
- `sacrifice_power(amount)`: Permanent power loss
- `add_plan(plan, position)`: Add to plan layers
- `get_front_plan()`: Get vulnerable plan
- Various utility methods for getting assets by state

**Important Signals**:
- `power_changed`, `influence_changed`, `card_drawn`, `plan_destroyed`

### 3. GameState.gd (scripts/GameState.gd:1)
**Purpose**: Orchestrates game flow, manages the stack, handles priority

**Key Properties**:
```gdscript
- current_phase (START/MAIN/COMBAT/END)
- current_player (0 or 1)
- priority_player (who can act now)
- turn_number
- players (Array of Player nodes)
- stack (Array of cards/abilities to resolve)
- waiting_for_response (bool)
```

**Key Methods**:
- `initialize_game(p1, p2)`: Start game
- `start_turn()`: Begin turn (decay, untap, refresh, draw)
- `give_priority(player_idx)`: Pass priority
- `player_takes_action(player_idx, action)`: Handle player actions
- `play_card(player_idx, card)`: Play a card
- `activate_ability(player_idx, source, ability)`: Activate ability
- `pass_priority(player_idx)`: Pass action
- `resolve_stack_top()`: Resolve top stack item
- `start_attack(player_idx, attackers, targets)`: Begin combat
- `declare_blockers(player_idx, blocks)`: Block attackers
- `resolve_combat()`: Calculate combat damage
- `end_turn()`: End turn (regeneration, reset boosts)
- `check_win_condition()`: Check for victory

**Turn Flow**:
1. Start: Apply decay, untap, refresh power, draw card
2. Main: Play cards, activate abilities, attack
3. Combat: Declare blockers, resolve damage
4. End: Apply regeneration, reset temporary effects

### 4. Ability.gd (scripts/Ability.gd:1)
**Purpose**: Represents card abilities with triggers, costs, targets, and effects

**Trigger Types**:
- ACTIVATED: Manual activation
- ON_PLAY, ON_ATTACK, ON_BLOCK, ON_DAMAGE, ON_DEATH
- ON_TURN_START, ON_TURN_END
- STATIC: Continuous effect
- ON_SPELL_CAST, ON_RESOLUTION

**Target Types**:
- NONE, SELF, SINGLE_ASSET, SINGLE_PLAN, SINGLE_INSUBSTANTIA
- MULTIPLE_ASSETS, ALL_ASSETS, ALL_ENEMY_ASSETS, ALL_FRIENDLY_ASSETS

**Key Properties**:
```gdscript
- ability_name, ability_text
- trigger_type, speed, has_blitz
- power_cost, requires_tap, requires_sacrifice
- target_type, target_count, targets
- target_filter (Callable for validation)
- effect (Callable that executes the ability)
- effect_params (Dictionary for context/amplify)
- source_card, controller (references)
```

**Key Methods**:
- `can_activate()`: Check if ability is usable
- `activate(targets)`: Trigger ability
- `pay_costs()`: Pay activation costs
- `resolve()`: Execute effect
- `get_valid_targets()`: Find all legal targets

### 5. AbilityLibrary.gd (scripts/AbilityLibrary.gd:1)
**Purpose**: Factory functions for creating common ability patterns

**Available Factories**:
- `create_damage_ability(amount, target_type)`
- `create_channel_ability(amount)` - Temporary power
- `create_amplify_ability(amount)` - Boost next spell
- `create_heal_ability(amount, target_type)`
- `create_draw_ability(count)`
- `create_fetch_ability(faction)` - Add power source to hand
- `create_stat_boost_ability(power, dur, permanent)`
- `create_set_stats_ability(power, dur)` - Exact stats (e.g., "becomes 4/4")
- `create_tap_ability()`, `create_untap_ability()`
- Card-specific: `create_shot_caller_ability()`, `create_vision_seeker_ability()`, etc.

**Pattern**: Most abilities return an Ability object with effect as a Callable:
```gdscript
ability.effect = func(ab: Ability):
	# ab.targets contains selected targets
	# ab.controller is the player
	# ab.source_card is the card with this ability
	# ab.effect_params contains extra data like amplify_bonus
	for target in ab.targets:
		target.take_damage(amount)
```

### 6. CardDatabase.gd (scripts/CardDatabase.gd:1)
**Purpose**: Central repository of all card definitions

**Structure**:
```gdscript
var cards: Dictionary = {}  # name -> card data

func add_card(data: Dictionary):
	# data contains:
	# - name, type, faction, power_cost, influence_cost
	# - speed, keywords, text
	# - Type-specific: power/durability, flux, plan_durability
	# - ability_objects (Array of Ability instances)
	cards[data.name] = data

func create_card_instance(card_name: String) -> Card:
	# Creates a new Card object from stored data
```

**Adding a New Card**:
```gdscript
add_card({
	"name": "My Asset",
	"type": Card.CardType.ASSET,
	"faction": Card.Faction.LANTERN,
	"power_cost": 3,
	"influence_cost": {Card.Faction.LANTERN: 1},
	"speed": Card.Speed.MEDIUM,
	"power": 2,
	"durability": 3,
	"keywords": ["hunter", "blitz"],
	"text": "Tap: Deal 2 damage",
	"ability_objects": [
		AbilityLibrary.create_damage_ability(2)
	]
})
```

## Important Gameplay Patterns

### Playing a Card
1. Player has priority
2. Check speed restrictions (Fast/Medium/Slow)
3. Check resource costs (power + influence)
4. Spend power
5. If Blitz: resolve immediately
6. Otherwise: add to stack, give opponent priority

### Stack Resolution
1. Both players pass consecutively
2. Top item resolves (LIFO)
3. Triggered abilities may fire (e.g., ON_RESOLUTION)
4. Give priority again if stack not empty
5. Repeat until stack empty

### Combat Flow
1. Attacker declares attackers (taps them)
2. Trigger ON_ATTACK abilities
3. Add attack to stack
4. Defender gets priority (can play Fast spells/abilities)
5. Defender declares blockers
6. Resolve combat:
   - Quick Strike/Attack damage first
   - Regular damage simultaneously
   - Unblocked attackers hit targets
   - Spillover damage continues to next plan

### Amplify Mechanic
1. Ability sets `player.pending_amplify = X`
2. Next spell played consumes this value
3. In GameState.resolve_spell(), amplify bonus added to effect_params
4. Spell's effect reads `ab.effect_params.get("amplify_bonus", 0)`

### Capture Mechanic
1. Warden card captures target
2. Target stored in warden.capturing array
3. Target.captured_by points to warden
4. If warden dies/captured: release_captures() called
5. Released cards return to appropriate zone

## Testing Approach

**Framework**: GdUnit (GDScript testing)

**Test Files**:
- `test_card.gd`: Card initialization, damage, keywords
- `test_player.gd`: Resources, zones, power management
- `test_gamestate.gd`: Turn flow, priority, stack
- `test_ability.gd`: Ability activation, targeting
- `test_integration.gd`: Full game scenarios

**Pattern**:
```gdscript
func before_test():
	# Create and add test objects
	game_state = auto_free(GameState.new())
	add_child(game_state)

func test_example():
	# Arrange
	var card = create_test_card()

	# Act
	card.take_damage(3)

	# Assert
	assert_int(card.current_health).is_equal(2)
```

## Common Development Patterns

### Creating a New Card
1. Add definition in CardDatabase.initialize_cards()
2. Create ability in AbilityLibrary if needed
3. Test in test_integration.gd
4. Update rules.txt with card text

### Implementing a Triggered Ability
```gdscript
var ability = Ability.new()
ability.trigger_type = Ability.TriggerType.ON_ATTACK
ability.effect = func(ab: Ability):
	if ab.controller:
		ab.controller.channel_power(2)
card.add_ability(ability)
```

### Implementing an Activated Ability
```gdscript
var ability = Ability.new()
ability.trigger_type = Ability.TriggerType.ACTIVATED
ability.speed = Card.Speed.FAST
ability.requires_tap = true
ability.target_type = Ability.TargetType.SINGLE_ASSET
ability.effect = func(ab: Ability):
	for target in ab.targets:
		target.take_damage(3, ab.source_card)
```

### Adding a Keyword
1. Add keyword string to card's keywords array
2. Update Card.parse_keywords() if it needs special handling
3. Implement mechanic in GameState combat resolution if needed

### Priority System
- `play_card()` checks if player has priority before allowing card play
- `player_takes_action()` also checks priority (redundant but safe)
- `activate_ability()` checks priority for non-Blitz abilities
- Always verify `player_idx == priority_player` before state changes

## Critical Implementation Details

### Zone Management
Cards track their zone via `current_zone` string:
- "deck", "hand", "battlefield", "graveyard", "stack", "plan_layer", "power"
- Always update when moving cards between zones
- Players have zone arrays that must stay in sync

### Plan Layer Ordering
- `plan_layers[0]` is the front plan (vulnerable)
- Add to front: `plan_layers.push_front(plan)`
- Add to back: `plan_layers.push_back(plan)`
- Always call `update_front_plan()` after changes
- Plans with "obvious" keyword MUST go in front

### Temporary vs Permanent Buffs
- Temporary: `temporary_power_boost`, reset at end of turn
- Permanent: modify base `power`/`durability`
- Get current values: `get_total_power()`, `get_total_durability()`

### Speed Restrictions
```gdscript
# Fast: Always playable with priority
# Medium: Only on your turn
# Slow: Only on your turn, before attacking, not in combat
if card.speed == Card.Speed.SLOW:
	player.has_attack_token = false  # Playing slow loses attack
```

### Signals and UI
- Game state changes emit signals
- Main.gd connects to signals
- UI updates in response to signals
- Don't update UI directly from game logic

## Quick Reference

### Card Type Checks
```gdscript
if card.card_type == Card.CardType.ASSET:
if card.card_type == Card.CardType.SPELL:
if card.card_type == Card.CardType.PLAN:
```

### Faction Checks
```gdscript
Card.Faction.LANTERN  # L
Card.Faction.CLOCK    # C
Card.Faction.HEART    # H
Card.Faction.HAND     # D (Handprint)
Card.Faction.SCALES   # S
```

### Common Card Properties to Check
- `card.is_tapped` (bool)
- `card.has_blitz` (bool)
- `card.keywords` (Array)
- `card.current_health` (int, for assets)
- `card.current_flux` (int, for spells)
- `card.current_plan_health` (int, for plans)

### Accessing Game State from Ability
```gdscript
ability.effect = func(ab: Ability):
	var player = ab.controller
	var source = ab.source_card
	var game_state = ab.get_game_state()
	var opponent = game_state.players[1 - player.player_id]
```

## Known Limitations / TODO

Based on reviewing the codebase:

1. **UI**: Main.gd references UI nodes that may not exist in Main.tscn yet
2. **CardDatabase**: Not all cards from rules.txt are implemented
3. **Hidden/Disguise**: Mechanic defined but not fully tested
4. **Master Plans**: Quest system not fully implemented
5. **Some Keywords**: "Tether", "Predict" need full implementation
6. **Multiplayer**: Only local two-player supported

## Development Tips

1. **When Adding Cards**: Use AbilityLibrary for common effects, only write custom Callables for unique cards
2. **When Testing**: Start with unit tests, move to integration tests for complex interactions
3. **When Debugging**: Check signals are connected, verify zone management, print stack contents
4. **Performance**: Card objects are lightweight, but create instances sparingly in hot paths
5. **GDScript Gotchas**:
   - Arrays/Dicts are passed by reference
   - Use `duplicate()` when needed
   - Callables capture variables by reference
   - **CRITICAL**: Use `player.player_id` to index into `players` array, NOT `player.get_index()`
	 - `get_index()` returns node position in scene tree (could be any value)
	 - `player_id` is explicitly set to 0 or 1 for game logic

## File Location Quick Reference

- **Game Rules**: `rules.txt`
- **Example Game**: `sample_game.txt`
- **Ability System Docs**: `ABILITY_REVIEW.md`
- **Main Game Logic**: `scripts/GameState.gd`
- **Card Definitions**: `scripts/CardDatabase.gd`
- **Ability Factories**: `scripts/AbilityLibrary.gd`
- **Tests**: `test/` directory

## Summary for Quick Onboarding

Best Laid Plans is a strategic card game with:
- 5 factions, multiple card types
- Resource management (Power/Influence)
- Priority-based turn system with a stack
- Defensive plan layers as win condition
- Complex ability system with triggers and effects

The codebase uses clean separation:
- Card: Data + state
- Player: Resources + zones
- GameState: Flow + stack
- Ability: Triggers + effects

Start by reading rules.txt, then review the core classes (Card, Player, GameState), then look at CardDatabase to see how cards are defined.

## Questions to Ask When Working on This Project

Before implementing features, clarify:
1. Does this card/ability fit existing patterns in AbilityLibrary?
2. What trigger type is this (activated vs triggered)?
3. Does this affect the stack or resolve immediately (Blitz)?
4. What zones need to be updated?
5. Are there edge cases with capture/release?
6. How does this interact with amplify/temporary buffs?
7. Does this need special combat handling?

This should give you everything needed to jump into the codebase effectively!
