# Integration Test Review - Alignment with Game Rules

## Summary
Review of test_integration.gd to verify tests match actual game rules from rules.txt and sample_game.txt.

---

## Test-by-Test Analysis

### ✅ test_turn_1_play_power (CORRECT)
**What it tests**: Playing a card as a power source
**Expected**: Gains 1 max power, 1 current power, 1 Hand influence, can't play power again
**Alignment**: ✓ Matches rules.txt lines 30-31 (one power per turn)

---

### ✅ test_turn_1_play_power_junkie (CORRECT)
**What it tests**: Playing Power Junkie enters battlefield immediately
**Expected**: Battlefield size 1, card name is "Power Junkie"
**Alignment**: ✓ Power Junkie has "blitz" keyword (CardDatabase:154), should resolve immediately
**Note**: According to rules.txt line 46, Blitz resolves immediately ✓

---

### ✅ test_tap_power_junkie (CORRECT)
**What it tests**: Tapping Power Junkie to channel 1 power
**Expected**: Current power +1, Power Junkie tapped
**Alignment**: ✓ Matches rules.txt line 265-269 (Power Junkie: Tap Fast Blitz - Channel 1)

---

### ✅ test_growth_tender_slow_card (CORRECT)
**What it tests**: Playing slow card removes attack token
**Expected**: Attack token becomes false after playing
**Alignment**: ✓ Matches rules.txt line 32 ("playing a slow card makes you lose the attack token")
**Note**: Growth Tender is Slow speed per CardDatabase:165

---

### ✅ test_glare_spell (CORRECT)
**What it tests**: Glare deals 2 damage
**Expected**: Target goes from 2 health to 0
**Alignment**: ✓ Matches rules.txt line 160-164 (Glare: Deal 2 to target)

---

### ✅ test_amplify_then_glare (CORRECT)
**What it tests**: Amplify increases next spell damage
**Expected**: Amplify sets pending_amplify to 2, Glare deals 2+2=4 damage
**Alignment**: ✓ Matches rules.txt lines 50-51 (Amplify mechanic)
**Note**: Test correctly checks target at 2 health (6-4=2) ✓

---

### ⚠️ test_vision_seeker_resolution (NEEDS VERIFICATION)
**What it tests**: Vision Seeker gets +2/+0 when spell resolves
**Expected**: Power goes from 0 to 2 after resolving a spell
**Alignment**: ✓ Matches rules.txt line 133-135 (Vision Seeker: Get +2/+0 when spell/ability resolves)
**Potential Issue**: Test resolves an empty spell with no abilities. Need to verify trigger_on_resolution_abilities() is called.

---

### ✅ test_master_tactician_attack (CORRECT)
**What it tests**: Master Tactician channels 3 on attack
**Expected**: Current power goes from 0 to 3
**Alignment**: ✓ Matches rules.txt line 136-141 (Master Tactician: Attack - Channel 3)

---

### ✅ test_growth_tender_attack_sacrifice (CORRECT)
**What it tests**: Growth Tender sacrifices power when attacking
**Expected**: Max power 3→2, power sources 3→2
**Alignment**: ✓ Matches rules.txt line 271-280 (Growth Tender: When I attack sacrifice a power)

---

### ✅ test_burst_spell (CORRECT)
**What it tests**: Burst makes target 4/4
**Expected**: 2/3 creature becomes 4/4
**Alignment**: ✓ Matches rules.txt line 319-325 (Burst: Target creature is 4/4 this turn)

---

### ❌ test_pit_fight (INCORRECT EXPECTATION)
**What it tests**: Pit Fight makes two creatures damage each other
**Expected**: Creature1 (3 power, 5 health) at 3 health, Creature2 (2 power, 4 health) at 2 health
**ACTUAL CORRECT RESULT**: Creature1 takes 2 damage (5-2=3) ✓, Creature2 takes 3 damage (4-3=**1**)
**Problem**: Line 281 expects creature2 at 2 health, should be 1 health
**Alignment**: Rules.txt line 314-318 says "Two Assets deal their power to each other"
**Fix Needed**: Change line 281 from `.is_equal(2)` to `.is_equal(1)`

---

### ✅ test_vision_seeker_multiple_resolutions (CORRECT)
**What it tests**: Vision Seeker triggers multiple times
**Expected**: 0 → 2 → 4 → 6 power after 3 spell resolutions
**Alignment**: ✓ Each resolution should trigger the ability once

