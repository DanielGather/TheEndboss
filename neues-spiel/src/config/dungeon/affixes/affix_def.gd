class_name AffixDef
extends Resource
## Ein Affix: eine zusätzliche Eigenschaft eines Elites (`AffixDef` in PRD_Dungeon_Skalierung 8.2).
## Ein neuer Affix mit einer vorhandenen Wirkung ist nur eine neue `.tres` in
## `DungeonContent.affixes`.

@export_group("Affix")
## Eindeutige ID (z. B. "explosive").
@export var id: String = ""
## Name im Spiel (Anzeige).
@export var display_name: String = ""
## Farbe des Umrisses und der Wirkung.
@export var color: Color = Color.WHITE
## Was der Affix tut, für die Info-Box. Platzhalter aus den Werten der Wirkung (z. B. `{radius}`,
## `{schaden}`, `{prozent}`), die `AffixEffect.get_description_values` liefert.
@export_multiline var description: String = ""

@export_group("Auswahl")
## Häufigkeit bei der Zufallsauswahl (größer als 0). Beispiel: 1.
@export var weight: float = 1.0
## Erst ab dieser Stufe möglich (mindestens 1).
@export var min_tier: int = 1
## IDs von Affixen, die nicht zusammen mit diesem vorkommen dürfen. Beispiel: ["shielded"].
@export var incompatible_with: PackedStringArray = PackedStringArray()
## Auf welche Gegner-Arten der Affix passt. Keine Auswahl = alle.
@export_flags("Nahkämpfer:1", "Schütze:2", "Magier:4") var allowed_archetypes: int = 0

@export_group("Wirkung")
## Was der Affix bewirkt.
@export var effect: AffixEffect


## Die Beschreibung mit den Werten der Wirkung eingesetzt.
func describe() -> String:
	if effect == null:
		return description
	return description.format(effect.get_description_values())


## Passt der Affix zu dieser Gegner-Art?
func allows_archetype(archetype: EnemyDef.Archetype) -> bool:
	return allowed_archetypes == 0 or allowed_archetypes & archetype != 0


## Passt der Affix zu einem Elite, der schon diese Affixe hat?
func is_compatible_with(other: AffixDef) -> bool:
	return not incompatible_with.has(other.id) and not other.incompatible_with.has(id)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("weight", weight))
	if min_tier < 1:
		problems.append("min_tier muss mindestens 1 sein (ist %d)." % min_tier)
	if allowed_archetypes < 0 or allowed_archetypes > EnemyDef.ALL_ARCHETYPES:
		problems.append("allowed_archetypes ist keine Auswahl (ist %d)." % allowed_archetypes)
	if incompatible_with.has(id):
		problems.append("incompatible_with nennt den Affix selbst.")
	if effect == null:
		problems.append("effect fehlt.")
	else:
		for effect_problem in effect.validate():
			problems.append("effect: %s" % effect_problem)
	return problems
