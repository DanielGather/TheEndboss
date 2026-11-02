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
## Die Farbe des Umrisses.
var outline_color: Color
## Der gesamte Schaden-Multiplikator des Gegners (Stufe, Zeit, Elite): Er skaliert Explosionen.
var damage_multiplier: float


static func create(
	elite_affixes: Array[AffixDef], config: EliteConfig, total_damage_multiplier: float
) -> EliteInfo:
	var info := EliteInfo.new()
	info.affixes = elite_affixes
	info.size_scale = config.multipliers.size_scale
	for affix in elite_affixes:
		info.size_scale *= affix.effect.get_elite_size_multiplier()
	info.outline_color = elite_affixes[0].color if not elite_affixes.is_empty() else Color.WHITE
	info.visual = config.visual
	info.damage_multiplier = total_damage_multiplier
	return info


## Der Elite-Look einer Kopie (Affix "Teilend"): derselbe Ring wie beim toten Elite, aber ohne
## Affixe, also ohne Wirkung (keine weitere Teilung, keine Explosion). `child_size_scale` ist die
## Größe der Kopie.
func create_split_look(child_size_scale: float) -> EliteInfo:
	var look := EliteInfo.new()
	look.size_scale = child_size_scale
	look.visual = visual
	look.outline_color = outline_color
	look.damage_multiplier = damage_multiplier
	return look


## Die Farbe des Umrisses: die des ersten Affixes, ohne Affix weiß.
func get_outline_color() -> Color:
	return outline_color


## Der Zustand der Affixe am neuen Gegner (z. B. das Schild); `enemy_hp` ist sein Leben beim
## Spawnen.
func create_runtimes(enemy_hp: float) -> Array[AffixRuntime]:
	var runtimes: Array[AffixRuntime] = []
	for affix in affixes:
		var runtime := affix.effect.create_runtime(enemy_hp, affix.color)
		if runtime != null:
			runtimes.append(runtime)
	return runtimes


## Die Gegner, die der Tod abspaltet (Affix "Teilend").
func create_splits(
	position: Vector2, dead_def: EnemyDef, has_entered_world: bool
) -> Array[SplitSpawn]:
	var splits: Array[SplitSpawn] = []
	for affix in affixes:
		splits.append_array(affix.effect.create_splits(position, dead_def, has_entered_world))
	for split in splits:
		split.look = create_split_look(split.size_scale)
	return splits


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
