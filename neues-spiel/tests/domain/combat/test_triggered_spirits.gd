extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.2, Etappe 10): Ein ausgelöster Glutgeist lebt eine feste
# Zeit; höchstens zwei zusätzliche zugleich. Ein weiterer Auslöser erneuert den, der als Nächstes
# erlöschen würde.

const LIFETIME_MS: float = 6000.0
const MAX_COUNT: int = 2


func test_a_spirit_lives_its_lifetime_and_then_goes_out() -> void:
	var spirits := TriggeredSpirits.new()

	spirits.add(LIFETIME_MS, MAX_COUNT)
	spirits.advance(LIFETIME_MS - 1.0)
	assert_eq(spirits.get_count(), 1)

	spirits.advance(1.0)
	assert_eq(spirits.get_count(), 0)


func test_at_most_two_spirits_and_a_third_trigger_renews_the_oldest() -> void:
	var spirits := TriggeredSpirits.new()

	spirits.add(LIFETIME_MS, MAX_COUNT)
	spirits.advance(4000.0)
	spirits.add(LIFETIME_MS, MAX_COUNT)
	spirits.advance(1000.0)
	spirits.add(LIFETIME_MS, MAX_COUNT)
	assert_eq(spirits.get_count(), 2)

	# Der erste wäre nach 6000 ms erloschen; erneuert lebt er weiter, bis der zweite erlischt.
	spirits.advance(1500.0)
	assert_eq(spirits.get_count(), 2)
	spirits.advance(3500.0)
	assert_eq(spirits.get_count(), 1, "der zweite erlischt 6000 ms nach seinem Auslöser")
	spirits.advance(1000.0)
	assert_eq(spirits.get_count(), 0)


func test_without_room_nothing_is_added() -> void:
	var spirits := TriggeredSpirits.new()

	spirits.add(LIFETIME_MS, 0)

	assert_eq(spirits.get_count(), 0)
