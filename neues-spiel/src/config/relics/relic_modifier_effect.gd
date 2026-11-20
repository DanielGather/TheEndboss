class_name RelicModifierEffect
extends RelicEffect
## Ein Relikt-Effekt, der einen Wert der `RunModifiers` erhöht (PRD_Sockel_Praegen 4.3): Er addiert
## seinen Wert auf das Ziel. Prozente sind ADD_PERCENT (0,15 = +15 %) und landen in derselben Summe
## wie die Upgrades.

## Welcher Wert der `RunModifiers` erhöht wird.
enum Target {
	## Zusätzliche Karten je Level-up (`extra_choices`).
	EXTRA_CHOICES,
	## Schadensbonus einer Fähigkeit (`ability_damage_percent`, Fähigkeit in `ability`).
	ABILITY_DAMAGE_PERCENT,
	## Aufsammelradius für EXP-Orbs und Item-Drops (`pickup_radius_percent`, nicht Truhen).
	PICKUP_RADIUS_PERCENT,
	## Zusätzliche Rerolls (`extra_rerolls`).
	EXTRA_REROLLS,
	## Zusätzliche Verbannungen (`extra_banishes`).
	EXTRA_BANISHES,
	## Level-ups zu Laufbeginn (`start_level_ups`).
	START_LEVEL_UPS,
	## Spätestens auf diesem Level eine legendäre Karte (`guaranteed_legendary_by_level`, kleinster
	## Wert gewinnt).
	GUARANTEED_LEGENDARY_BY_LEVEL,
	## Upgrade `upgrade_id` auf Stufe 1 zu Laufbeginn (`start_upgrades`).
	START_UPGRADE,
	## Bonus auf den Faktor der Goblin-Chance (`goblin_spawn_chance_mult`).
	GOBLIN_SPAWN_CHANCE_MULT,
	## Bonus auf den Faktor der Truhen-Chance (`chest_chance_mult`).
	CHEST_CHANCE_MULT,
	## Zusätzliche Truhen je Lauf (`extra_chest_cap`).
	EXTRA_CHEST_CAP,
	## Jeder n-te Schuss doppelt (`twin_wick_every_nth`, kleinster Wert gewinnt).
	TWIN_WICK_EVERY_NTH,
	## Rückwärtsschuss (`mirror_shot_damage`).
	MIRROR_SHOT_DAMAGE,
	## Brandboden der Feuerwelle (`ash_crown_damage`).
	ASH_CROWN_DAMAGE,
	## Funkensprung (`spark_chain_damage`).
	SPARK_CHAIN_DAMAGE,
	## Bonus auf die Spawnrate (`spawn_rate_mult`).
	SPAWN_RATE_MULT,
	## Bonus auf die EXP (`exp_mult`).
	EXP_MULT,
	## Bonus auf die Material-Menge (`loot_amount_mult`).
	LOOT_AMOUNT_MULT,
	## Bonus auf das Leben der Gegner (`enemy_hp_mult`).
	ENEMY_HP_MULT,
	## Bonus (meist negativ) auf das max. Leben der Figur (`max_hp_mult`).
	MAX_HP_MULT,
	## Chance auf eine Explosion je Kill (`vulcan_explosion_chance`).
	VULCAN_EXPLOSION_CHANCE,
	## Dauer der Zeitlupe (`time_sand_duration_s`, größter Wert gewinnt).
	TIME_SAND_DURATION,
	## Höchste Heilungsreduktion (`max_healing_reduction`, kleinster Wert gewinnt).
	MAX_HEALING_REDUCTION,
}

## Das Ziel.
@export var target: Target = Target.EXTRA_CHOICES
## Die Fähigkeit (nur bei `ABILITY_DAMAGE_PERCENT`).
@export var ability: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
## Das Upgrade (nur bei `START_UPGRADE`).
@export var upgrade_id: String = ""


## Addiert `amount` auf das Ziel dieser `RunModifiers`.
func apply_to(modifiers: RunModifiers, amount: float) -> void:
	match target:
		Target.EXTRA_CHOICES:
			modifiers.extra_choices += roundi(amount)
		Target.ABILITY_DAMAGE_PERCENT:
			modifiers.ability_damage_percent[ability] = (
				modifiers.ability_damage_percent.get(ability, 0.0) + amount
			)
		Target.PICKUP_RADIUS_PERCENT:
			modifiers.pickup_radius_percent += amount
		Target.EXTRA_REROLLS:
			modifiers.extra_rerolls += roundi(amount)
		Target.EXTRA_BANISHES:
			modifiers.extra_banishes += roundi(amount)
		Target.START_LEVEL_UPS:
			modifiers.start_level_ups += roundi(amount)
		Target.GUARANTEED_LEGENDARY_BY_LEVEL:
			modifiers.guaranteed_legendary_by_level = _smallest(
				modifiers.guaranteed_legendary_by_level, roundi(amount)
			)
		Target.START_UPGRADE:
			if not modifiers.start_upgrades.has(upgrade_id):
				modifiers.start_upgrades.append(upgrade_id)
		Target.GOBLIN_SPAWN_CHANCE_MULT:
			modifiers.goblin_spawn_chance_mult += amount
		Target.CHEST_CHANCE_MULT:
			modifiers.chest_chance_mult += amount
		Target.EXTRA_CHEST_CAP:
			modifiers.extra_chest_cap += roundi(amount)
		Target.TWIN_WICK_EVERY_NTH:
			modifiers.twin_wick_every_nth = _smallest(modifiers.twin_wick_every_nth, roundi(amount))
		Target.MIRROR_SHOT_DAMAGE:
			modifiers.mirror_shot_damage += amount
		Target.ASH_CROWN_DAMAGE:
			modifiers.ash_crown_damage += amount
		Target.SPARK_CHAIN_DAMAGE:
			modifiers.spark_chain_damage += amount
		Target.SPAWN_RATE_MULT:
			modifiers.spawn_rate_mult += amount
		Target.EXP_MULT:
			modifiers.exp_mult += amount
		Target.LOOT_AMOUNT_MULT:
			modifiers.loot_amount_mult += amount
		Target.ENEMY_HP_MULT:
			modifiers.enemy_hp_mult += amount
		Target.MAX_HP_MULT:
			modifiers.max_hp_mult += amount
		Target.VULCAN_EXPLOSION_CHANCE:
			modifiers.vulcan_explosion_chance += amount
		Target.TIME_SAND_DURATION:
			modifiers.time_sand_duration_s = maxf(modifiers.time_sand_duration_s, amount)
		Target.MAX_HEALING_REDUCTION:
			modifiers.max_healing_reduction = minf(modifiers.max_healing_reduction, amount)


## Der kleinere von zwei Werten, wobei 0 „aus“ heißt.
static func _smallest(current: int, candidate: int) -> int:
	return candidate if current == 0 else mini(current, candidate)
