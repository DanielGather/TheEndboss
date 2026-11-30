class_name BalancingLadderConfig
extends Resource
## Die Daten der Balancing-Leiter (PRD Balancing-Leiter): die Referenzfiguren der Dev-Tabelle und
## das Budget je Quelle. Nur für Dev-Werkzeuge und Tests, im Spiel wirkt nichts davon. Eine Instanz
## in `GameContent.balancing`.

@export_group("Referenzfiguren")
## Die Beispielfiguren, von schwach bis stark (in dieser Reihenfolge stehen sie in der Tabelle).
@export var reference_characters: Array[ReferenceCharacterDef] = []

@export_group("Budget je Quelle")
## Die voll ausgebaute Figur, an der das Budget gemessen wird (Name einer Referenzfigur).
## Beispiel: "Endgear".
@export var budget_reference_name: String = "Endgear"
## Größter Anteil der Ausrüstung an der Stärke (0 bis 1, `PowerBreakdown`). Beispiel: 0,55 = 55 %.
## Nur mit Daniels Freigabe ändern (CLAUDE.md Punkt 13), das gilt für alle vier Grenzen. Stand
## seit Daniels Entscheidung vom 29.11.2026 (PRD Stäbe/Runen/Passivbaum 0): 55 / 18 / 12 / 15 %.
@export var gear_max_share: float = 0.55
## Größter Anteil der Talente (0 bis 1). Beispiel: 0,18.
@export var talents_max_share: float = 0.18
## Größter Anteil des Passivbaums (0 bis 1). Beispiel: 0,12.
@export var passive_tree_max_share: float = 0.12
## Größter Anteil von Stab und Runen (0 bis 1). Beispiel: 0,15.
@export var staff_runes_max_share: float = 0.15

@export_group("Stärkste Belegung des Passivbaums")
## Wie viele Punkte ein Schritt der Suche nach der stärksten Belegung höchstens kostet
## (`PassiveBuildSearch`, mindestens 1): So weit sieht sie voraus, um einen großen Knoten hinter
## schwachen zu finden. Beispiel: 4.
@export var build_search_max_step_cost: int = 4

@export_group("Tabelle")
## Wie viele Stufen die Tabelle von einem Dungeon ohne Obergrenze zeigt (mindestens 1). Beispiel: 4.
@export var unlimited_dungeon_tiers_shown: int = 4


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_names: Dictionary[String, bool] = {}
	for figure_index in reference_characters.size():
		var figure := reference_characters[figure_index]
		if figure == null:
			problems.append("reference_characters[%d] fehlt." % figure_index)
			continue
		for figure_problem in figure.validate():
			problems.append("reference_characters[%d]: %s" % [figure_index, figure_problem])
		if seen_names.has(figure.display_name):
			problems.append('Referenzfigur "%s" kommt mehrfach vor.' % figure.display_name)
		seen_names[figure.display_name] = true
	if get_reference_character(budget_reference_name) == null:
		problems.append(
			'budget_reference_name "%s" ist keine Referenzfigur.' % budget_reference_name
		)
	for share_name: String in [
		"gear_max_share", "talents_max_share", "passive_tree_max_share", "staff_runes_max_share"
	]:
		var share: float = get(share_name)
		problems.append_array(ConfigChecks.find_range_problems(share_name, share, 0.0, 1.0))
	if build_search_max_step_cost < 1:
		problems.append("build_search_max_step_cost muss mindestens 1 sein.")
	if unlimited_dungeon_tiers_shown < 1:
		problems.append(
			(
				"unlimited_dungeon_tiers_shown muss mindestens 1 sein (ist %d)."
				% unlimited_dungeon_tiers_shown
			)
		)
	return problems


## Der größte erlaubte Anteil dieser Quelle.
func get_max_share(source: PowerBreakdown.Source) -> float:
	match source:
		PowerBreakdown.Source.GEAR:
			return gear_max_share
		PowerBreakdown.Source.TALENTS:
			return talents_max_share
		PowerBreakdown.Source.PASSIVE_TREE:
			return passive_tree_max_share
		PowerBreakdown.Source.STAFF_RUNES:
			return staff_runes_max_share
	# Die Grundwerte haben keine Grenze.
	return 1.0


## Die Referenzfigur mit diesem Namen, oder null.
func get_reference_character(display_name: String) -> ReferenceCharacterDef:
	for figure in reference_characters:
		if figure != null and figure.display_name == display_name:
			return figure
	return null