---

### ✅ test_attack_stack_interaction (CORRECT)
**What it tests**: Attack goes on stack and changes phase to COMBAT
**Expected**: Stack size 1, phase is COMBAT
**Alignment**: ✓ Matches rules.txt line 42 (Attacking begins the stack)

---

### ✅ test_plan_damage (CORRECT)
**What it tests**: Plans take damage
**Expected**: Plan goes from 12 to 11 health
**Alignment**: ✓ Basic damage mechanics

---

### ⚠️ test_complete_turn_cycle (QUESTIONABLE DESIGN)
**What it tests**: Turn advancement
**Expected**: Player switches, turn number increments
**Alignment**: Conceptually correct but...
**Issue**: Test manually calls `advance_phase()` which doesn't match real game flow. In actual play, passing priority with empty stack should advance automatically via `pass_priority()` logic.
**Recommendation**: Refactor to match actual game flow or clarify it's testing the phase system directly.

---

### ✅ test_resource_management (CORRECT)
**What it tests**: Power refreshes on new turn
**Expected**: Spent power returns to max
**Alignment**: ✓ Matches rules.txt line 30 (Power is refreshed every turn)

---

### ✅ test_shot_caller_amplify (CORRECT)
**What it tests**: Shot Caller amplifies by 1
**Expected**: pending_amplify goes from 0 to 1
**Alignment**: ✓ Matches rules.txt line 126-130 (Shot Caller: Tap Fast Blitz - Amplify next spell by 1)

---

### ✅ test_on_play_trigger (CORRECT)
**What it tests**: ON_PLAY abilities trigger when card enters battlefield
**Expected**: Trigger flag becomes true
**Alignment**: ✓ Matches ability trigger system design

---

### ✅ test_create_power_source (CORRECT)
**What it tests**: Power source creation
**Expected**: Correct type, faction, name
**Alignment**: ✓ Basic utility function test

---

## Issues Found

### CRITICAL ISSUES
1. **test_pit_fight line 281**: Wrong expectation - creature2 should be at 1 health, not 2

### WARNINGS
1. **test_vision_seeker_resolution**: May fail if trigger_on_resolution_abilities() isn't called for empty spells
2. **test_complete_turn_cycle**: Doesn't follow actual game flow (manually calls advance_phase)

### ALIGNMENT WITH SAMPLE_GAME.TXT
Comparing to sample_game.txt (Turn 1):
- P1 plays power ✓ (test_turn_1_play_power covers this)
- P2 plays Power Junkie ✓ (test_turn_1_play_power_junkie covers this)
- Bounty card interaction - NOT tested
- Turn flow with priority passing - Partially tested

**Missing Test Coverage from sample_game.txt:**
- Bounty mechanic (rules.txt line 570-574)
- Draw from Bounty trigger
- Complex priority passing scenarios
- Stack resolution with multiple items
- Blocking mechanics (only attack tested, not blocking)

---

## Recommendations

### Fixes Needed
1. ✅ Fix test_pit_fight line 281: Change expected health from 2 to 1
2. ⚠️ Verify test_vision_seeker_resolution actually triggers ON_RESOLUTION
3. ⚠️ Consider refactoring test_complete_turn_cycle to use actual game flow

### Additional Tests Recommended
1. Blocking mechanics (declare_blockers)
2. Bounty mechanic from sample game
3. Multiple items on stack resolving in LIFO order
4. Spillover damage
5. Hidden/reveal mechanics
6. Ward negating effects
7. Complete turn cycle with both players taking actions

### Test Design Notes
- Most tests correctly isolate specific mechanics ✓
- Good coverage of basic card abilities ✓
- Could use more complex interaction tests (stack, priority, blocking)
- Some tests bypass normal game flow (calling resolve_spell directly instead of through stack)

---

## Conclusion

**Overall Assessment**: Tests are **mostly well-aligned** with game rules, with one critical bug in test_pit_fight.

**Pass/Fail Predictions Based on Rules:**
- ✅ 17 tests should pass if implementation is correct
- ❌ 1 test has wrong expectations (test_pit_fight)
- ⚠️ 2 tests may have issues depending on implementation details

The tests generally follow the spirit of the game rules but sometimes take shortcuts (like calling resolve_spell directly) that bypass the full game flow (stack, priority, etc.). This is acceptable for unit testing but means they're not fully integration tests of the complete game flow.
