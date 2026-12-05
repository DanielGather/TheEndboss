class_name CountText
extends RefCounted
## Wählt die Vorlage, die grammatisch zur Zahl passt (Wunsch von Daniel, 05.12.2026: „alles immer
## sauber darstellen“): genau 1 nimmt die Einzahl („1 Relikt, das verloren geht“), jede andere Zahl
## die Mehrzahl („0 Relikte“, „2 Relikte“, „1,5 Punkte“). Immer ganze Vorlagen statt Endungen wie
## „Relikt(e)“, weil im Deutschen auch Adjektive und Verben an der Zahl hängen.


## Die Vorlage für `count`, vor dem Formatieren gewählt.
static func pick(count: float, one: String, many: String) -> String:
	return one if is_equal_approx(count, 1.0) else many
