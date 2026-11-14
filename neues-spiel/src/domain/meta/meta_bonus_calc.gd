class_name MetaBonusCalc
extends RefCounted
## Die Boni der verteilten Meilenstein-Punkte (PRD Account-Meilensteine 4.5): je Wert die Punkte mal
## `value_per_point`. Ergebnis ist ein `StatBlock` mit flachen Boni, die die Endwerte wie Ausrüstung
## addieren (`StatCalculator.compute_stats`).


## Der flache Bonus je Charakterwert. Ein Wert ohne Punkte oder ohne Bonus in der Config hat 0.
static func compute_bonus(
	invested_points: Dictionary[Stats.StatKey, int], pool: MetaBonusPoolConfig
) -> StatBlock:
	var bonus := StatBlock.new()
	for stat in invested_points:
		var definition := pool.get_bonus(stat)
		if definition == null:
			continue
		bonus.set_value(stat, invested_points[stat] * definition.value_per_point)
	return bonus
