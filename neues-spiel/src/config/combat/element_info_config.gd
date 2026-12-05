class_name ElementInfoConfig
extends Resource
## Die Texte der Elemente und Zustände im Regeln-Fenster und in der Enzyklopädie (PRD Elemente und
## Zustände 9, Regel 12): die Seite „Elemente und Zustände“, Schwäche und Resistenz auf den Karten
## der Gegner, der Elite-Faktor und der Zuschlag je Dungeon-Stufe. Nur Text; die Zahlen setzt
## `ElementInfoBuilder` aus `StatusEffectConfig`, `EnemyScalingConfig` und `EliteMultipliers` ein.
## Die Vorlagen haben benannte Platzhalter in geschweiften Klammern; `validate()` prüft, dass jeder
## da ist.

@export_group("Elemente")
## Überschrift des Abschnitts über die Elemente.
@export var elements_heading: String = "Elemente"
## Was ein Element ist, über den drei Elementen.
@export_multiline var elements_intro_text: String = (
	"Jeder Treffer hat ein Element: Feuer, Frost oder Blitz. Es bestimmt, welchen Zustand er "
	+ "auflegt und ob eine Schwäche oder Resistenz des Gegners greift. Der Kettenblitz macht "
	+ "Blitzschaden, die Frostlanze Frostschaden, alle anderen Zauber und Fähigkeiten "
	+ "Feuerschaden; "
	+ "Wechsel-Runen im Stab machen deinen Zauber zu Frost oder Blitz. "
	+ "Aufprall-Treffer haben kein Element."
)
## Eine Zeile je Element; Platzhalter `{name}` und `{description}`.
@export var element_line_format: String = "{name}: {description}"

@export_group("Schwächen und Resistenzen")
## Überschrift des Abschnitts über Schwächen und Resistenzen.
@export var resistances_heading: String = "Schwächen und Resistenzen"
## Die Regel; ohne Platzhalter.
@export_multiline var resistances_rule_text: String = (
	"Gegner haben Schwächen und Resistenzen gegen Elemente. Eine Resistenz von 25 % heißt: Der "
	+ "Gegner nimmt 25 % weniger Schaden von diesem Element; eine Schwäche von 25 % heißt 25 % mehr. "
	+ "Welche ein Gegner hat, steht auf seiner Karte (Seite „Gegner“). Bosse haben weder Schwäche "
	+ "noch Resistenz."
)
## Stufe, Elite und Obergrenze; Platzhalter `{start_tier}`, `{per_tier}` (Prozentpunkte je Stufe),
## `{elite_factor}` und `{cap}` (Prozent).
@export_multiline var resistances_growth_format: String = (
	"Ab Dungeon-Stufe {start_tier} steigt jede Resistenz um {per_tier} Prozentpunkte je Stufe. "
	+ "Elite-Gegner haben die {elite_factor}-fache Resistenz. Zusammen höchstens {cap} %. "
	+ "Schwächen wachsen nicht mit."
)
## Wie man Schwäche und Resistenz an der Schadenszahl erkennt; die Zeichen müssen die der
## `DamageNumberConfig` sein (`weakness_marker`, `resistance_marker`, Test).
@export var resistances_marker_text: String = (
	"Schadenszahlen zeigen es: ▲ vor der Zahl = Schwäche getroffen, ▼ und gedämpfte Farbe = "
	+ "Resistenz."
)
## Die Reihenfolge der Faktoren eines Treffers in einem Satz; ohne Platzhalter.
@export_multiline var factor_order_text: String = (
	"Reihenfolge: Schaden × Verwundbarkeit × Versengen × Brennpunkt × Element × Schock-Zuschlag "
	+ "(nur bei Krits). Brand-Takte rechnen mit dem Schaden danach und bekommen den Elementfaktor "
	+ "kein zweites Mal."
)

@export_group("Zustände")
## Überschrift des Brands.
@export var burn_heading: String = "Brand (Feuer)"
## Die Regel des Brands; Platzhalter `{seconds}`, `{percent}` (des Treffers je Sekunde) und
## `{tick}` (Sekunden je Takt).
@export_multiline var burn_format: String = (
	"Jeder Feuer-Treffer setzt den Gegner {seconds} s in Brand: Er nimmt jede Sekunde {percent} % "
	+ "des Treffers als Schaden, alle {tick} s ein Takt. Ein neuer Treffer frischt die Zeit auf; "
	+ "es gilt der stärkere Brand, er stapelt nicht."
)
## Was den Brand verstärkt; ohne Platzhalter.
@export_multiline var burn_talents_text: String = (
	"Die Feuerball-Talente „Brand“ und „Lauffeuer“ verstärken nur den Brand deiner Feuerbälle: "
	+ "Er wird stärker und springt beim Tod auf Nachbarn über."
)
## Überschrift von Unterkühlung und Einfrieren.
@export var chill_heading: String = "Unterkühlung und Einfrieren (Frost)"
## Die Regel der Kälte; Platzhalter `{life_percent}` (so viel Leben als Frostschaden füllt sie),
## `{slow}` (Prozent bei voller Kälte), `{delay}` (Sekunden) und `{decay}` (Sekunden, bis volle
## Kälte ganz gesunken ist).
@export_multiline var chill_format: String = (
	"Frost-Treffer füllen die Kälte des Gegners: {life_percent} % seines Lebens als Frostschaden "
	+ "füllen sie ganz, viele schwache Treffer zählen so viel wie ein starker. Unterkühlt ist er bis "
	+ "zu {slow} % langsamer, je kälter, desto mehr; mit Gegenwind gilt die stärkere Verlangsamung. "
	+ "Nach {delay} s ohne Frost-Treffer sinkt die Kälte, volle in {decay} s."
)
## Die Regel des Einfrierens; Platzhalter `{seconds}`, `{elite_seconds}` und `{immunity}`.
@export_multiline var freeze_format: String = (
	"Ist die Kälte voll, friert er {seconds} s ein (Elite {elite_seconds} s): Er bewegt sich nicht "
	+ "und greift nicht an. Danach nimmt er {immunity} s lang keine Kälte an; so lässt sich kein "
	+ "Gegner dauerhaft einfrieren."
)
## Überschrift des Schocks.
@export var shock_heading: String = "Schock (Blitz)"
## Die Regel des Schocks; Platzhalter `{seconds}` und `{percent}`.
@export_multiline var shock_format: String = (
	"Blitz-Treffer schocken den Gegner {seconds} s lang. Kritische Treffer jedes Elements auf einen "
	+ "geschockten Gegner machen {percent} % mehr Schaden; der Treffer, der den Schock auflegt, "
	+ "noch nicht. Treffer ohne Krit haben nichts davon."
)
## Was alle Zustände verstärkt; ohne Platzhalter.
@export_multiline var status_power_text: String = (
	"Zustandsstärke (Rahmen-Typ „Nachwirkung“, Wechsel-Runen ab Stufe 2) verstärkt den "
	+ "Brand-Schaden, die Kälte je Treffer, die Frostleiste und den Schock-Zuschlag, im Moment des "
	+ "Auflegens. Brand-Takte zeigen nur eine Zahl pro Sekunde."
)

