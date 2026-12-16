class_name VocationCatalog
extends Resource
## Die Berufungen (PRD Berufungen und Passivbaum 4.1) und ihre gemeinsamen Regeln: Freischaltung,
## Punkte und Preis des Wechsels. Hängt an der `MetaProgressionConfig`. Die Punkte stehen nicht im
## Spielstand, sie kommen aus den geschafften Boss-Stufen (`VocationAllocation`).

## Die wählbaren Berufungen, in der Reihenfolge der Auswahl.
@export var vocations: Array[VocationDef] = []

@export_group("Freischaltung")
## `boss_id` des Bosses, dessen erster Sieg die Berufungen freischaltet. Beispiel: "deathknight".
@export var unlock_boss_id: String = "deathknight"
## Warum die Berufungen gesperrt sind (Fenster und Navigation). Platzhalter: {boss} (Name aus der
## Config des Bosses `unlock_boss_id`).
@export var locked_format: String = "Schaltet sich mit dem ersten Sieg über den Boss {boss} frei."

@export_group("Punkte")
## So viele Berufungspunkte lassen sich höchstens vergeben, auch wenn mehr Boss-Stufen geschafft
## sind.
@export var max_allocatable_points: int = 6

@export_group("Wechsel")
## Schwarzglut je Wechsel der Berufung (die erste Wahl ist kostenlos; die Punkte bleiben).
@export var change_cost_black_ember: int = 3

@export_group("Regeln-Fenster")
## Überschrift des Abschnitts mit den Regeln (Seite „Berufungen“, `VocationInfoBuilder`). Darf nicht
## wie eine Berufung heißen.
@export var info_heading: String = "Regeln der Berufung"
## Die Regeln von oben nach unten. Platzhalter: {boss} (Boss der Freischaltung), {max}
## (`max_allocatable_points`), {cost} (`change_cost_black_ember`).
@export var info_rule_lines: Array[String] = [
	(
		"Die Berufung ist die eine große Entscheidung über allem anderen: Sie sagt, was für ein "
		+ "Magier du bist. Du findest sie unter Figur → Berufung."
	),
	"Freigeschaltet mit dem ersten Sieg über den Boss {boss}; davor ist der Eintrag gesperrt.",
	(
		"Berufungspunkte: Der erste Sieg über einen Boss gibt einen Punkt, jede Bedingung bei "
		+ "deinem besten Sieg einen weiteren (höchstens vier je Boss). "
		+ "Vergeben lassen sich höchstens {max}."
	),
	(
		"Jede Berufung hat acht Knoten: einen Stamm, dann zwei Äste mit je einer Kernregel am "
		+ "Ende. Nur eine der beiden Kernregeln lässt sich vergeben."
	),
	(
		"Vergeben und Zurücknehmen kostet nichts. Die erste Wahl ist kostenlos; ein Wechsel "
		+ "kostet {cost} Schwarzglut, die Punkte bleiben, die Knoten sind danach wieder frei."
	),
	(
		"Die Berufung wirkt im Dungeon und im Boss-Kampf. Zur angezeigten Spielerstärke zählt "
		+ "sie noch nicht."
	),
]
## Ein Knoten des Stamms. Platzhalter: {name}, {description}.
@export var info_stem_format: String = "Stamm · {name}: {description}"
## Ein Knoten eines Asts. Platzhalter: {core} (Kernregel am Ende des Asts), {name}, {description}.
@export var info_branch_format: String = "Ast zu {core} · {name}: {description}"
## Eine Kernregel. Platzhalter: {name}, {description}.
@export var info_core_format: String = "Kernregel · {name}: {description}"


## Die Berufung mit dieser ID, oder null.
func find_vocation(vocation_id: StringName) -> VocationDef:
	for vocation in vocations:
		if vocation != null and vocation.id == vocation_id:
			return vocation
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if unlock_boss_id.strip_edges().is_empty():
		problems.append("unlock_boss_id fehlt.")
	if not locked_format.contains("{boss}"):
		problems.append("locked_format braucht {boss}.")
	if max_allocatable_points <= 0:
		problems.append(
			"max_allocatable_points muss größer als 0 sein (ist %d)." % max_allocatable_points
		)
	if change_cost_black_ember < 0:
		problems.append(
			"change_cost_black_ember darf nicht negativ sein (ist %d)." % change_cost_black_ember
		)
	problems.append_array(_find_info_problems())
	var seen_ids: Dictionary[StringName, bool] = {}
	for vocation in vocations:
		if vocation == null:
			problems.append("vocations enthält einen leeren Eintrag.")
			continue
		if seen_ids.has(vocation.id):
			problems.append('vocations: Die ID "%s" gibt es doppelt.' % vocation.id)
		seen_ids[vocation.id] = true
		for problem in vocation.validate():
			problems.append('vocations: "%s": %s' % [vocation.id, problem])
	return problems


## Die Texte der Seite „Berufungen“: Überschrift, Regeln und die Vorlagen mit ihren Platzhaltern.
func _find_info_problems() -> Array[String]:
	var problems: Array[String] = []
	if info_heading.strip_edges().is_empty():
		problems.append("info_heading fehlt.")
	if info_rule_lines.is_empty():
		problems.append("info_rule_lines braucht mindestens eine Zeile.")
	for line in info_rule_lines:
		if line.strip_edges().is_empty():
			problems.append("info_rule_lines darf keine leere Zeile haben.")
	var templates: Dictionary[String, PackedStringArray] = {
		"info_stem_format": PackedStringArray(["name", "description"]),
		"info_branch_format": PackedStringArray(["core", "name", "description"]),
		"info_core_format": PackedStringArray(["name", "description"]),
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, str(get(template_name)), templates[template_name]
			)
		)
	return problems
