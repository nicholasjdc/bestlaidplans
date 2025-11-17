# AbilityLibrary.gd - Factory for creating card abilities
extends Node
class_name AbilityLibrary

# Common ability templates

static func create_damage_ability(amount: int, target_type: int = Ability.TargetType.SINGLE_ASSET) -> Ability:
	"""Create a damage-dealing ability"""
	var ability = Ability.new()
	ability.ability_name = "Deal Damage"
	ability.ability_text = "Deal %d damage" % amount
	ability.target_type = target_type
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		# Check for amplify bonus
		var total_damage = amount + ab.effect_params.get("amplify_bonus", 0)
		for target in ab.targets:
			if target:
				target.take_damage(total_damage, ab.source_card)
				print("Dealt %d damage (base: %d, amplify: %d)" % [total_damage, amount, ab.effect_params.get("amplify_bonus", 0)])
	return ability

static func create_channel_ability(amount: int) -> Ability:
	"""Create a Channel ability (temporary power)"""
	var ability = Ability.new()
	ability.ability_name = "Channel"
	ability.ability_text = "Channel %d" % amount
	ability.trigger_type = Ability.TriggerType.ACTIVATED
	ability.speed = Card.Speed.FAST
	ability.has_blitz = true
	ability.requires_tap = true
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			ab.controller.channel_power(amount)
	return ability

static func create_amplify_ability(amount: int) -> Ability:
	"""Create an Amplify ability"""
	var ability = Ability.new()
	ability.ability_name = "Amplify"
	ability.ability_text = "Amplify next spell by %d" % amount
	ability.trigger_type = Ability.TriggerType.ACTIVATED
	ability.speed = Card.Speed.FAST
	ability.has_blitz = true
	ability.requires_tap = true
	ability.effect = func(ab: Ability):
		# Set a flag on the player for next spell
		if ab.controller:
			ab.controller.pending_amplify = ab.controller.get("pending_amplify") + amount
	return ability

static func create_heal_ability(amount: int, target_type: int = Ability.TargetType.SELF) -> Ability:
	"""Create a healing ability"""
	var ability = Ability.new()
	ability.ability_name = "Heal"
	ability.ability_text = "Heal %d" % amount
	ability.target_type = target_type
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target:
				target.heal(amount)
	return ability

static func create_draw_ability(count: int) -> Ability:
	"""Create a card draw ability"""
	var ability = Ability.new()
	ability.ability_name = "Draw Cards"
	ability.ability_text = "Draw %d cards" % count
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			for i in range(count):
				ab.controller.draw_card()
	return ability

static func create_fetch_ability(faction: int) -> Ability:
	"""Create a Fetch ability (add power source to hand)"""
	var ability = Ability.new()
	ability.ability_name = "Fetch"
	ability.ability_text = "Add a power source to hand"
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			ab.controller.fetch_power_source(faction)
	return ability

static func create_stat_boost_ability(power_boost: int, durability_boost: int, permanent: bool = false) -> Ability:
	"""Create a stat modification ability"""
	var ability = Ability.new()
	ability.ability_name = "Stat Boost"
	ability.ability_text = "Target gets +%d/+%d" % [power_boost, durability_boost]
	if not permanent:
		ability.ability_text += " this turn"
	ability.target_type = Ability.TargetType.SINGLE_ASSET
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target and target.card_type == Card.CardType.ASSET:
				if permanent:
					target.power += power_boost
					target.durability += durability_boost
					target.current_health += durability_boost
				else:
					target.temporary_power_boost += power_boost
					target.temporary_durability_boost += durability_boost
	return ability

static func create_set_stats_ability(power_value: int, durability_value: int) -> Ability:
	"""Create ability that sets stats to exact values (like Burst making 4/4)"""
	var ability = Ability.new()
	ability.ability_name = "Set Stats"
	ability.ability_text = "Target becomes %d/%d this turn" % [power_value, durability_value]
	ability.target_type = Ability.TargetType.SINGLE_ASSET
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target and target.card_type == Card.CardType.ASSET:
				# Calculate boost needed to reach target values
				var power_diff = power_value - target.power
				var dur_diff = durability_value - target.durability
				target.temporary_power_boost = power_diff
				target.temporary_durability_boost = dur_diff
	return ability

