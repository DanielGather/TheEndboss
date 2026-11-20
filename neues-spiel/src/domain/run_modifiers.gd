class_name RunModifiers
extends RefCounted
## Was Verbrauchsgüter und Relikte an einem Dungeon-Lauf ändern (PRD_Verbrauchsgueter_
## Verbannen 4.1): vor Laufbeginn aus allen Quellen gebaut (`RunModifiersBuilder`) und dem Lauf
## übergeben; Level-up und Lauf lesen nur diese eine Struktur. Neue Felder haben immer einen
## neutralen Standardwert (0, 1.0, `false`).

## Rerolls zusätzlich zu `UpgradePoolConfig.rerolls_per_run`.
var extra_rerolls: int = 0
## Verbannungen zusätzlich zu `UpgradePoolConfig.base_banishes_per_run`.
var extra_banishes: int = 0
## Level-ups direkt zu Laufbeginn.
var start_level_ups: int = 0
## Zusätzliche Karten je Level-up (Relikte, PRD_Sockel_Praegen 4.3); begrenzt durch
## `UpgradePoolConfig.max_choices_per_level_up`.
var extra_choices: int = 0
## Schadensbonus je Fähigkeit, ADD_PERCENT (0,15 = +15 %), in derselben Summe wie die Upgrades.
var ability_damage_percent: Dictionary[DungeonAbility.Id, float] = {}
## Aufsammelradius für EXP-Orbs und Item-Drops (nicht Truhen), ADD_PERCENT.
var pickup_radius_percent: float = 0.0
## Spätestens beim Level-up auf dieses Level wird eine legendäre Karte angeboten (Gezinkte Karte,
## PRD_Relikte_Katalog 4.1); 0 = aus.
var guaranteed_legendary_by_level: int = 0
## Upgrades auf Stufe 1 zu Laufbeginn (Vorbestimmung, PRD_Relikte_Katalog 4.2).
var start_upgrades: Array[String] = []
## Faktor auf die Chance des Schatz-Goblins je Prüfung (Goblinköder, PRD_Relikte_Katalog 5.1).
var goblin_spawn_chance_mult: float = 1.0
## Faktor auf die Truhen-Chance der Elites (Schatzsucher-Kompass, PRD_Relikte_Katalog 5.2).
var chest_chance_mult: float = 1.0
## Truhen je Lauf über `max_elite_chests_per_run` hinaus.
var extra_chest_cap: int = 0
## Jeder n-te Hauptschuss des Feuerballs wird doppelt geschossen (Zwillingsdocht,
## PRD_Relikte_Katalog 3.1); 0 = aus, kleinster Wert gewinnt.
var twin_wick_every_nth: int = 0
## Rückwärtsschuss mit diesem Anteil am Schaden (Spiegelscherbe, 3.2); 0 = aus.
var mirror_shot_damage: float = 0.0
## Brandboden der Feuerwelle mit diesem Anteil am Wellenschaden je Takt (Aschekrone, 3.3).
var ash_crown_damage: float = 0.0
## Sprung eines Funkens mit diesem Anteil am Treffer (Seelenkette, 3.4).
var spark_chain_damage: float = 0.0
## Faktoren der verfluchten Relikte (PRD_Relikte_Katalog 6), je 1,0 neutral; Boni addieren sich (+30
## % und +25 % ergeben × 1,55). Spawnrate des Directors (`max_enemies` bleibt die Grenze), EXP der
## Orbs, Menge des Materials (nicht Truhen, Relikte, Verbrauchsgüter), Leben aller Gegner (nach der
## Stufen-Skalierung) und max. Leben der Figur (nach der Dungeon-Gewichtung, mindestens 1).
var spawn_rate_mult: float = 1.0
var exp_mult: float = 1.0
var loot_amount_mult: float = 1.0
var enemy_hp_mult: float = 1.0
var max_hp_mult: float = 1.0
## Chance, dass ein getöteter Gegner explodiert (Herz des Vulkans, PRD_Relikte_Katalog 7.1).
var vulcan_explosion_chance: float = 0.0
## Dauer der Zeitlupe alle 60 s in Sekunden (Zeitsand, 7.2); 0 = aus.
var time_sand_duration_s: float = 0.0
## Höchste Heilungsreduktion (Geisterschild, 7.3); 1,0 = keine Grenze, kleinster Wert gewinnt.
var max_healing_reduction: float = 1.0


## Ohne Quellen: alles neutral.
static func create_neutral() -> RunModifiers:
	return RunModifiers.new()


## Je Fähigkeit mit Bonus ein Schadens-Effekt in Prozent (0,17 → 17), der in dieselbe Summe wie die
## Upgrades geht (`AbilityEffectTally.damage_bonus_percent`): × (1 + Upgrades + Relikte).
func get_damage_effects() -> Dictionary[DungeonAbility.Id, DamageBonusEffect]:
	var effects: Dictionary[DungeonAbility.Id, DamageBonusEffect] = {}
	for ability in ability_damage_percent:
		var effect := DamageBonusEffect.new()
		effect.percent = ability_damage_percent[ability] * 100.0
		effects[ability] = effect
	return effects
