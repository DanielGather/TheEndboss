@abstract class_name EnemyDef
extends Resource
## Basis aller Gegner des Dungeons (`EnemyDef` in enemyTypes.ts in TheIdle, PRD 6.1). In der
## Referenz ist es ein Typ mit `archetype` ("melee" | "ranged" | "mage") und optionalen Feldern
## je Art (`contactDamage?`, `arrowDamage?`, `laserDamage?` ...); hier hat jede Art eine eigene
## Klasse mit Pflichtfeldern (Regel 4): `MeleeEnemyDef`, `RangedEnemyDef`, `MageEnemyDef`. Eine
## Instanz der Basis gibt es nie. Eigene, vom Auto-Kampf und vom Boss unabhängige Balance-Achse,
## jeder Wert einzeln editierbar (Regel 8). Die Sprites hängen direkt am Gegner (`sprite` der
## Unterklasse) statt über `animatedSpriteId` an einer Tabelle.

## Die Art eines Gegners als Bit (für `AffixDef.allowed_archetypes`).
enum Archetype {
	## Nahkämpfer (`MeleeEnemyDef`).
	MELEE = 1,
	## Schütze (`RangedEnemyDef`).
	RANGED = 2,
	## Magier (`MageEnemyDef`).
	MAGE = 4,
	## Schatz-Goblin (`TreasureGoblinDef`). Nicht in `ALL_ARCHETYPES`: Er bekommt nie ein Affix.
	TREASURE = 8,
	## Spucker (`SpitterEnemyDef`, Seuchen-Ghul). Nicht in `ALL_ARCHETYPES`: eigene Art, kein Affix.
	SPITTER = 16,
}

## Alle Arten zusammen.
const ALL_ARCHETYPES: int = 7

@export_group("Gegner")
## Eindeutige ID, in den Wellen der `DungeonConfig` genannt (z. B. "skeleton_melee"). Die IDs sind
## historisch benannt und bleiben wie in der Referenz: `goblin_ranged` und `cultist_mage` sind
## heute ein Skelett-Schütze und ein Kultist (Sprites `skeleton_archer` und `ghostfire`).
@export var id: String = ""
## Name im Spiel.
@export var display_name: String = ""
## Farbe des Todes-Puffs (Partikel). Die Referenz nannte sie `placeholderColor`: Sie war zugleich
## die Farbe des Strichmenschen-Platzhalters, den es hier nicht gibt.
@export var death_puff_color: Color = Color.WHITE

@export_group("Werte")
## Größe in Einheiten, nur für die Schadenszahl-Höhe und den Schatten; die Hitbox steht am Sprite
## (`EnemySpriteDef.hitbox_radius_px`).
@export var size_px: float = 0.0
## Leben (größer als 0).
@export var hp: float = 0.0
## Tempo in Einheiten pro Sekunde (größer als 0).
@export var move_speed_px: float = 0.0
## EXP, die der beim Tod gedroppte Orb gibt (mindestens 0): pro Gegnertyp einstellbar, kein fester
## Wert je Orb (PRD 5.3).
@export var xp_reward: int = 0

@export_group("Director")
## Credits, die ein Exemplar den Wellen-Director kostet (größer als 0). Beispiel: Nahkämpfer 1,
## Schütze 3, Magier 5. Ein Pool-Eintrag kann den Wert pro Dungeon überschreiben.
@export var spawn_cost: float = 1.0

@export_group("Beute")
## Items, die der Gegner beim Tod fallen lassen kann. Leere Liste = er lässt nichts fallen.
@export var drops: Array[ItemDropDef] = []

@export_group("Elemente")
## Schwächen und Resistenzen gegen Feuer, Frost und Blitz (PRD Elemente und Zustände 5.1). Leer =
## alles 0. Am gespawnten Gegner stehen hier die Werte nach Stufe und Elite (`RunEnemyScaling`).
@export var resistances: ElementResistances

