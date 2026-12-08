class_name SkillDamageBreakdown
extends RefCounted
## Woher der Schaden pro Treffer der Fertigkeit des Stabs kommt: der Angriffsschaden und jede
## Quelle, die ihn ändert, dazu der Treffer im Dungeon und im Boss-Kampf. Die Rechnung ist die von
## `AbilityStats.compute` (Dungeon) und `BossFireballBoost` (Boss); ein Test hält beide gleich.
## Kritische Treffer und Wirkungen, die erst im Kampf entstehen, stecken nicht darin. Nach `build`
## nie verändert. Reine Funktionen (Regel 5).

const PERCENT: float = 100.0

## Name der Fertigkeit.
var skill_name: String
## Der Grundwert des Angriffsschadens (Stab), ohne die Prozente von Ausrüstung und Passivbaum.
var attack_damage: float
## Prozente auf den Angriffsschaden aus Ausrüstung, Rahmen und Passivbaum (12 = +12 %); sie zählen
## in die Summe der Zuschläge (PRD Schadensrechnung wie in PoE, Daniel 07.12.).
var attack_increased_percent: float = 0.0
## Die Prozent-Knoten (Berufung, Schlüsselknoten) als eigener Faktor in Prozent (6 = ×1,06); sie
## stecken schon in `attack_damage`.
var attack_more_percent: float = 0.0
## Der Stab, von dem der Grundwert des Angriffsschadens kommt; `null`, wenn keiner genannt ist.
var staff: StaffItemDef
## Die Quellen, die den Schaden ändern, in der Reihenfolge der Anzeige.
var sources: Array[SkillDamageSource] = []

var _base_damage: float
var _damage_scale: float
var _min_damage_factor: float = 0.0
var _spell_damage_factor: float = 1.0


## `limits` sind die Grenzen der Upgrades (`null` = ohne): Mit ihnen fällt der Schaden durch die
## Preise der Runen nie unter den Mindestanteil. Quellen ohne Wirkung auf den Schaden fallen weg.
static func build(
	name: String,
	ability_def: AbilityDef,
	character_stats: AbilityCharacterStats,
	all_sources: Array[SkillDamageSource],
	limits: UpgradeLimits = null,
	staff_def: StaffItemDef = null
) -> SkillDamageBreakdown:
	var breakdown := SkillDamageBreakdown.new()
	breakdown.skill_name = name
	breakdown.staff = staff_def
	breakdown.attack_damage = character_stats.attack_damage
	breakdown.attack_increased_percent = character_stats.attack_increased_percent
	breakdown.attack_more_percent = character_stats.attack_more_percent
	breakdown._base_damage = ability_def.get_base_damage(character_stats.attack_damage_baseline)
	breakdown._damage_scale = character_stats.get_damage_scale()
	breakdown._spell_damage_factor = ability_def.base_damage_factor
	if limits != null:
		breakdown._min_damage_factor = limits.min_damage_factor
	for source in all_sources:
		if source.has_damage():
			breakdown.sources.append(source)
	return breakdown


## Der Grundwert des Stabs ohne den Faktor der Prozent-Knoten (Daniel 08.12.).
func get_staff_damage() -> float:
	return attack_damage / (1.0 + attack_more_percent / PERCENT)


## Der Faktor der Prozent-Knoten (Berufung, Schlüsselknoten), 1 = keiner.
func get_more_factor() -> float:
	return 1.0 + attack_more_percent / PERCENT


## Die Summe aller Zuschläge in Prozent; `in_dungeon` zählt die Quellen mit, die nur dort wirken.
func get_damage_percent(in_dungeon: bool) -> float:
	var percent := attack_increased_percent
	for source in _counting(in_dungeon):
		percent += source.damage_percent
	return percent


## Der Faktor auf den Schaden aus Zuschlägen und Preisen (wie `AbilityEffectTally`).
func get_damage_factor(in_dungeon: bool) -> float:
	var price_factor := 1.0
	for source in _counting(in_dungeon):
		price_factor *= source.price_factor
	return maxf(_min_damage_factor, (1.0 + get_damage_percent(in_dungeon) / PERCENT) * price_factor)


## Der Schaden eines Treffers im Dungeon, vor einem Krit (`AbilityStats.compute`).
func get_dungeon_hit() -> float:
	var flat_damage := 0.0
	for source in sources:
		flat_damage += source.flat_damage
	return (_base_damage + flat_damage) * _damage_scale * get_damage_factor(true)


## Der Schaden eines Treffers im Boss-Kampf, vor einem Krit: der Angriffsschaden mal dem Faktor
## der Quellen, die dort wirken (`BossFireballBoost`), mal dem Schadensfaktor des Zaubers
## (`base_damage_factor`, wie die Arena-Zauber; Feuerball 1, Frostlanze 2,2).
func get_boss_hit() -> float:
	return attack_damage * get_damage_factor(false) * _spell_damage_factor


func _counting(in_dungeon: bool) -> Array[SkillDamageSource]:
	var counting: Array[SkillDamageSource] = []
	for source in sources:
		if in_dungeon or not source.is_dungeon_only:
			counting.append(source)
	return counting
