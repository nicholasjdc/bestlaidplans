# Ability System Documentation

## Overview

The Ability System provides a structured way to implement card abilities and effects. It consists of three main components:

1. **Ability.gd** - Base class for all abilities
2. **AbilityLibrary.gd** - Factory functions for common abilities
3. Integration with Card, Player, and GameState classes

## Architecture

### Ability Class

The `Ability` class represents a single card ability with:

- **Trigger Types**: When the ability activates
  - `ACTIVATED` - Player manually triggers
  - `ON_PLAY` - When card enters battlefield
  - `ON_ATTACK` - When card attacks
  - `ON_BLOCK` - When card blocks
  - `ON_DAMAGE` - When damage is dealt/taken
  - `ON_DEATH` - When card dies
  - `ON_TURN_START` - Start of turn
  - `ON_TURN_END` - End of turn
  - `STATIC` - Continuous effect
  - `ON_SPELL_CAST` - When spell is cast
  - `ON_RESOLUTION` - When spell resolves

- **Costs**: What's required to activate
  - Power cost
  - Tap requirement
  - Sacrifice requirement

- **Targeting**: What the ability targets
  - None, Self, Single Asset/Plan, Multiple, All, etc.
  - Custom target filters

- **Effect**: What the ability does (Callable function)

## Creating Abilities

### Method 1: Using AbilityLibrary (Recommended)

```gdscript
# Simple damage ability
var damage_ability = AbilityLibrary.create_damage_ability(3)

# Channel ability (temporary power)
var channel_ability = AbilityLibrary.create_channel_ability(2)

# Stat boost
var buff_ability = AbilityLibrary.create_stat_boost_ability(2, 1, false)

# Draw cards
var draw_ability = AbilityLibrary.create_draw_ability(2)
```

### Method 2: Creating Custom Abilities

```gdscript
var ability = Ability.new()
ability.ability_name = "Custom Effect"
ability.ability_text = "Do something cool"
ability.trigger_type = Ability.TriggerType.ACTIVATED
ability.speed = Card.Speed.FAST
ability.has_blitz = true
ability.power_cost = 2
ability.requires_tap = true
ability.target_type = Ability.TargetType.SINGLE_ASSET
ability.target_count = 1

# Define the effect
ability.effect = func(ab: Ability):
	for target in ab.targets:
		if target:
			target.take_damage(5, ab.source_card)
			target.tap()
```

## Adding Abilities to Cards

### In CardDatabase

```gdscript
add_card({
	"name": "Damage Dealer",
	"type": Card.CardType.ASSET,
	# ... other card properties ...
	"ability_objects": [
		AbilityLibrary.create_damage_ability(3, Ability.TargetType.SINGLE_ASSET)
	]
})
```

### Programmatically

```gdscript
var card = Card.new()
var ability = AbilityLibrary.create_channel_ability(2)
card.add_ability(ability)
```

## Ability Library Functions

### Damage & Combat
- `create_damage_ability(amount, target_type)` - Deal damage
- `create_fight_ability()` - Two creatures fight
- `create_destroy_ability(target_type)` - Destroy target

### Resource Management
- `create_channel_ability(amount)` - Add temporary power
- `create_fetch_ability(faction)` - Add power source to hand
- `create_draw_ability(count)` - Draw cards

### Stat Modification
- `create_stat_boost_ability(power, durability, permanent)` - Modify stats
- `create_heal_ability(amount, target_type)` - Heal damage

### Control
- `create_tap_ability()` - Tap target
- `create_untap_ability()` - Untap target
- `create_capture_ability()` - Capture target card

### Keywords
- `create_keyword_grant_ability(keyword, target_type)` - Grant keyword

### Tokens
- `create_create_token_ability(power, durability, count)` - Create tokens

### Information
- `create_predict_ability(count)` - Look at top X of deck
- `create_reveal_ability(count)` - Reveal opponent's hand

### Special
- `create_amplify_ability(amount)` - Amplify next spell
- `create_conditional_ability(condition, effect, text)` - Conditional effect

## Implementing Card-Specific Abilities

### Example: Shot Caller

```gdscript
static func create_shot_caller_ability() -> Ability:
	var ability = create_amplify_ability(1)
	ability.ability_name = "Shot Caller Ability"
	ability.trigger_type = Ability.TriggerType.ACTIVATED
	ability.speed = Card.Speed.FAST
	ability.has_blitz = true
	ability.requires_tap = true
	return ability
```

### Example: Vision Seeker (Triggered Ability)

```gdscript
static func create_vision_seeker_ability() -> Ability:
	var ability = Ability.new()
	ability.ability_name = "Power on Resolution"
	ability.ability_text = "Get +2/+0 when a spell or ability resolves"
	ability.trigger_type = Ability.TriggerType.ON_RESOLUTION
	ability.target_type = Ability.TargetType.SELF
	ability.effect = func(ab: Ability):
		if ab.source_card:
			ab.source_card.temporary_power_boost += 2
	return ability
```

