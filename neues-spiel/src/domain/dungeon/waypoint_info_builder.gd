class_name WaypointInfoBuilder
extends RefCounted
## Die Seite „Wegmarken“ im Regeln-Fenster und in der Enzyklopädie (PRD Karten, Builds und
## Entwicklungen 10, Etappe A8, Regel 12): die Regeln mit allen Leveln und dem Lückenfüller, dann je
## Art (Pfade, Schlüsselsteine, Pakte) jede Option mit Beschreibung und Freischaltung, in ihrer
## Akzentfarbe. Die Enzyklopädie verdeckt den Namen einer noch gesperrten Option
## (`get_hidden_names`, `InfoMask`); ihre Wirkung und die Bedingung bleiben lesbar (wie bei den
## Unikaten). Reine Funktion (Regel 5).


## Die Abschnitte der Seite; ohne Texte oder ohne Wegmarken keine.
static func build(content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var dungeon := content.dungeon
	if dungeon == null or dungeon.waypoints == null or dungeon.info_ui == null:
		return sections
	var texts := dungeon.info_ui.build_info
	if texts == null:
		return sections
	var config := dungeon.waypoints
	sections.append(_build_rules(config, texts))
	for kind: WaypointOption.Kind in [
		WaypointOption.Kind.PATH, WaypointOption.Kind.KEYSTONE, WaypointOption.Kind.PACT
	]:
		var kind_section := _build_kind(kind, config, texts)
		if not kind_section.lines.is_empty():
			sections.append(kind_section)
	return sections


## Die Namen der Optionen, die mit diesen freigeschalteten IDs noch gesperrt sind (zum Verdecken in
## der Enzyklopädie).
static func get_hidden_names(
	content: GameContent, unlocked_ids: PackedStringArray
) -> Array[String]:
	var hidden: Array[String] = []
	if content.dungeon == null or content.dungeon.waypoints == null:
		return hidden
	for option in content.dungeon.waypoints.options:
		if option.unlock != null and not unlocked_ids.has(option.id):
			hidden.append(option.label)
	return hidden


static func _build_rules(config: WaypointConfig, texts: BuildInfoConfig) -> InfoSection:
	var section := InfoSection.create(texts.waypoint_rules_heading, InfoSection.Category.WAYPOINTS)
	section.with_heading_color(config.accent_color)
	var levels: Array[int] = []
	for stage in config.stages:
		levels.append(stage.level)
	var filler_name := config.filler.label if config.filler != null else ""
	var values := {"levels": _join_levels(levels, texts), "filler": filler_name}
	for line in texts.waypoint_rules_lines:
		section.add(InfoLine.create(line.format(values)))
	if config.filler != null:
		var name_line := InfoLine.create(config.filler.label).with_swatch(
			config.filler.accent_color
		)
		section.add(name_line.with_color(config.filler.accent_color))
		section.add(InfoLine.create(config.filler.description))
	return section


## Eine Art: Überschrift mit ihren Leveln, je Option Name, Beschreibung und Freischaltung.
static func _build_kind(
	kind: WaypointOption.Kind, config: WaypointConfig, texts: BuildInfoConfig
) -> InfoSection:
	var levels: Array[int] = []
	for stage in config.stages:
		if stage.kind == kind:
			levels.append(stage.level)
	var heading := texts.waypoint_kind_heading_format.format(
		{"kind": texts.waypoint_kind_names[kind], "levels": _join_levels(levels, texts)}
	)
	var section := InfoSection.create(heading, InfoSection.Category.WAYPOINTS)
	for option in config.options:
		if option.waypoint_kind != kind:
			continue
		var name_line := InfoLine.create(option.label).with_swatch(option.accent_color)
		section.add(name_line.with_color(option.accent_color))
		section.add(InfoLine.create(option.description))
		section.add(InfoLine.create(_describe_unlock(option, texts)))
	return section


static func _describe_unlock(option: WaypointOption, texts: BuildInfoConfig) -> String:
	if option.unlock == null:
		return texts.waypoint_free_text
	var count_text := GermanNumberFormat.format_whole_number(option.unlock.count)
	return texts.waypoint_unlock_format.format({"condition": option.unlock.describe(count_text)})


## „10, 20 und 30“.
static func _join_levels(levels: Array[int], texts: BuildInfoConfig) -> String:
	var parts: PackedStringArray = []
	for level in levels:
		parts.append(str(level))
	if parts.size() < 2:
		return texts.level_separator.join(parts)
	var first := texts.level_separator.join(parts.slice(0, parts.size() - 1))
	return first + texts.level_last_separator + parts[parts.size() - 1]
