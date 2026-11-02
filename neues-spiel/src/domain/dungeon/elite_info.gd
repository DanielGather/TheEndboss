class_name EliteInfo
extends RefCounted
## Was einen Elite von einem normalen Gegner unterscheidet (PRD_Dungeon_Skalierung 8): seine
## Affixe, die Größe und das Aussehen. Hängt am lebenden Gegner (`DungeonEnemy.elite`); ein
## normaler Gegner hat keins. Nach `create` nie verändert.

## Die Affixe in der Reihenfolge der Wahl (der erste bestimmt die Farbe des Umrisses).
var affixes: Array[AffixDef]
## Faktor für Darstellung und Hitbox (`multipliers.size_scale`).
var size_scale: float
## Das Aussehen (Umriss, Leuchten, Affix-Punkte).
var visual: EliteVisualConfig
## Der gesamte Schaden-Multiplikator des Gegners (Stufe, Zeit, Elite): Er skaliert Explosionen.
var damage_multiplier: float


static func create(
	elite_affixes: Array[AffixDef], config: EliteConfig, total_damage_multiplier: float
) -> EliteInfo:
	var info := EliteInfo.new()
	info.affixes = elite_affixes
	info.size_scale = config.multipliers.size_scale
	info.visual = config.visual
	info.damage_multiplier = total_damage_multiplier
	return info


## Die Farbe des Umrisses: die des ersten Affixes, ohne Affix weiß.
func get_outline_color() -> Color:
	return affixes[0].color if not affixes.is_empty() else Color.WHITE


## Die Explosionen, die beim Tod an dieser Stelle entstehen (eine je Affix mit Todeswirkung).
func create_death_explosions(position: Vector2) -> Array[DeathExplosion]:
	var explosions: Array[DeathExplosion] = []
	for affix in affixes:
		var explosion := affix.effect.create_death_explosion(
			position, damage_multiplier, affix.color
		)
		if explosion != null:
			explosions.append(explosion)
	return explosions
