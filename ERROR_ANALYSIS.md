# Integration Test Error Analysis

## Overview
8 tests failed, 11 passed. Main issues: triggered abilities not firing, priority conflicts, and resource management bugs.

---

## Failed Tests Analysis

### 1. ❌ test_turn_1_play_power (Line 3-11)
**Error**: Expected `max_power = 1`, got `0`

**Location**: test_integration.gd:43
```gdscript
assert_int(player1.max_power).is_equal(1)
```

**Problem**: After `player1.play_card_as_power(d_power)`, max_power is 0

**Root Cause**: The test doesn't add the card to the scene tree, so it might not have required properties initialized.

**More Likely Cause**: Looking at Player.play_card_as_power() (Player.gd:81-111), the function should work. But the card might not have proper initialization or the hand.has(card) check might fail.

**Solution**:
1. Verify card is properly in hand before calling play_card_as_power
2. Check if card initialization set faction properly
3. The card needs to be auto_freed properly

---

### 2. ❌ test_turn_1_play_power_junkie (Line 13-21)
**Error**: Expected `battlefield.size = 1`, got `0`

**Location**: test_integration.gd:65
```gdscript
assert_array(player2.battlefield).has_size(1)
```

**Problem**: Power Junkie with Blitz didn't enter battlefield

**Root Cause**: **PRIORITY CHECK!** We just added a priority check to `play_card()`.
- Test calls: `game_state.play_card(1, power_junkie)`
- Player 2 doesn't have priority (player 0 starts with priority)
- New check at GameState.gd:180 rejects the play

**Solution**: Set priority to player 2 before playing:
```gdscript
game_state.priority_player = 1  // Add this before play_card
game_state.play_card(1, power_junkie)
```

---

### 3. ❌ test_growth_tender_slow_card (Line 28-33)
**Error**: Expected `has_attack_token = false`, but it's `true`

**Location**: test_integration.gd:103
```gdscript
assert_bool(player2.has_attack_token).is_false()
```

**Problem**: Slow card didn't remove attack token

**Root Cause**: Same as #2 - **PRIORITY CHECK**
- Player 2 doesn't have priority
- Card never actually gets played
- Attack token never gets removed

**Solution**: Set priority before playing:
```gdscript
game_state.priority_player = 1  // Add this
game_state.play_card(1, growth_tender)
```

---

### 4. ❌ test_amplify_then_glare (Line 40-53)
**Error 1**: Expected `pending_amplify = 2`, got `0`
**Error 2**: Expected `target.health = 2`, got `4`

**Location**: test_integration.gd:151, 160

**Problem**: Amplify spell not setting pending_amplify, target taking wrong damage

**Root Cause**: Looking at the test, it directly calls `game_state.resolve_spell(amplify)` without going through the stack. Let me check AbilityLibrary.create_amplify_ability():

Line 50 in AbilityLibrary.gd:
```gdscript
ab.controller.pending_amplify = ab.controller.get("pending_amplify") + amount
```

This line is suspicious! `ab.controller.get("pending_amplify")` will return null if pending_amplify doesn't exist as a property, and null + 2 = error or 0.

**Actual Cause**: The `controller` is set in Card.add_ability() (line 123), which sets it to `owner_player`. But when the test calls resolve_spell, the ability's controller might not be properly set!

Looking at test line 148:
```gdscript
amplify.owner_player = player1
```

The owner_player is set, but abilities.controller might not be set because add_ability sets controller = owner_player, but if owner_player is set AFTER abilities are added (by card_db), controller would be null.

**Solution**: The abilities need their controller set. In resolve_spell (GameState.gd:307-327), we need to ensure ability.controller is set:
```gdscript
for ability in spell.abilities:
    if not ability.controller:
        ability.controller = player  # Set it here
    ability.effect_params["amplify_bonus"] = amplify_bonus
```

**Error 2 Explanation**: Target has 4 health because Glare dealt 2 damage (no amplify applied), so 6-2=4 instead of expected 6-4=2.

---

### 5. ❌ test_vision_seeker_resolution (Line 55-63)
**Error**: Expected `total_power = 2`, got `0`

**Location**: test_integration.gd:182

**Problem**: Vision Seeker's ON_RESOLUTION trigger didn't fire

**Root Cause**: Looking at GameState.resolve_spell() (line 307-327), after executing spell abilities, it needs to call trigger_on_resolution_abilities().

Currently resolve_spell does NOT call trigger_on_resolution_abilities()! That function is only called in resolve_stack_top() (line 299).

**Solution**: Add trigger call to resolve_spell():
```gdscript
func resolve_spell(spell: Card):
    # ... existing code ...

    # After resolving, spell goes to graveyard
    spell.current_zone = "graveyard"
    player.graveyard.append(spell)

    # Trigger ON_RESOLUTION abilities    trigger_on_resolution_abilities()  # ADD THIS LINE
```

---

### 6. ❌ test_vision_seeker_multiple_resolutions (Line 85-93)
**Error**: Expected `total_power = 6`, got `0`

**Root Cause**: Same as #5 - ON_RESOLUTION triggers not firing

**Solution**: Same as #5

---

### 7. ❌ test_resource_management (Line 110-123)
**Error 1**: Expected `max_power = 1`, got `0`
**Error 2**: Expected `current_power = 1`, got `0`

**Location**: test_integration.gd:372-373

**Problem**: Same as test #1 - playing card as power not working

**Root Cause**: Let me look at the test more carefully:
```gdscript
var power = Card.new()
power.faction = Card.Faction.LANTERN
player1.hand.append(power)
player1.play_card_as_power(power)
```

Looking at Player.play_card_as_power() (Player.gd:81-111):
```gdscript
if not hand.has(card):
    print("Card not in hand!")
    return
```