static func create_tap_ability() -> Ability:
	"""Create a tap target ability"""
	var ability = Ability.new()
	ability.ability_name = "Tap"
	ability.ability_text = "Tap target asset"
	ability.target_type = Ability.TargetType.SINGLE_ASSET
	ability.target_count = 1
	ability.target_filter = func(card): return not card.is_tapped
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target:
				target.tap()
	return ability

static func create_untap_ability() -> Ability:
	"""Create an untap target ability"""
	var ability = Ability.new()
	ability.ability_name = "Untap"
	ability.ability_text = "Untap target asset"
	ability.target_type = Ability.TargetType.SINGLE_ASSET
	ability.target_count = 1
	ability.target_filter = func(card): return card.is_tapped
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target:
				target.untap()
	return ability

static func create_destroy_ability(target_type: int = Ability.TargetType.SINGLE_ASSET) -> Ability:
	"""Create a destroy target ability"""
	var ability = Ability.new()
	ability.ability_name = "Destroy"
	ability.ability_text = "Destroy target"
	ability.target_type = target_type
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target:
				target.die()
	return ability

static func create_capture_ability() -> Ability:
	"""Create a Capture ability"""
	var ability = Ability.new()
	ability.ability_name = "Capture"
	ability.ability_text = "Capture target card"
	ability.target_type = Ability.TargetType.SINGLE_ASSET
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target and ab.source_card:
				ab.source_card.capture_card(target)
				if ab.controller:
					ab.controller.capture_card(target, ab.source_card)
	return ability

static func create_predict_ability(count: int) -> Ability:
	"""Create a Predict ability"""
	var ability = Ability.new()
	ability.ability_name = "Predict"
	ability.ability_text = "Predict %d" % count
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			var cards = ab.controller.predict(count)
			# In a real implementation, show UI for player to reorder
			# For now, just return the cards
			return cards
	return ability

static func create_reveal_ability(count: int) -> Ability:
	"""Create a Reveal ability"""
	var ability = Ability.new()
	ability.ability_name = "Reveal"
	ability.ability_text = "Reveal %d cards from opponent's hand" % count
	ability.target_type = Ability.TargetType.SINGLE_PLAYER
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		# Target should be opponent player
		var opponent = ab.targets[0] if ab.targets.size() > 0 else null
		if opponent:
			return opponent.reveal_hand(count)
	return ability

static func create_keyword_grant_ability(keyword: String, target_type: int = Ability.TargetType.SELF) -> Ability:
	"""Grant a keyword to target"""
	var ability = Ability.new()
	ability.ability_name = "Grant " + keyword
	ability.ability_text = "Target gains " + keyword
	ability.target_type = target_type
	ability.target_count = 1
	ability.effect = func(ab: Ability):
		for target in ab.targets:
			if target and not keyword in target.keywords:
				target.keywords.append(keyword)
				# Update keyword flags
				match keyword.to_lower():
					"spillover":
						target.has_spillover = true
					"hunter":
						target.has_hunter = true
					"warded":
						target.has_warded = true
					"evasive":
						target.has_evasive = true
					"venomous":
						target.has_venomous = true
	return ability

static func create_create_token_ability(token_power: int, token_durability: int, count: int = 1) -> Ability:
	"""Create token creatures"""
	var ability = Ability.new()
	ability.ability_name = "Create Token"
	ability.ability_text = "Create %d %d/%d token(s)" % [count, token_power, token_durability]
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			for i in range(count):
				var token = Card.new()
				token.card_name = "Token"
				token.card_type = Card.CardType.ASSET
				token.power = token_power
				token.durability = token_durability
				token.current_health = token_durability
				token.owner_player = ab.controller
				token.current_zone = "battlefield"
				ab.controller.battlefield.append(token)
	return ability

static func create_sacrifice_for_effect_ability(effect_callback: Callable) -> Ability:
	"""Create a sacrifice ability with custom effect"""
	var ability = Ability.new()
	ability.ability_name = "Sacrifice"
	ability.ability_text = "Sacrifice for effect"
	ability.requires_sacrifice = true
	ability.sacrifice_type = "self"
	ability.target_type = Ability.TargetType.NONE
	ability.effect = effect_callback
	return ability

