# Debug Instructions for Remaining Failures

## Great Progress! 16/19 Tests Passing 🎉

Down from 8 failures to just 3, all related to `play_card_as_power()`.

---

## Debug Output Added

I've added comprehensive debug logging to:

### 1. Player.gd (lines 83-98)
Every call to `play_card_as_power()` will now print:
- Player name
- `can_play_power_this_turn` value
- Hand size
- `hand.has(card)` result
- If checks fail: full hand contents and card object
- If checks pass: "Checks passed, playing card..."

### 2. test_integration.gd test_turn_1_play_power (lines 41-52)
Additional debug for the test itself:
- Hand size before/after append
- `hand.has(d_power)` result
- `can_play_power_this_turn` value
- `max_power` before/after play_card_as_power

---

## What to Look For

When you run the tests, the console output will reveal the issue. Look for:

### Scenario A: can_play_power_this_turn is FALSE
```
[Player.play_card_as_power] can_play_power_this_turn: false
Already played power this turn!
```

**Meaning**: Something is setting this to false when it should be true.
**Investigation**: Check if `start_turn()` → `refresh_power()` is being called properly.

---

### Scenario B: hand.has(card) is FALSE
```
[Player.play_card_as_power] hand.has(card): false
Card not in hand!
[DEBUG] hand contents: [...]
[DEBUG] card trying to play: <Card#...>
```

**Meaning**: The card object reference doesn't match what's in the hand array.
**Possible Causes**:
1. GdUnit's `auto_free()` is creating a different instance
2. Array comparison is failing
3. The hand array is being modified/replaced somewhere

---

### Scenario C: Function Never Called
```
(No output at all from Player.play_card_as_power)
```

**Meaning**: The function isn't being executed at all.
**Unlikely**: But would indicate a more fundamental issue.

---

### Scenario D: Everything Looks Good
```
[Player.play_card_as_power] can_play_power_this_turn: true
[Player.play_card_as_power] hand.has(card): true
[Player.play_card_as_power] Checks passed, playing card...
max_power after: 0  ← BUT STILL ZERO!
```

**Meaning**: The function executes but `max_power += 1` doesn't work.
**This Would Be Very Strange**: Would suggest a GDScript bug or something overwriting max_power.

---

## Expected Output Format

For test_turn_1_play_power, you should see something like:

```
=== DEBUG test_turn_1_play_power ===
Hand size before append: 2
Hand size after append: 3
hand.has(d_power): true/false  ← KEY
can_play_power_this_turn: true/false  ← KEY
max_power before: 0

[Player.play_card_as_power] Called for player Player 1
[Player.play_card_as_power] can_play_power_this_turn: true/false  ← KEY
[Player.play_card_as_power] hand.size(): 3
[Player.play_card_as_power] hand.has(card): true/false  ← KEY

(Either error message OR "Checks passed")

max_power after: 0/1
=== END DEBUG ===
```

---

## Next Steps After Getting Debug Output

1. **Share the console output** with me (specifically the debug lines)
2. I'll identify the exact issue
3. We'll fix it properly while maintaining game rules compliance

---

## Hypothesis

My best guess is **Scenario B** - `hand.has(card)` is returning false due to:
- Object reference mismatch between test-created card and hand array
- Possible GdUnit/auto_free() interaction with array membership checking
- Something about how Player.initialize() or GameState.initialize_game() affects the hand array

The debug output will confirm this!

---

## If You Want to Test Just One

To run only test_turn_1_play_power:
```bash
# In Godot test runner, you can filter to just this test
# Or comment out other tests temporarily
```

This will make the output cleaner and easier to analyze.

---

## Why This Approach

Rather than guessing, we're **letting the code tell us** what's wrong. The debug output will definitively show:
- Which check is failing
- What the actual values are
- Where the logic is breaking down

Then we can fix it with confidence!
