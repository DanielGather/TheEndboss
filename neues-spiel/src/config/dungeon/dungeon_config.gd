class_name DungeonConfig
extends Resource
## Die Zahlen des Dungeons (`DUNGEON_CONFIG` in dungeon.config.ts in TheIdle, PRD
## Dungeon_Survival_Modus 6.3 und 9): Welt, Wellen, Endbedingung, Leveling, Zielwahl und Beute.
## Maximales Leben und Tempo der Figur stehen bewusst NICHT hier, sondern kommen aus den Endwerten
## (`GameState.get_final_stats()`, PRD 8): dieser Block enthält nur arena-eigene Werte, keine
## Charakterwerte. Die Hintergrundfarbe stammt aus dungeon-tilemap.config.ts (`backgroundColor`,
## Beschluss 15: Der Dungeon hat keine Tilemap, nur diese einfarbige Fläche). Die Gegner stehen
## je in einer `EnemyDef`, die Fähigkeiten in der `DungeonAbilitiesConfig`.

## Ob die Abklingzeit der Fähigkeiten läuft, solange kein Ziel in Reichweite ist
## (`targeting.cooldownWhileNoTarget` der Referenz: "continue" | "pause").
enum NoTargetCooldown {
	## Die Abklingzeit läuft weiter: Beim ersten Ziel ist die Fähigkeit schon bereit.
	CONTINUE,
	## Die Abklingzeit steht, bis ein Ziel in Reichweite ist.
	PAUSE,
}

@export_group("Welt")
## Größe der Welt in Einheiten (die Referenz: `world.widthPx` und `heightPx`).
@export var world_size: Vector2 = Vector2(3000.0, 1688.0)
## Startposition der Figur (PRD 3.3: "zentral oder konfigurierbar"); innerhalb der Welt.
@export var player_start: Vector2 = Vector2(1500.0, 844.0)
## Farbe der Bodenfläche (Hintergrund der Welt). Referenzwert (backgroundColor): 0x3a3a3a.
@export var background_color: Color = Color8(0x3a, 0x3a, 0x3a)
## Farbe der Fläche außerhalb der Welt, wenn das Fenster nicht 16:9 ist (die Kamera passt die ganze
## Welt ein). Referenzwert (Hintergrund der Pixi-App in DungeonWorld.mount): 0x050506.
@export var letterbox_color: Color = Color8(0x05, 0x05, 0x06)

@export_group("Spielfigur")
## Radius der Kollisionsgröße der Figur in Einheiten, unabhängig von den Charakterwerten und vom
## Sprite. Referenzwert (player.hitboxRadiusPx): 24.
@export var player_hitbox_radius_px: float = 24.0
## Regeneriert die Figur im Dungeon Leben (offener Punkt aus PRD 12, hier umschaltbar)? Referenzwert
## (player.hpRegenEnabled): an.
@export var hp_regen_enabled: bool = true

@export_group("Gegner")
## Abstand zum Rand der Welt, in dem Gegner spawnen, in Einheiten (mindestens 0). Referenzwert
## (spawnMarginPx): 80.
@export var spawn_margin_px: float = 80.0
## Höchstens so viele Gegner leben gleichzeitig (mindestens 1). Referenzwert
## (maxTotalAliveEnemies): 150.
@export var max_total_alive_enemies: int = 150
## Gegner dürfen sich nicht überlappen: Sie werden jeden Schritt auseinandergeschoben, solange das
## an ist. Bei sehr vielen Gegnern aus, falls es die Leistung drückt. Referenzwert
## (enemies.collideWithEachOther): an.
@export var enemies_collide_with_each_other: bool = true
## Halbe Breite der Zone um den Wunschabstand, in der Schützen und Magier stehen bleiben, in
## Einheiten (mindestens 0): Sie verhindert Zittern genau auf dem Abstand. In der Referenz eine
## Konstante im Code (KEEP_DISTANCE_HYSTERESIS_PX in EnemyController.ts): 15.
@export var keep_distance_hysteresis_px: float = 15.0
## Wie weit ein Pfeil außerhalb der Welt fliegt, bevor er verschwindet, in Einheiten (mindestens
## 0). In der Referenz eine Konstante im Code (`margin` in `updateArrows`): 60.
@export var arrow_exit_margin_px: float = 60.0

