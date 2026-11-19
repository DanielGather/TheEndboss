class_name DungeonConfig
extends Resource
## Die Zahlen des Dungeons (`DUNGEON_CONFIG` in dungeon.config.ts in TheIdle, PRD
## Dungeon_Survival_Modus 6.3 und 9): Welt, Leveling, Zielwahl und Beute. Wellen und Endbedingung
## stehen seit PRD_Dungeon_Skalierung je Dungeon in der `DungeonDef`.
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

## Wie die Stufen eines Dungeons freigeschaltet werden (`unlockMode` des PRD).
enum TierUnlockMode {
	## Eine geschaffte Stufe schaltet die nächsten frei (`unlock_ahead`).
	SEQUENTIAL,
	## Alle Stufen sind wählbar (z. B. zum Testen).
	ALL,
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
## Sprungweite, Basis-Abklingzeit und Unverwundbarkeit von Blink im Dungeon (Pflicht; Wunsch von
## Daniel vom 15.11.2026). Die echte Config nimmt dieselbe wie der Boss-Kampf.
@export var blink: BlinkConfig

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

@export_group("Stufen")
## Wie Stufen freigeschaltet werden (PRD_Dungeon_Skalierung 13.2).
@export var tier_unlock_mode: TierUnlockMode = TierUnlockMode.SEQUENTIAL
## Diese Stufe ist ohne Fortschritt wählbar (mindestens 1). Beispiel: 1.
@export var start_unlocked_tier: int = 1
## Wählbar bis zur höchsten geschafften Stufe plus diesen Wert (mindestens 0), nur mit
## `SEQUENTIAL`. Beispiel: 1 = nach Stufe 3 ist Stufe 4 wählbar.
@export var unlock_ahead: int = 1

@export_group("Upgrade-Grenzen")
## Grenzen für Abklingzeit und zusätzliche Projektile durch Level-up-Upgrades
## (PRD_Dungeon_Skalierung 12).
@export var upgrade_limits: UpgradeLimits

@export_group("Leveling")
## EXP bis zum nächsten Level je Level (Index 0 = Level 1 zu 2), jeder Eintrag mindestens 1. Läuft
## die Liste aus, bleibt die letzte Schwelle für alle weiteren Level-ups bestehen. Referenzwerte
## (xpPerLevel): 10, 15, 22, 32, 45, 60, 80, 105, 135, 170, 210, 260, 320, 400, 500, 650, 850,
## 1100, 1500, 2000.
@export var xp_per_level: Array[int] = []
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
## Der Magnet, der in festem Takt erscheint und beim Aufheben die Beute im Feld zur Figur zieht
## (PRD_Magnet_Pickup, Pflicht).
@export var magnet: MagnetPickupConfig

@export_group("Debug")
## Startwert des Hitbox-Debugs (zeigt für jeden Gegner Hitbox-Kreis und Anker). Zur Laufzeit
## umschaltbar über die Action `debug_toggle`, nur im Debug-Build. Referenzwert
## (debug.showHitboxes): aus.
@export var debug_show_hitboxes: bool = false
## Fester Zufalls-Seed des Laufs für Tests und Balancing (PRD_Dungeon_Skalierung 15). 0 = jeder
## Lauf bekommt einen zufälligen Seed. Mit einem Seed ist ein Lauf bei gleichen Eingaben
## reproduzierbar. Beispiel: 12345.
@export var debug_rng_seed: int = 0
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
	problems.append_array(_find_tier_unlock_problems())
	problems.append_array(_find_leveling_problems())
	if upgrade_limits == null:
		problems.append("upgrade_limits fehlt.")
	else:
		for limit_problem in upgrade_limits.validate():
			problems.append("upgrade_limits: %s" % limit_problem)
	problems.append_array(_find_loot_problems())
	problems.append_array(_find_debug_problems())
	if blink == null:
		problems.append("blink fehlt.")
	else:
		for blink_problem in blink.validate():
			problems.append("blink: %s" % blink_problem)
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


func _find_tier_unlock_problems() -> Array[String]:
	var problems: Array[String] = []
	if start_unlocked_tier < 1:
		problems.append(
			"start_unlocked_tier muss mindestens 1 sein (ist %d)." % start_unlocked_tier
		)
	if unlock_ahead < 0:
		problems.append("unlock_ahead muss mindestens 0 sein (ist %d)." % unlock_ahead)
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
	if magnet == null:
		problems.append("magnet fehlt.")
	else:
		for magnet_problem in magnet.validate():
			problems.append("magnet: %s" % magnet_problem)
		problems.append_array(_find_magnet_margin_problems())
	return problems


## Der Spawnpunkt des Magneten braucht Platz in der Welt ohne seinen Rand (wie `spawn_margin_px`).
func _find_magnet_margin_problems() -> Array[String]:
	var problems: Array[String] = []
	var margin := magnet.edge_margin_px
	if _is_world_valid() and is_finite(margin) and margin * 2.0 >= minf(world_size.x, world_size.y):
		problems.append(
			(
				"magnet: edge_margin_px (%s) lässt in der Welt (%s) keinen Platz."
				% [margin, world_size]
			)
		)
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
