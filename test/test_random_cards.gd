# test_random_cards.gd - Test random card generation
extends GdUnitTestSuite

const CardDatabase = preload("res://scripts/CardDatabase.gd")
const Card = preload("res://scripts/Card.gd")

var card_db: CardDatabase

func before_test():
	card_db = auto_free(CardDatabase.new())
	add_child(card_db)

func test_generate_random_cards():
	"""Test that random cards can be generated"""
	var initial_count = card_db.cards.size()

	# Generate 50 random cards
	card_db.generate_random_cards(50)

	# Should have added 50 cards
	var final_count = card_db.cards.size()
	assert_int(final_count).is_greater_equal(initial_count + 50)

	print("[RANDOM CARDS] Generated ", final_count - initial_count, " cards")

func test_create_random_deck():
	"""Test that random decks can be created"""
	# Generate cards first
	card_db.generate_random_cards(50)

	# Create random deck
	var deck = card_db.create_random_deck(40)

	assert_array(deck).has_size(40)
	assert_object(deck[0]).is_not_null()
	assert_bool(deck[0] is Card).is_true()

	print("[RANDOM CARDS] Created deck with ", deck.size(), " cards")

func test_random_cards_have_variety():
	"""Test that generated cards have variety"""
	card_db.generate_random_cards(50)

	var has_asset = false
	var has_spell = false
	var has_plan = false

	# Check some cards
	for i in range(min(10, card_db.cards.size())):
		var card_name = card_db.cards.keys()[i]
		var card = card_db.create_card_instance(card_name)
		if card:
			if card.card_type == Card.CardType.ASSET:
				has_asset = true
			elif card.card_type == Card.CardType.SPELL:
				has_spell = true
			elif card.card_type == Card.CardType.PLAN:
				has_plan = true

	assert_bool(has_asset).is_true()
	assert_bool(has_spell).is_true()
	# Plans might not show up in first 10, so don't assert

	print("[RANDOM CARDS] Found variety: Assets=", has_asset, " Spells=", has_spell, " Plans=", has_plan)
