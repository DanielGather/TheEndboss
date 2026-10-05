extends GutTest

# Portiert aus cooldown.utils.test.ts (TheIdle), 3 Tests in der Reihenfolge der Referenz. Erwartet
# wird von Hand gerechnet: 5 s sind 5000 ms, mal (1 - Verringerung).
#
# Der Deckel der Verringerung (40 %) steht nicht hier, sondern in der `CharacterConfig`
# (`cooldown_reduction.max_value`); die Funktion rechnet mit dem Wert, den sie bekommt (die
# Referenz: "hier keine zweite Begrenzung").


func test_it_returns_the_base_cooldown_in_ms_when_there_is_no_reduction() -> void:
	assert_eq(Cooldown.calculate_cooldown_ms(5.0, 0.0), 5000.0)


func test_it_reduces_the_cooldown_proportionally_to_the_cooldown_reduction() -> void:
	assert_eq(Cooldown.calculate_cooldown_ms(5.0, 0.2), 4000.0)


func test_it_applies_the_given_reduction_including_the_40_percent_character_cap() -> void:
	assert_eq(Cooldown.calculate_cooldown_ms(5.0, 0.4), 3000.0)