@export_group("Wellen")
## Die Wellen (Referenz: zehn à 30 Sekunden). Pro Welle stellst du ein, WELCHE Gegner und WIE VIELE
## davon kommen. Läuft eine Welle ab, bevor alle Einheiten gespawnt sind, spawnt der Rest nicht
## mehr nach; die nächste Welle beginnt trotzdem pünktlich.
@export var waves: Array[DungeonWaveDef] = []
## Wann der Lauf endet. Referenz: alle Gegner besiegen, ab dem Ende der letzten Welle
## (`DefeatAllEnemiesEndCondition`, 300 Sekunden = 10 Wellen mal 30). Ändern sich Zahl oder Dauer
## der Wellen, muss dieser Wert mit.
@export var end_condition: DungeonEndCondition

@export_group("Leveling")
## EXP bis zum nächsten Level je Level (Index 0 = Level 1 zu 2), jeder Eintrag mindestens 1. Läuft
## die Liste aus, bleibt die letzte Schwelle für alle weiteren Level-ups bestehen. Referenzwerte
## (xpPerLevel): 10, 15, 22, 32, 45, 60, 80, 105, 135, 170, 210, 260, 320, 400, 500, 650, 850,
## 1100, 1500, 2000.
@export var xp_per_level: Array[int] = []
## Wie viele Upgrades bei einem Level-up zur Auswahl stehen (mindestens 1). Referenzwert
## (upgradeChoicesPerLevelUp): 3.
@export var upgrade_choices_per_level_up: int = 3
## Pausiert das Spiel bei einem Level-up, bis gewählt wurde? Referenzwert (pauseOnLevelUp): an.
@export var pause_on_level_up: bool = true

@export_group("Zielwahl")
## Läuft die Abklingzeit der Fähigkeiten, solange kein Ziel in Reichweite ist? Referenzwert
## (targeting.cooldownWhileNoTarget): `CONTINUE`.
@export var cooldown_while_no_target: NoTargetCooldown = NoTargetCooldown.CONTINUE

@export_group("Beute")
## Der EXP-Orb: Bild, Größe, Ersatzkreis, Aufnahmeradius.
@export var exp_orb: ExpOrbLootConfig
## Gedroppte Items: Größe, Aufnahmeradius, Ersatzkreis.
@export var item_drop: ItemDropLootConfig

@export_group("Debug")
## Startwert des Hitbox-Debugs (zeigt für jeden Gegner Hitbox-Kreis und Anker). Zur Laufzeit
## umschaltbar über die Action `debug_toggle`, nur im Debug-Build. Referenzwert
## (debug.showHitboxes): aus.
@export var debug_show_hitboxes: bool = false
## Farbe des Hitbox-Kreises der Gegner und ihrer Pfeile. In der Referenz eine Konstante im Code
## (DEBUG_HITBOX_COLOR in EnemyController.ts): 0x00ff00 mit Deckkraft 0,9.
@export var debug_hitbox_color: Color = Color(0.0, 1.0, 0.0, 0.9)
## Farbe des Ankers (Fußmitte, beim Magier Schädelmitte). Referenz (DEBUG_ANCHOR_COLOR): 0xff0000
## mit Deckkraft 0,9.
@export var debug_anchor_color: Color = Color(1.0, 0.0, 0.0, 0.9)
## Farbe der Mündung des Schützen und des Strahls. Referenz (DEBUG_MUZZLE_COLOR): 0xffff00 mit
## Deckkraft 0,9.
@export var debug_muzzle_color: Color = Color(1.0, 1.0, 0.0, 0.9)
## Farbe der Schadenszone des Laser-Strahls (Umriss). Referenz (DEBUG_LASER_ZONE_COLOR): 0xff00ff.
@export var debug_laser_zone_color: Color = Color(1.0, 0.0, 1.0, 1.0)
## Deckkraft der Füllung der Schadenszone während der Vorwarnung, 0 bis 1. Referenzwert: 0,12.
@export_range(0.0, 1.0, 0.01) var debug_laser_zone_telegraph_alpha: float = 0.12
## Deckkraft der Füllung der Schadenszone, solange der Strahl trifft, 0 bis 1. Referenzwert: 0,35.
@export_range(0.0, 1.0, 0.01) var debug_laser_zone_active_alpha: float = 0.35
## Linienbreite der Debug-Kreise in Einheiten (größer als 0). Referenzwert (`width`): 2.
@export var debug_line_width_px: float = 2.0


