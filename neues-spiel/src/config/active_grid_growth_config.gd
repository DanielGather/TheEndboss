class_name ActiveGridGrowthConfig
extends Resource
## Das aktive Raster wächst durch Boss-Siege (PRD Gold 3.4b): je Ziel eine Zeile mehr, wenn jeder
## Boss der Liste mindestens auf der Stufe des Ziels (1 + Zahl der Bedingungen) geschafft ist. Die
## Liste ist fest (Etappe 1, Daniel 24.11.2026): neue Bosse kommen nicht von selbst dazu.

@export_group("Ziele")
## Die Bosse, die alle geschafft sein müssen (`BossEncounterConfig.boss_id`).
@export var boss_ids: Array[String] = []
## Je Ziel die nötige Stufe, aufsteigend.
@export var required_tiers: Array[int] = []
## Zusätzliche Zeilen je erreichtem Ziel.
@export var rows_per_goal: int = 1

@export_group("Texte")
## Fortschritt unter dem Raster; Platzhalter `{conditions}`, `{done}`, `{total}` und `{rows}`.
@export var progress_format: String = (
	"Bosse besiegt ({conditions}): {done} / {total}" + " (dann +{rows} Zeile)"
)
## Hinweis im Ergebnis des Kampfs, der ein Ziel erreicht; Platzhalter `{width}` und `{height}`.
@export var unlocked_format: String = "Aktives Raster vergrößert: {width} × {height} Felder!"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if boss_ids.is_empty():
		problems.append("boss_ids darf nicht leer sein.")
	var previous_tier := 0
	for tier in required_tiers:
		if tier <= previous_tier:
			problems.append("required_tiers muss aufsteigend und größer als 0 sein.")
		previous_tier = tier
	problems.append_array(ConfigChecks.find_positive_problems("rows_per_goal", rows_per_goal))
	var templates: Dictionary[String, PackedStringArray] = {
		"progress_format": ["conditions", "done", "total", "rows"],
		"unlocked_format": ["width", "height"],
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, str(get(template_name)), templates[template_name]
			)
		)
	return problems


## Gibt es jeden Boss, und hat er so viele Stufen?
func find_content_problems(game_content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	for boss_id in boss_ids:
		var encounter := game_content.get_boss_encounter(boss_id)
		if encounter == null:
			problems.append('Den Boss "%s" gibt es nicht.' % boss_id)
			continue
		var tier_count := 1 if encounter.tiers == null else encounter.tiers.get_tier_count()
		for tier in required_tiers:
			if tier > tier_count:
				problems.append('Der Boss "%s" hat keine Stufe %d.' % [boss_id, tier])
	return problems