@export_group("Gegen Bosse")
## Überschrift des Abschnitts gegen Bosse.
@export var boss_heading: String = "Zustände gegen Bosse"
## Was gegen Bosse wirkt; ohne Platzhalter.
@export_multiline var boss_burn_shock_text: String = (
	"Brand und Schock wirken auch gegen Bosse und ihre Diener, " + "mit denselben Zahlen."
)
## Die Frostleiste; Platzhalter `{life_percent}`, `{seconds}`, `{percent}` und `{lock}`.
@export_multiline var boss_frost_format: String = (
	"Frost verlangsamt Bosse nicht und friert sie nicht ein. Stattdessen füllt sich unter der "
	+ "Lebensleiste eine Frostleiste (rund {life_percent} % seines Lebens als Frostschaden füllen "
	+ "sie). Ist sie voll, ist der Boss {seconds} s lang spröde und nimmt {percent} % mehr Schaden "
	+ "aus allen Quellen; danach bleibt die Leiste {lock} s gesperrt."
)

@export_group("Gegner, Elite und Stufen")
## Zeile auf der Karte eines Gegners je Schwäche; Platzhalter `{element}` und `{percent}`.
@export var enemy_weakness_format: String = "Schwäche gegen {element}: {percent} % mehr Schaden"
## Zeile auf der Karte eines Gegners je Resistenz (auf dieser Stufe); Platzhalter `{element}` und
## `{percent}`.
@export
var enemy_resistance_format: String = "Resistenz gegen {element}: {percent} % weniger Schaden"
## Zeile auf der Karte eines Gegners ohne Schwäche und Resistenz.
@export var enemy_neutral_text: String = "Keine Schwäche, keine Resistenz"
## Zeile auf der Seite „Elite-Gegner“; Platzhalter `{factor}` und `{cap}`.
@export var elite_resistance_format: String = (
	"Resistenzen: {factor}-fach (Schwächen bleiben), " + "höchstens {cap} %"
)
## Zeile auf der Seite „Stärke und Stufen“; Platzhalter `{start_tier}`, `{per_tier}` und `{cap}`.
@export var ladder_resistance_format: String = (
	"Ab Dungeon-Stufe {start_tier} steigt jede Resistenz der Gegner um {per_tier} Prozentpunkte je "
	+ "Stufe, höchstens auf {cap} %."
)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"elements_heading": PackedStringArray(),
		"elements_intro_text": PackedStringArray(),
		"element_line_format": PackedStringArray(["name", "description"]),
		"resistances_heading": PackedStringArray(),
		"resistances_rule_text": PackedStringArray(),
		"resistances_growth_format":
		PackedStringArray(["start_tier", "per_tier", "elite_factor", "cap"]),
		"resistances_marker_text": PackedStringArray(),
		"factor_order_text": PackedStringArray(),
		"burn_heading": PackedStringArray(),
		"burn_format": PackedStringArray(["seconds", "percent", "tick"]),
		"burn_talents_text": PackedStringArray(),
		"chill_heading": PackedStringArray(),
		"chill_format": PackedStringArray(["life_percent", "slow", "delay", "decay"]),
		"freeze_format": PackedStringArray(["seconds", "elite_seconds", "immunity"]),
		"shock_heading": PackedStringArray(),
		"shock_format": PackedStringArray(["seconds", "percent"]),
		"status_power_text": PackedStringArray(),
		"boss_heading": PackedStringArray(),
		"boss_burn_shock_text": PackedStringArray(),
		"boss_frost_format": PackedStringArray(["life_percent", "seconds", "percent", "lock"]),
		"enemy_weakness_format": PackedStringArray(["element", "percent"]),
		"enemy_resistance_format": PackedStringArray(["element", "percent"]),
		"enemy_neutral_text": PackedStringArray(),
		"elite_resistance_format": PackedStringArray(["factor", "cap"]),
		"ladder_resistance_format": PackedStringArray(["start_tier", "per_tier", "cap"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	return problems
