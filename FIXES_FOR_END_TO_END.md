# Fixes Required for End-to-End Testing

## Critical Fixes (Must Fix Before E2E Test)

### Fix 1: Zone Management for Card Death ⚠️ CRITICAL
**Files**: Card.gd
**Functions**: die(), fizzle(), destroy_plan()

**Current Behavior**:
```gdscript
func die():
    current_zone = "graveyard"  # Sets zone but doesn't move card!
    emit_signal("card_destroyed")
    release_captures()
```

**Fixed Behavior**:
```gdscript
func die():
    """Handle card death"""
    if owner_player:
        # Remove from current zone
        if current_zone == "battlefield":
            owner_player.battlefield.erase(self)
        elif current_zone == "stack":
            # Stack cleanup handled by GameState
            pass

        # Add to graveyard
        owner_player.graveyard.append(self)
        current_zone = "graveyard"

    emit_signal("card_destroyed")
    release_captures()
```

**Same fix needed for**:
- `fizzle()` - spells going to graveyard
- `destroy_plan()` - plans being destroyed

### Fix 2: Win Condition Checking
**Files**: GameState.gd, Player.gd

**Changes Needed**:
1. **Player.gd** - Call GameState.check_win_condition() when plan is removed:
```gdscript
func remove_plan(plan: Card):
    """Remove a plan from layers"""
    plan_layers.erase(plan)
    graveyard.append(plan)
    plan.current_zone = "graveyard"
    update_front_plan()
    emit_signal("plan_destroyed", plan)

    # NEW: Check if this was the last plan
    if get_tree() and get_tree().current_scene:
        var game_state = get_tree().current_scene.get_node("GameState")
        if game_state and game_state.has_method("check_win_condition"):
            game_state.check_win_condition()
```

2. **Alternative Approach** - Have GameState connect to plan_destroyed signal:
```gdscript
func initialize_game(player1: Node, player2: Node):
    players = [player1, player2]

    # Connect to plan destruction signals
    for player in players:
        player.connect("plan_destroyed", self, "_on_plan_destroyed")

    # ... rest of initialization

func _on_plan_destroyed(_plan: Card):
    check_win_condition()
```

### Fix 3: Plan Destruction Proper Cleanup
**Files**: Card.gd

**Issue**: destroy_plan() doesn't call Player.remove_plan()

**Fix**: Have destroy_plan() properly interact with owner:
```gdscript
func destroy_plan():
    """Handle plan destruction"""
    if owner_player and owner_player.has_method("remove_plan"):
        owner_player.remove_plan(self)
    else:
        # Fallback if no owner
        current_zone = "graveyard"
        emit_signal("card_destroyed")

    release_captures()
```

---

## Fixes Priority

**Priority 1 (MUST FIX)**:
1. Fix Card.die() zone management
2. Fix Card.destroy_plan() to call Player.remove_plan()
3. Add win condition checking after plan destruction

**Priority 2 (SHOULD FIX)**:
4. Fix Card.fizzle() zone management (for spell countering)

**Priority 3 (NICE TO HAVE)**:
5. Connect card_destroyed signals if we want reactive systems

---

## Implementation Plan

1. **Fix Card.gd**:
   - Update die() to properly move cards to graveyard
   - Update destroy_plan() to call Player.remove_plan()
   - Update fizzle() similarly

2. **Fix GameState.gd**:
   - Connect to player plan_destroyed signals
   - Call check_win_condition() in _on_plan_destroyed()

3. **Test the fixes**:
   - Create simple test for card death
   - Create simple test for plan destruction
   - Create simple test for win condition

4. **Create comprehensive E2E test**:
   - Full game simulation
   - Multiple turns
   - Combat
   - Win condition reached

---

## Game Rules Compliance ✅

All fixes maintain adherence to game rules:
- Dead assets go to graveyard ✓
- Destroyed plans go to graveyard ✓
- Game ends when all plans destroyed ✓
- Zone tracking is consistent ✓

---

## Next Steps

1. Implement Fix 1 (Card.die())
2. Implement Fix 2 (Card.destroy_plan())
3. Implement Fix 3 (Win condition checking)
4. Test each fix individually
5. Create comprehensive E2E test
