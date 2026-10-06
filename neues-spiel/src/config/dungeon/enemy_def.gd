@abstract class_name EnemyDef
extends Resource
## Basis aller Gegner des Dungeons (`EnemyDef` in enemyTypes.ts in TheIdle, PRD 6.1). In der
## Referenz ist es ein Typ mit `archetype` ("melee" | "ranged" | "mage") und optionalen Feldern
## je Art (`contactDamage?`, `arrowDamage?`, `laserDamage?` ...); hier hat jede Art eine eigene
## Klasse mit Pflichtfeldern (Regel 4): `MeleeEnemyDef`, `RangedEnemyDef`, `MageEnemyDef`. Eine
## Instanz der Basis gibt es nie. Eigene, vom Auto-Kampf und vom Boss unabhängige Balance-Achse,
## jeder Wert einzeln editierbar (Regel 8). Die Sprites hängen direkt am Gegner (`sprite` der
## Unterklasse) statt über `animatedSpriteId` an einer Tabelle.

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

@export_group("Beute")
## Items, die der Gegner beim Tod fallen lassen kann. Leere Liste = er lässt nichts fallen.
@export var drops: Array[ItemDropDef] = []

## Die Sprites dieses Gegners (je Art ein eigener Typ in der Unterklasse).
@abstract func get_sprite() -> EnemySpriteDef

## Ein lebender Gegner dieser Art für den Lauf (`EnemyHorde.spawn`): Jede Art erzeugt ihre eigene
## Klasse (`MeleeDungeonEnemy` ...), der Lauf fragt nie nach der Art. `walk_start_ms` ist die
## Startzeit im Walk-Clip.
@abstract func spawn_enemy(enemy_id: int, position: Vector2, walk_start_ms: float) -> DungeonEnemy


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
	if xp_reward < 0:
		problems.append("xp_reward muss mindestens 0 sein (ist %d)." % xp_reward)

	for drop_index in drops.size():
		var drop := drops[drop_index]
		if drop == null:
			problems.append("drops[%d] fehlt." % drop_index)
			continue
		for drop_problem in drop.validate():
			problems.append("drops[%d]: %s" % [drop_index, drop_problem])

	var sprite := get_sprite()
	if sprite == null:
		problems.append("sprite fehlt.")
	else:
		for sprite_problem in sprite.validate():
			problems.append("sprite: %s" % sprite_problem)
	return problems
