class_name ActiveModifiers
extends RefCounted
## Die Modifikatoren, die in einem Lauf gelten (Dungeon plus Stufe, PRD_Dungeon_Skalierung 8.4):
## Sie verändern die Werte neuer Gegner, den Director und die Endwerte der Figur im Lauf. Reine
## Funktionen (Regel 5) über die Wirkungen; ohne Modifikatoren ändert nichts etwas. Nach `create`
## nie verändert.

## Die Modifikatoren in der Reihenfolge ihrer Nennung.
var modifiers: Array[DungeonModifierDef] = []


static func create(active: Array[DungeonModifierDef]) -> ActiveModifiers:
	var result := ActiveModifiers.new()
	result.modifiers = active
	return result


func is_empty() -> bool:
	return modifiers.is_empty()


## Verändert die Multiplikatoren dieses Gegners (Leben, Schaden, Tempo, Laser ...).
func apply_to_enemy(enemy_def: EnemyDef, multipliers: EnemyStatMultipliers) -> void:
	for modifier in modifiers:
		for effect in modifier.effects:
			effect.modify_enemy(enemy_def, multipliers)


## Der Faktor für diesen Wert des Directors, das Produkt aller Wirkungen.
func get_director_multiplier(key: ModifierEffect.DirectorKey) -> float:
	var product := 1.0
	for modifier in modifiers:
		for effect in modifier.effects:
			product *= effect.get_director_multiplier(key)
	return product


## Der Faktor auf die Beute (nur Items): 1 plus die Summe der Beute-Boni aller Modifikatoren in
## Prozent, z. B. 25 und 15 ergeben 1,4.
func get_loot_multiplier() -> float:
	var bonus_percent := 0.0
	for modifier in modifiers:
		bonus_percent += modifier.loot_bonus_percent
	return 1.0 + bonus_percent / 100.0


## Multipliziert die Endwerte der Figur (`final_stats`, wird verändert) mit den Faktoren der
## Wirkungen. Gilt nur für den Lauf: Der Aufrufer reicht eine frische Kopie herein, nie den
## Spielstand.
func apply_to_player(final_stats: FinalStats) -> void:
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var factor := 1.0
		for modifier in modifiers:
			for effect in modifier.effects:
				factor *= effect.get_player_multiplier(stat_key)
		final_stats.get_breakdown(stat_key).total *= factor