@export_group("Skalierung")
## Überschreibt die globale Skalierung (`DungeonContent.scaling`) nur für diesen Gegnertyp (Ebene 2
## der Override-Hierarchie, PRD_Dungeon_Skalierung 4). Leer = die globale gilt. Beispiel: Der
## Magier wächst nur um 12 % je Stufe, `overridden_fields = ["hp.per_tier"]`.
@export var scaling: EnemyScalingOverride

## Die Art dieses Gegners.
@abstract func get_archetype() -> Archetype

## Der Schaden eines Treffers an der Figur (Kontakt, Pfeil oder Laser).
@abstract func get_hit_damage() -> float

## Die Sprites dieses Gegners (je Art ein eigener Typ in der Unterklasse).
@abstract func get_sprite() -> EnemySpriteDef


## Darf ein Exemplar beim Spawnen zum Elite werden? Der Spucker nicht (eigene Art neben dem
## Elite-System, Daniel 29.11.2026).
func can_become_elite() -> bool:
	return true


## Ein Abbild mit den Werten nach Stufe und Laufzeit (`computeEnemyStats` in
## PRD_Dungeon_Skalierung 6.2): Leben, Schaden, Tempo, Abklingzeiten, Geschosstempo und EXP mal
## `multipliers`, dann auf `limits` begrenzt. Der Gegner behält die Werte, die er beim Spawnen
## bekam. Sprites, Drops und alle übrigen Werte teilt das Abbild mit dem Original, das unverändert
## bleibt.
func scaled(multipliers: EnemyStatMultipliers, limits: EnemyScalingLimits) -> EnemyDef:
	var scaled_def := duplicate() as EnemyDef
	scaled_def._scale_in_place(multipliers, limits)
	return scaled_def


## Ein lebender Gegner dieser Art für den Lauf (`EnemyHorde.spawn`): Jede Art erzeugt ihre eigene
## Klasse (`MeleeDungeonEnemy` ...), der Lauf fragt nie nach der Art. `walk_start_ms` ist die
## Startzeit im Walk-Clip.
@abstract func spawn_enemy(enemy_id: int, position: Vector2, walk_start_ms: float) -> DungeonEnemy


## Skaliert die Werte dieser Instanz (`scaled` ruft es am Abbild auf). Eine Unterklasse ruft
## `super` und skaliert danach ihre eigenen Werte.
func _scale_in_place(multipliers: EnemyStatMultipliers, limits: EnemyScalingLimits) -> void:
	hp *= multipliers.hp
	move_speed_px = minf(move_speed_px * multipliers.move_speed, limits.move_speed_px_max)
	xp_reward = maxi(0, roundi(xp_reward * multipliers.xp_reward))


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Eine Unterklasse hängt ihre Werte an. Gegen
## die Items prüft `GameContent`, gegen die Wellen `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("size_px", size_px))
	problems.append_array(ConfigChecks.find_positive_problems("hp", hp))
	problems.append_array(ConfigChecks.find_positive_problems("move_speed_px", move_speed_px))
	problems.append_array(ConfigChecks.find_positive_problems("spawn_cost", spawn_cost))
	if xp_reward < 0:
		problems.append("xp_reward muss mindestens 0 sein (ist %d)." % xp_reward)

	for drop_index in drops.size():
		var drop := drops[drop_index]
		if drop == null:
			problems.append("drops[%d] fehlt." % drop_index)
			continue
		for drop_problem in drop.validate():
			problems.append("drops[%d]: %s" % [drop_index, drop_problem])

	if resistances != null:
		for resistance_problem in resistances.validate():
			problems.append("resistances: %s" % resistance_problem)

	if scaling != null:
		for scaling_problem in scaling.find_problems():
			problems.append("scaling: %s" % scaling_problem)

	var sprite := get_sprite()
	if sprite == null:
		problems.append("sprite fehlt.")
	else:
		for sprite_problem in sprite.validate():
			problems.append("sprite: %s" % sprite_problem)
	return problems
