class_name SplitSpawn
extends RefCounted
## Ein Gegner, der beim Tod eines Elites mit dem Affix "Teilend" entsteht (PRD_Dungeon_Skalierung
## 8.2): welcher, wo, mit wie viel Leben und in welcher Größe. Die Welt spawnt ihn als normalen
## Gegner mit dem Ring des Elites (`look`), aber ohne Affixe: es gibt keine Kettenteilung.
## Nach `create` nie verändert.

## Welcher Gegner (`EnemyDef.id`), derselbe wie der tote.
var enemy_id: String
## Wo er erscheint.
var position: Vector2
## Sein Leben.
var hp: float
## Der Faktor seiner Größe.
var size_scale: float
## Der Elite-Look der Kopie (Ring in der Farbe des toten Elites, ohne Wirkung); null = sieht aus
## wie ein normaler Gegner.
var look: EliteInfo = null
## Stand der tote Gegner schon in der Welt? Dann steht auch dieser dort.
var has_entered_world: bool


static func create(
	split_enemy_id: String,
	split_position: Vector2,
	split_hp: float,
	split_size_scale: float,
	split_has_entered_world: bool
) -> SplitSpawn:
	var split := SplitSpawn.new()
	split.enemy_id = split_enemy_id
	split.position = split_position
	split.hp = split_hp
	split.size_scale = split_size_scale
	split.has_entered_world = split_has_entered_world
	return split