static func create_fight_ability() -> Ability:
	"""Two creatures fight (Pit Fight)"""
	var ability = Ability.new()
	ability.ability_name = "Fight"
	ability.ability_text = "Two assets deal their power to each other"
	ability.target_type = Ability.TargetType.MULTIPLE_ASSETS
	ability.target_count = 2
	ability.effect = func(ab: Ability):
		if ab.targets.size() >= 2:
			var creature1 = ab.targets[0]
			var creature2 = ab.targets[1]
			if creature1 and creature2:
				var dmg1 = creature1.get_total_power()
				var dmg2 = creature2.get_total_power()
				creature1.take_damage(dmg2, creature2)
				creature2.take_damage(dmg1, creature1)
	return ability

static func create_conditional_ability(condition: Callable, effect: Callable, condition_text: String = "") -> Ability:
	"""Create an ability that only works if condition is met"""
	var ability = Ability.new()
	ability.ability_name = "Conditional"
	ability.ability_text = condition_text
	ability.effect = func(ab: Ability):
		if condition.call(ab):
			return effect.call(ab)
	return ability

# === COMPOSITE ABILITIES ===

static func create_shot_caller_ability() -> Ability:
	"""Shot Caller: Tap Fast Blitz - Amplify next spell by 1"""
	var ability = create_amplify_ability(1)
	ability.ability_name = "Shot Caller Ability"
	return ability

static func create_power_junkie_ability() -> Ability:
	"""Power Junkie: Tap Fast Blitz - Channel 1"""
	return create_channel_ability(1)

static func create_schemer_ability() -> Ability:
	"""Schemer: Fast Blitz tap - heal your front plan 1"""
	var ability = Ability.new()
	ability.ability_name = "Schemer Ability"
	ability.ability_text = "Heal your front plan 1"
	ability.trigger_type = Ability.TriggerType.ACTIVATED
	ability.speed = Card.Speed.FAST
	ability.has_blitz = true
	ability.requires_tap = true
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			var front_plan = ab.controller.get_front_plan()
			if front_plan:
				front_plan.heal(1)
	return ability

static func create_bounty_hunter_ability() -> Ability:
	"""Bounty Hunter: Get a Free 'Bounty' Card"""
	var ability = Ability.new()
	ability.ability_name = "Bounty Hunter Ability"
	ability.ability_text = "Get a free Bounty card in your hand"
	ability.trigger_type = Ability.TriggerType.ON_PLAY
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			# Create a Bounty spell card and add to hand
			# This would reference CardDatabase to create the actual card
			print("Adding Bounty card to hand")
	return ability

static func create_master_tactician_attack_ability() -> Ability:
	"""Master Tactician: Attack - Channel 3"""
	var ability = Ability.new()
	ability.ability_name = "Tactician Channel"
	ability.ability_text = "Channel 3"
	ability.trigger_type = Ability.TriggerType.ON_ATTACK
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			ab.controller.channel_power(3)
	return ability

static func create_vision_seeker_ability() -> Ability:
	"""Vision Seeker: Get +2/+0 when a spell or ability resolves"""
	var ability = Ability.new()
	ability.ability_name = "Power on Resolution"
	ability.ability_text = "Get +2/+0 when a spell or ability resolves"
	ability.trigger_type = Ability.TriggerType.ON_RESOLUTION
	ability.target_type = Ability.TargetType.SELF
	ability.effect = func(ab: Ability):
		if ab.source_card:
			ab.source_card.temporary_power_boost += 2
			print(ab.source_card.card_name, " gains +2/+0 (now ", ab.source_card.get_total_power(), "/", ab.source_card.current_health, ")")
	return ability

static func create_growth_tender_tap_ability() -> Ability:
	"""Growth Tender: Tap Fast Blitz - Channel 1"""
	return create_channel_ability(1)

static func create_growth_tender_attack_ability() -> Ability:
	"""Growth Tender: When I attack sacrifice a power"""
	var ability = Ability.new()
	ability.ability_name = "Sacrifice on Attack"
	ability.ability_text = "When I attack sacrifice a power"
	ability.trigger_type = Ability.TriggerType.ON_ATTACK
	ability.target_type = Ability.TargetType.NONE
	ability.effect = func(ab: Ability):
		if ab.controller:
			ab.controller.sacrifice_power(1)
			print("Growth Tender: Sacrificed 1 power")
	return ability