## Die EXP bis zum nächsten Level für den Spieler auf diesem Level (`currentLevelXpThreshold` in
## DungeonWorld.ts): der Tabelleneintrag von Level `level`, nach dem Ende der Liste der letzte.
## Ein Level unter 1 zählt als 1.
func get_xp_threshold(level: int) -> int:
	var table_index := clampi(level - 1, 0, xp_per_level.size() - 1)
	return xp_per_level[table_index]


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Gegner der Wellen existieren, prüft
## `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_world_problems())
	problems.append_array(_find_enemy_limit_problems())
	problems.append_array(_find_wave_problems())
	problems.append_array(_find_leveling_problems())
	problems.append_array(_find_loot_problems())
	problems.append_array(_find_debug_problems())
	return problems


func _find_world_problems() -> Array[String]:
	var problems: Array[String] = []
	if not _is_world_valid():
		problems.append(
			"world_size muss endlich und in beiden Achsen größer als 0 sein (ist %s)." % world_size
		)
	elif (
		player_start.x < 0.0
		or player_start.y < 0.0
		or player_start.x > world_size.x
		or player_start.y > world_size.y
	):
		problems.append(
			"player_start (%s) liegt außerhalb der Welt (%s)." % [player_start, world_size]
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("player_hitbox_radius_px", player_hitbox_radius_px)
	)
	return problems


func _find_enemy_limit_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_non_negative_problems("spawn_margin_px", spawn_margin_px)
	)
	if (
		_is_world_valid()
		and is_finite(spawn_margin_px)
		and spawn_margin_px * 2.0 >= minf(world_size.x, world_size.y)
	):
		problems.append(
			(
				"spawn_margin_px (%s) lässt in der Welt (%s) keinen Platz zum Spawnen."
				% [spawn_margin_px, world_size]
			)
		)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"keep_distance_hysteresis_px", keep_distance_hysteresis_px
		)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("arrow_exit_margin_px", arrow_exit_margin_px)
	)
	if max_total_alive_enemies < 1:
		problems.append(
			"max_total_alive_enemies muss mindestens 1 sein (ist %d)." % max_total_alive_enemies
		)
	return problems


func _is_world_valid() -> bool:
	return (
		is_finite(world_size.x)
		and is_finite(world_size.y)
		and world_size.x > 0.0
		and world_size.y > 0.0
	)


func _find_wave_problems() -> Array[String]:
	var problems: Array[String] = []
	if waves.is_empty():
		problems.append("waves ist leer.")
	for wave_index in waves.size():
		var wave := waves[wave_index]
		if wave == null:
			problems.append("waves[%d] fehlt." % wave_index)
			continue
		for wave_problem in wave.validate():
			problems.append("waves[%d]: %s" % [wave_index, wave_problem])

	if end_condition == null:
		problems.append("end_condition fehlt.")
		return problems
	for end_problem in end_condition.validate():
		problems.append("end_condition: %s" % end_problem)
	var valid_waves: Array[DungeonWaveDef] = []
	for wave in waves:
		if wave != null:
			valid_waves.append(wave)
	for end_problem in end_condition.find_wave_problems(valid_waves):
		problems.append("end_condition: %s" % end_problem)
	return problems


func _find_leveling_problems() -> Array[String]:
	var problems: Array[String] = []
	if xp_per_level.is_empty():
		problems.append("xp_per_level ist leer.")
	for level_index in xp_per_level.size():
		if xp_per_level[level_index] < 1:
			problems.append(
				(
					"xp_per_level[%d] muss mindestens 1 sein (ist %d)."
					% [level_index, xp_per_level[level_index]]
				)
			)
	if upgrade_choices_per_level_up < 1:
		problems.append(
			(
				"upgrade_choices_per_level_up muss mindestens 1 sein (ist %d)."
				% upgrade_choices_per_level_up
			)
		)
	return problems


func _find_loot_problems() -> Array[String]:
	var problems: Array[String] = []
	if exp_orb == null:
		problems.append("exp_orb fehlt.")
	else:
		for orb_problem in exp_orb.validate():
			problems.append("exp_orb: %s" % orb_problem)
	if item_drop == null:
		problems.append("item_drop fehlt.")
	else:
		for drop_problem in item_drop.validate():
			problems.append("item_drop: %s" % drop_problem)
	return problems


func _find_debug_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_range_problems(
			"debug_laser_zone_telegraph_alpha", debug_laser_zone_telegraph_alpha, 0.0, 1.0
		)
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"debug_laser_zone_active_alpha", debug_laser_zone_active_alpha, 0.0, 1.0
		)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("debug_line_width_px", debug_line_width_px)
	)
	return problems
