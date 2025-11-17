# Playtest Setup Guide

## What's Been Created

You now have everything needed to playtest your game immediately:

### 1. Random Card Generator ✅
**File**: `scripts/RandomCardGenerator.gd`
- Generates 50 random cards with varied stats, types, and abilities
- Mix of Assets (50%), Spells (30%), Plans (20%)
- Random keywords: Blitz, Quick Strike, Evasive, Warded, Hunter
- Random abilities: Tap for power, ON_PLAY effects, damage, buffs

### 2. Enhanced Card Database ✅
**File**: `scripts/CardDatabase.gd`
**New Methods**:
- `generate_random_cards(count)` - Generate random cards
- `create_random_deck(size)` - Create random deck for playtesting
- `add_custom_card(data)` - Add generated cards

### 3. Playtest Controller ✅
**File**: `scripts/PlaytestController.gd`
- Manages full game setup
- Handles player actions
- **Simple AI opponent** that:
  - Plays power each turn
  - Plays creatures when it has resources
  - Attacks with all creatures
  - Ends turn

### 4. Console UI ✅
**File**: `scripts/ConsolePlaytest.gd`
- Console-based interface for immediate testing
- No UI building required
- Commands:
  - `H` - Show hand
  - `B` - Show battlefield
  - `S` - Show game state
  - `P [index]` - Play card as power
  - `C [index]` - Play card
  - `A [indices]` - Attack
  - `E` - End turn
  - `Q` - Quit

### 5. Tests ✅
**File**: `test/test_random_cards.gd`
- Verifies random card generation works
- Tests deck creation
- Checks for card variety

---

## Quick Start (5 Minutes)

### Option 1: Console Playtest (Fastest)

1. **Create a new scene in Godot**:
   - Scene → New Scene
   - Add Node as root
   - Rename to "ConsolePlaytest"

2. **Attach the script**:
   - Select the root node
   - Click "Attach Script"
   - Choose "Load" and select `scripts/ConsolePlaytest.gd`

3. **Set as main scene**:
   - Project → Project Settings → Application → Run → Main Scene
   - Select your new scene

4. **Run the game** (F5):
   - Game will auto-start with random cards
   - AI opponent plays automatically
   - Follow console prompts to play

### Option 2: Test the Random Cards First

1. **Run the tests**:
   ```bash
   # This will verify random card generation works
   # Run: test/test_random_cards.gd
   ```

2. **Check console output**:
   - Should see "Generated X random cards!"
   - Should create 40-card decks successfully

---

## How It Works

### Game Flow

1. **Initialization**:
   - Generates 50 random cards
   - Creates random 40-card decks for both players
   - Gives each player 2 starting plans (12 HP each)
   - Starts the game

2. **Your Turn**:
   - View hand, battlefield, game state
   - Play power (once per turn)
   - Play creatures/spells
   - Attack opponent's plans
   - End turn

3. **AI Turn** (automatic):
   - AI plays power
   - AI plays a creature if possible
   - AI attacks with all creatures
   - AI ends turn

4. **Win Condition**:
   - Destroy all opponent's plans
   - Game auto-detects winner

### Card Types Generated

**Assets (Creatures)**:
- Power: 1-5
- Durability: 1-6
- Cost: Based on stats
- Speed: Fast/Medium/Slow
- Keywords: Blitz, Quick Strike, Evasive, Warded, Hunter
- Abilities: Tap for power, ON_PLAY effects, combat bonuses

**Spells**:
- Cost: 1-4
- Speed: Fast/Medium
- Flux: 1-3
- Effects: Damage, buffs, ramp

**Plans**:
- Durability: 8-15
- Cost: 2-4
- Optional abilities: Power generation, buffs, draw

---

## Example Playtest Session

```
=== YOUR TURN ===

--- GAME STATE ---
Turn 3 | Phase: MAIN

YOU:
  Power: 2/2
  Hand: 5 cards
  Battlefield: 1 creatures
  Plans: 2
	Front: Plan 1 (12 HP)

OPPONENT:
  Power: 2/2
  Hand: 4 cards
  Battlefield: 2 creatures
  Plans: 2
	Front: Plan 1 (10 HP)

--- YOUR HAND ---
  [0] Swift Dragon - Cost: 3 Creature
	  3/4
  [1] Dark Mage - Cost: 2 Creature
	  2/3 [Blitz]
  [2] Blazing Bolt - Cost: 2 Spell
	  Flux: 2

Actions:
  C 1    # Play Dark Mage (has Blitz, enters immediately)
  A 0    # Attack with creature 0
  E      # End turn
```

---

## Next Steps After Playtesting

### Immediate Feedback Questions:
1. **Does the game flow feel right?**
   - Turn structure clear?
   - Priority system working?
   - Combat intuitive?

2. **Are the random cards interesting?**
   - Good variety?
   - Abilities make sense?
   - Want more complexity?

3. **Is the AI challenging enough?**
   - Too easy/hard?
   - Makes sense?
   - Need smarter decisions?

### Based on Playtest Results:

**If game flow feels good** → Build visual UI
**If cards feel bland** → Design actual cards from rules.txt
**If AI too dumb** → Improve AI heuristics
**If you find bugs** → More tests + fixes

---

## Customization

### Change Card Count
Edit `scripts/ConsolePlaytest.gd`:
```gdscript
controller.random_card_count = 100  # Generate 100 cards instead
```

### Disable AI
```gdscript
controller.ai_enabled = false  # Play vs yourself
```

### Change Deck Size
Edit `scripts/PlaytestController.gd`:
```gdscript
var deck1 = card_db.create_random_deck(60)  # 60-card deck
```

### Starting Plans
Edit `scripts/PlaytestController.gd`:
```gdscript
for i in range(3):  # 3 plans instead of 2
	# ...
```

---

## Files Created

### Core Systems:
- `scripts/RandomCardGenerator.gd` (280 lines)
- `scripts/PlaytestController.gd` (290 lines)
- `scripts/ConsolePlaytest.gd` (180 lines)

### Tests:
- `test/test_random_cards.gd` (60 lines)

### Documentation:
- `PLAYTEST_SETUP.md` (this file)

### Modified:
- `scripts/CardDatabase.gd` (added 3 methods)

---

## Expected Output

When you run the console playtest:

```
===================================
BEST LAID PLANS - Console Playtest
===================================

=== Initializing Playtest ===
Generating 50 random cards...
Generated 50 random cards!
Cards in database: 50+
=== Playtest Ready ===
Player 1 deck: 40 cards
Player 2 deck: 40 cards

[GAME] Game is ready!

--- YOUR TURN ---
...
```

---

## Troubleshooting

**No cards generated?**
- Check console for errors
- Verify RandomCardGenerator.gd loaded correctly

**Game crashes on start?**
- Check that all scripts are in `scripts/` folder
- Verify scene has ConsolePlaytest.gd attached

**Can't play cards?**
- Check you have enough power
- Check card speed matches phase
- Use 'S' command to see full state

**AI not playing?**
- Should play automatically after ~0.5s delay
- Check console for "[AI]" messages

---

## Success Criteria

You'll know it's working when:
- ✅ Game starts without errors
- ✅ You can see your hand and battlefield
- ✅ You can play cards and attack
- ✅ AI takes turns automatically
- ✅ Game detects winner when plans destroyed

**Then you're ready to build a proper UI!** 🎮
