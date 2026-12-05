extends GutTest

# Neu (Wunsch von Daniel, 05.12.2026: „alles immer sauber darstellen“): Ein Spielertext mit einer
# Zahl passt grammatisch zu ihr. Genau 1 nimmt die Einzahl-Vorlage, jede andere Zahl (0, 2, 1,5)
# die Mehrzahl; immer ganze Vorlagen, weil auch Adjektive und Verben an der Zahl hängen.

const ONE: String = "Trägt {count} Relikt, das verloren geht."
const MANY: String = "Trägt {count} Relikte, die verloren gehen."


func test_exactly_one_picks_the_singular() -> void:
	assert_eq(CountText.pick(1, ONE, MANY), ONE)
	assert_eq(CountText.pick(1.0, ONE, MANY), ONE)


func test_every_other_number_picks_the_plural() -> void:
	for count: float in [0.0, 2.0, 1.5, 0.5, 12.0]:
		assert_eq(CountText.pick(count, ONE, MANY), MANY, str(count))
