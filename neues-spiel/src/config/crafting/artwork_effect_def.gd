class_name ArtworkEffectDef
extends Resource
## Basisklasse eines Kunstwerk-Effekts (PRD Crafting-Qualität 5): Kennung, Anzeige und Erklärung.
## Jeder Effekt ist eine Unterklasse mit seinen eigenen Werten in `@export_group`s (Regel 8); die
## Laufzeit-Logik kommt in späteren Etappen und liest nur diese Configs.
##
## Die Beschreibung ist eine Vorlage mit Platzhaltern wie `{every_nth_shot}`. Die Unterklasse
## nennt in `get_placeholder_values` die echten Zahlen der Config, damit Regeln-Fenster und Infobox
## nie andere Zahlen zeigen als das Spiel benutzt.

@export_group("Anzeige")
## Stabile Kennung in snake_case. Sie steht im Spielstand an der Instanz, nicht umbenennen.
@export var id: String = ""
## Name des Effekts in der Oberfläche.
@export var display_name: String = ""
## Erklärung für den Spieler mit Platzhaltern in geschweiften Klammern, zum Beispiel
## "Jeder {every_nth_shot}. Feuerball ...". Welche es gibt, nennt die Klasse des Effekts.
@export_multiline var description: String = ""
## Symbol des Effekts (Kürzel wie bei den Item-Symbolen).
@export var icon_ref: String = ""


## Die Zahlen, die in `description` eingesetzt werden: Platzhalter -> fertiger Text. Jede
## Unterklasse liefert ihre Werte; ohne Werte gibt es keine Platzhalter.
func get_placeholder_values() -> Dictionary[String, String]:
	return {}


## Die Beschreibung mit den echten Zahlen der Config.
func describe() -> String:
	return description.format(get_placeholder_values())


## Hängt der Effekt am Geschoss des Feuerballs (Zwillingsfeuer, Glutkern, Spiegelbild)? Dann wirkt
## er mit Zaubern ohne Geschoss nicht, und die Oberfläche sagt das
## (`SpellFit.describe_artwork_limit`, PRD Kettenblitz/Pulsschlag 4.4).
func needs_projectile() -> bool:
	return false


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Unterklassen rufen `validate_base()` und
## hängen ihre Werte an.
func validate() -> Array[String]:
	return validate_base()


## Prüft Kennung, Anzeige und die Platzhalter der Beschreibung.
func validate_base() -> Array[String]:
	var problems: Array[String] = []
	if not _is_snake_case(id):
		problems.append('id muss snake_case sein, zum Beispiel "twin_fire" (ist "%s").' % id)
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if icon_ref.strip_edges().is_empty():
		problems.append("icon_ref darf nicht leer sein.")
	problems.append_array(_find_description_problems())
	return problems


func _find_description_problems() -> Array[String]:
	var values := get_placeholder_values()
	var problems: Array[String] = ConfigChecks.find_template_problems(
		"description", description, PackedStringArray()
	)
	if not problems.is_empty():
		return problems

	# Jede Zahl der Config soll in der Erklärung stehen können; ein unbekannter Platzhalter bliebe
	# sonst als "{...}" im Text.
	var rest := describe()
	if rest.contains("{") or rest.contains("}"):
		problems.append(
			(
				"description enthält einen unbekannten Platzhalter (bekannt: %s)."
				% ", ".join(values.keys())
			)
		)
	for placeholder in get_required_placeholders():
		if not description.contains("{%s}" % placeholder):
			problems.append('description braucht den Platzhalter "{%s}".' % placeholder)
	return problems


## Platzhalter, die die Beschreibung enthalten muss, damit die Kern-Zahl des Effekts im Text steht.
## Unterklassen nennen hier den Wert, der den Effekt ausmacht (zum Beispiel `every_nth_shot`).
func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray()


static func _is_snake_case(text: String) -> bool:
	if text.is_empty():
		return false
	var snake_case_pattern := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	return snake_case_pattern.search(text) != null
