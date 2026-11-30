class_name LadderRow
extends RefCounted
## Eine Zeile der Balancing-Leiter (PRD Balancing-Leiter 10): eine Referenzfigur mit ihrer Stärke,
## der Aufteilung nach Quelle und einer Zelle je Inhalt (jede Stufe jedes Dungeons, jede Stufe
## jedes Bosses mit Stufen). `build_all` nutzt die Rechnungen des Spiels (`TierAssessment` mit
## Dungeon-Gewichtung, `BossTierCalc`, `PlayerPower`), keine Kopie. Reine Funktion (Regel 5). Nach
## `build_all` nie verändert.

## Die Referenzfigur der Zeile.
var figure: ReferenceCharacterDef
## Ihre Stärke im Boss-Kampf: volle Endwerte, Schlüsselknoten, Stab und Runen, ohne Talente (sie
## wirken dort noch nicht; die Zellen der Dungeons rechnen mit Talenten).
var power: float
## Woher ihre Stärke kommt.
var breakdown: PowerBreakdown
## Eine Zelle je Inhalt, erst die Dungeons, dann die Bosse.
var cells: Array[LadderCell] = []


## Eine Zeile je Referenzfigur der Inhalte (leer ohne Balancing-Daten).
static func build_all(content: GameContent) -> Array[LadderRow]:
	var rows: Array[LadderRow] = []
	if content.balancing == null:
		return rows
	for figure in content.balancing.reference_characters:
		rows.append(_build_row(figure, content))
	return rows


static func _build_row(figure: ReferenceCharacterDef, content: GameContent) -> LadderRow:
	var row := LadderRow.new()
	row.figure = figure
	row.breakdown = ReferenceCharacterCalc.compute_breakdown(figure, content)
	var stats := ReferenceCharacterCalc.compute_stats(figure, content)
	var reference_stats := CharacterStats.compute_final_stats([], {}, content)
	var passive_nodes := ReferenceCharacterCalc.get_passive_nodes(figure, content)
	var loadout := ReferenceCharacterCalc.get_staff_loadout(figure, content)
	row.power = (
		PlayerPower
		. compute(
			stats,
			reference_stats,
			content.dungeon.abilities.fireball,
			content.character_config,
			content.dungeon.power,
			[] as Array[MasteryNodeDef],
			passive_nodes,
			loadout
		)
		. power
	)
	var nodes := ReferenceCharacterCalc.get_talent_nodes(figure, content)
	for dungeon in content.dungeon.get_dungeons_sorted():
		var last_tier := dungeon.max_tier
		if last_tier == 0:
			last_tier = dungeon.min_tier + content.balancing.unlimited_dungeon_tiers_shown - 1
		for tier in range(dungeon.min_tier, last_tier + 1):
			var assessment := TierAssessment.assess(
				content.dungeon,
				dungeon,
				tier,
				DungeonStatCalc.compute_dungeon_stats(stats, content, dungeon, tier),
				reference_stats,
				content.character_config,
				nodes,
				passive_nodes,
				loadout
			)
			row.cells.append(
				LadderCell.create(
					"%s %d" % [dungeon.display_name, tier],
					assessment.player.power,
					assessment.recommended_power,
					content.dungeon.recommended_power
				)
			)
	for encounter in content.boss_encounters:
		if encounter.tiers == null:
			continue
		for tier in range(1, encounter.tiers.get_tier_count() + 1):
			row.cells.append(
				LadderCell.create(
					"%s %d" % [encounter.display_name, tier],
					row.power,
					BossTierCalc.compute_recommended_power(
						encounter.tiers, tier, content.boss_affixes
					),
					content.dungeon.recommended_power
				)
			)
	return row
