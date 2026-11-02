class_name HealingReductionDef
extends Resource
## Eine Heilungsreduktion (`HealingReductionDef` in PRD Fähigkeiten-Upgrades 10.3): Wer sie trägt,
## bekommt für eine Zeit weniger Heilung. "Geisterbrand" ist die erste: Der Strahl des Magiers löst
## sie bei jedem Schadenstreffer aus. Mehrere Quellen derselben Art (`stack_id`) stapeln sich nicht,
## es gilt die stärkste, damit die Heilung nie ganz auf 0 fällt. Reine Config; der Zustand lebt im
## Lauf (`PlayerDebuffs`). Ein späterer Elite-Affix kann dieselbe Resource-Art nutzen.

@export_group("Anzeige")
## Name im HUD und in der Info-Box.
@export var display_name: String = "Geisterbrand"
## Beschreibung für die Info-Box; Platzhalter `{prozent}` (Stärke) und `{dauer}` (Zeit).
@export_multiline var description: String = (
	"Treffer durch den Strahl des Magiers reduzieren {dauer} lang" + " jede Heilung um {prozent}."
)
## Das Zeichen im HUD (die Schrift hat keine Emoji, darum ein Buchstabe oder Symbol der Schrift).
@export var icon_text: String = "G"
## Farbton der Figur und des Rands der Lebensleiste, solange es wirkt.
@export var tint_color: Color = Color("8fd0ff")
## Hinweis beim ersten Treffer eines Laufs über der Figur; Platzhalter `{prozent}`.
@export var hint_format: String = "Geisterbrand: Heilung −{prozent}"
## Wird der Hinweis beim ersten Treffer eines Laufs gezeigt?
@export var show_first_hit_hint: bool = true

@export_group("Wirkung")
## Wie viel weniger Heilung, von 0 bis 1. Beispiel: 0,5 = minus 50 %.
@export_range(0.0, 1.0, 0.05) var reduction: float = 0.5
## Wie lange es wirkt, in Sekunden (größer als 0). Beispiel: 5.
@export var duration_sec: float = 5.0
## Setzt ein neuer Treffer die Dauer zurück (sonst läuft die alte weiter)? Sie wird nie addiert.
@export var refresh_on_hit: bool = true
## Gleiche Kennung = gleiche Art: Es gilt nur die stärkste, sie stapeln sich nicht.
@export var stack_id: StringName = &"healing_reduction"


## Die Beschreibung mit eingesetzter Stärke und Dauer ("Heilung um 50 % ... 5 s").
func describe() -> String:
	return (
		description
		. format(
			{
				"prozent": "%s %%" % UpgradeStrengthTexts.format_number(reduction * 100.0),
				"dauer": "%s s" % UpgradeStrengthTexts.format_number(duration_sec),
			}
		)
	)


## Der Hinweis beim ersten Treffer mit eingesetzter Stärke.
func describe_hint() -> String:
	return hint_format.format(
		{"prozent": "%s %%" % UpgradeStrengthTexts.format_number(reduction * 100.0)}
	)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_range_problems("reduction", reduction, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_positive_problems("duration_sec", duration_sec))
	for text_name: String in ["display_name", "description", "icon_text", "hint_format"]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if stack_id == &"":
		problems.append("stack_id fehlt.")
	problems.append_array(
		ConfigChecks.find_template_problems(
			"description", description, PackedStringArray(["prozent", "dauer"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"hint_format", hint_format, PackedStringArray(["prozent"])
		)
	)
	return problems