The issue might be that the card is created with `Card.new()` instead of `auto_free(Card.new())`. But more importantly, let's check if hand.has() works correctly.

Actually, this should work. Let me check if there's an issue with the card not being in hand. The test appends it with `player1.hand.append(power)`, which should work.

**Likely Cause**: The card object comparison might be failing, or the card needs initialization. Let me check if a card needs to call initialize() first.

Actually, looking more carefully - the card is NOT initialized! It just sets faction. But play_card_as_power checks `hand.has(card)` which should work with object reference...

**Most Likely Cause**: The test creates the Card with `Card.new()` not `auto_free(Card.new())`, so it's not tracked. But that shouldn't affect hand.has().

Wait, I see it now. After `initialize_game()`, the test tries to append to hand. But initialize_game clears everything and sets up fresh state. Let me check if that's the issue... no, the test doesn't call initialize_game.

Actually, the real issue might be simpler: After calling `end_turn()` and `start_turn()`, it's Player 2's turn (current_player = 1), but we're checking player1.current_power. After player 1's turn ends and player 2's turn starts, player1's power might not refresh because it's not their turn!

Looking at GameState.start_turn() (line 39-65):
```gdscript
var player = players[current_player]
// ...
player.refresh_power()
```

It only refreshes the CURRENT player's power! So after end_turn(), it becomes player 2's turn, and player 1's power doesn't refresh.

**Solution**: The test needs to end player 2's turn and start player 1's turn again, OR check player2's power instead.

---

### 8. ❌ test_on_play_trigger (Line 130-135)
**Error**: Expected `triggered = true`, got `false`

**Location**: test_integration.gd:421

**Problem**: ON_PLAY trigger didn't fire

**Root Cause**: Looking at GameState.resolve_card_immediately() (line 227-246), for ASSET cards:
```gdscript
var on_play_abilities = card.trigger_abilities(0)  # Ability.TriggerType.ON_PLAY = 0
for ability in on_play_abilities:
    if ability.has_blitz:
        resolve_ability({"ability": ability, ...})
    else:
        stack.append({"type": "ability", ...})
```

The test's ON_PLAY ability has `has_blitz = true`, so it should call resolve_ability(). But the test variable `triggered` is a local variable in the test function, not accessible from the ability's effect closure!

**Actual Cause**: The lambda `func(ab): triggered = true` is trying to set a local variable, but GDScript lambdas might not capture by reference properly, OR the ability simply isn't being triggered.

Let me check if the ability.controller is set... the test creates the card and adds the ability before setting owner_player:
```gdscript
var card_with_on_play = Card.new()
card_with_on_play.initialize(...)
card_with_on_play.owner_player = player1  // Set AFTER initialization

var on_play_ability = Ability.new()
// ...
card_with_on_play.add_ability(on_play_ability)  // This sets controller = owner_player
```

Since owner_player is set before add_ability, the controller should be set correctly.

**Most Likely Cause**: The effect lambda isn't being called because the ability isn't in triggered_abilities array (it's checking ON_PLAY but the ability might not be categorized correctly), OR the effect isn't being executed in resolve_ability.

Looking at Card.add_ability() (line 120-133):
```gdscript
match ability.trigger_type:
    Ability.TriggerType.ACTIVATED:
        activated_abilities.append(ability)
    Ability.TriggerType.STATIC:
        static_abilities.append(ability)
    _:
        triggered_abilities.append(ability)
```

ON_PLAY should fall into the `_` case and go to triggered_abilities. That should work.

**Solution**: The issue is likely in resolve_ability. Let me check that function (GameState.gd:136-149):
```gdscript
func resolve_ability(ability_data: Dictionary):
    var ability = ability_data.ability

    if ability is Ability:
        ability.resolve()
    else:
        # Fallback...
```

It calls ability.resolve() which calls effect.call(self). That should work.

The REAL issue is probably that the test variable `triggered` isn't being properly captured or modified. GDScript lambdas might have scope issues.

**Better Solution**: Instead of checking a local variable, have the effect modify something on the card or game state that can be verified.

---

## Summary of Root Causes

### Primary Issues:
1. **Priority Check Breaking Tests** (3 failures)
   - Tests 2, 3: play_card() now requires priority but tests don't set it
   - Solution: Set `game_state.priority_player` before calling play_card

2. **ON_RESOLUTION Not Triggered** (2 failures)
   - Tests 5, 6: resolve_spell doesn't call trigger_on_resolution_abilities()
   - Solution: Add trigger call to resolve_spell()

3. **Ability Controller Not Set** (1 failure)
   - Test 4: Abilities created from CardDatabase might not have controller set when spell resolves
   - Solution: Set controller in resolve_spell if not already set

4. **Turn Mechanics Misunderstanding** (1 failure)
   - Test 7: Power only refreshes for current player, not both
   - Solution: Fix test to check correct player or end both turns

5. **Variable Capture Issues** (1 failure)
   - Test 8: Lambda might not capture local variable correctly
   - Solution: Test design issue - verify differently

---

## Fixes Required

### GameState.gd Changes:
1. Add controller check in resolve_spell (line 319)
2. Add trigger_on_resolution_abilities() call in resolve_spell (after line 327)

### Test Changes:
1. Add priority_player = 1 in tests 2, 3
2. Fix test 7 to properly test turn mechanics
3. Redesign test 8 to not rely on lambda variable capture

### Orphan Nodes (Warning, not critical):
All tests have orphan node warnings - memory leak from nodes not being freed. This needs cleanup using auto_free() properly or manual cleanup in after_test().

---

## Next Steps

1. Fix GameState.gd (controller and trigger issues)
2. Fix integration tests (priority and turn issues)
3. Address orphan nodes (memory cleanup)