### Example: Kidnapper (Complex Triggered)

```gdscript
static func create_kidnapper_ability() -> Ability:
	var ability = Ability.new()
	ability.ability_name = "Capture on Damage"
	ability.ability_text = "If I deal damage to an enemy I capture them"
	ability.trigger_type = Ability.TriggerType.ON_DAMAGE
	ability.effect = func(ab: Ability):
		# context would be passed with damaged target
		var damaged = ab.effect_params.get("target")
		if damaged:
			ab.source_card.capture_card(damaged)
	return ability
```

## Activating Abilities

### From UI (Player Action)

```gdscript
# Get card's activated abilities
var abilities = card.get_activated_abilities()

# Present to player, they select one
var selected_ability = abilities[0]

# Player selects targets
var targets = [some_card]

# Activate through game state
game_state.player_takes_action(player_id, {
	"type": "activate_ability",
	"source": card,
	"ability": selected_ability
})
```

### Triggered Abilities (Automatic)

When an event occurs (e.g., card played, spell resolves), the game automatically checks for triggered abilities:

```gdscript
# In GameState when card enters battlefield
var on_play_ability = card.trigger_abilities(Ability.TriggerType.ON_PLAY)
if on_play_ability:
	# Add to stack
	stack.append({
		"type": "ability",
		"ability": on_play_ability,
		"source": card
	})
```

## Complex Abilities

### Conditional Effects

```gdscript
var conditional = AbilityLibrary.create_conditional_ability(
	func(ab): return ab.source_card.current_health < 3,  # Condition
	func(ab): ab.source_card.heal(5),  # Effect if true
	"If health below 3, heal 5"
)
```

### Multiple Effects

```gdscript
var ability = Ability.new()
ability.effect = func(ab: Ability):
	# Multiple effects
	ab.controller.draw_card()
	ab.controller.channel_power(2)
	for asset in ab.controller.battlefield:
		asset.temporary_power_boost += 1
```

### Delayed Effects

```gdscript
var ability = Ability.new()
ability.effect = func(ab: Ability):
	# Set up a delayed trigger
	ab.controller.delayed_effects.append({
		"trigger": "end_of_turn",
		"effect": func(): ab.source_card.die()
	})
```

## Integration Points

### GameState Integration

The GameState handles:
- Putting activated abilities on the stack
- Resolving abilities in LIFO order
- Managing priority during ability activation
- Triggering automatic abilities at appropriate times

### Card Integration

Cards:
- Store their abilities
- Trigger abilities at appropriate times
- Categorize abilities (activated, triggered, static)
- Provide ability activation status

### Player Integration

Players:
- Provide resources for ability costs
- Track pending effects (like amplify)
- Handle ability resolution impacts

## Best Practices

1. **Use AbilityLibrary**: For common effects, always use library functions
2. **Keep Effects Pure**: Abilities should be self-contained
3. **Clear Naming**: Use descriptive ability names and text
4. **Proper Targeting**: Always validate targets before resolution
5. **Cost Management**: Check costs before allowing activation
6. **Signal Usage**: Connect to ability signals for UI updates

## Example: Complete Card with Abilities

```gdscript
# In CardDatabase
add_card({
	"name": "Multi-Ability Asset",
	"type": Card.CardType.ASSET,
	"faction": Card.Faction.LANTERN,
	"power_cost": 4,
	"influence_cost": {Card.Faction.LANTERN: 2},
	"speed": Card.Speed.MEDIUM,
	"power": 3,
	"durability": 3,
	"keywords": ["hunter"],
	"text": "Tap: Deal 2 damage. When attacks: Draw a card.",
	"ability_objects": [
		# Activated ability
		create_custom_tap_damage(),
		# Triggered ability
		create_custom_attack_draw()
	]
})

func create_custom_tap_damage() -> Ability:
	var ability = AbilityLibrary.create_damage_ability(2)
	ability.requires_tap = true
	ability.speed = Card.Speed.FAST
	return ability

func create_custom_attack_draw() -> Ability:
	var ability = AbilityLibrary.create_draw_ability(1)
	ability.trigger_type = Ability.TriggerType.ON_ATTACK
	return ability
```

## Debugging Abilities

Add debug prints:

```gdscript
ability.effect = func(ab: Ability):
	print("Activating: ", ab.ability_name)
	print("Source: ", ab.source_card.card_name)
	print("Targets: ", ab.targets)
	# ... actual effect ...
	print("Effect complete")
```

## Future Enhancements

Potential additions to the ability system:

1. **Ability Counters** - Track ability usage
2. **Conditional Costs** - Costs that depend on game state
3. **Choice Effects** - Player chooses from multiple effects
4. **Replacement Effects** - Modify other abilities
5. **Linked Abilities** - Abilities that reference each other
6. **Mana Abilities** - Special handling for resource generation

The ability system is designed to be extensible - you can easily add new ability types and effects as your game evolves!
