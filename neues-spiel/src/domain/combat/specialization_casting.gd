class_name SpecializationCasting
extends RefCounted
## Was die Meisterschaften am Werfen des Start-Zaubers über den Lauf mitzählen (PRD Berufungen und
## Passivbaum 5.4, `CastSpecializationRule`): jeder n-te Wurf stärker, Krit-Chance je Treffer ohne
## Krit bis zum nächsten Krit, EP-Kugeln verkürzen die laufende Abklingzeit (höchstens so viele je
## Sekunde), ein Geschoss ohne Treffer erstattet einen Teil (höchstens einmal je Wurf). Der
## Dungeon-Zaubernde und der der Arena nutzen es gleich; die Zahlen kommen als Werte, die Wirkung
## (Werte des Wurfs, Abklingzeit) führt der Zaubernde aus. Ohne Regel ändert es nichts. Zustand
## eines Laufs oder Kampfs.

var _rule: CastSpecializationRule = CastSpecializationRule.new()
var _cast_count: int = 0
var _crit_chance_bonus: float = 0.0
var _refunded_this_cast: bool = false
## Wann (Laufzeit in ms) die gezählten EP-Kugeln der laufenden Sekunde begannen, und wie viele.
var _orb_window_start_ms: float = -INF
var _orbs_in_window: int = 0


## Mit dieser Summe der Regeln (`SpecializationRules.casting`; `null` = keine).
static func create(rule: CastSpecializationRule) -> SpecializationCasting:
	var casting := SpecializationCasting.new()
	if rule != null:
		casting._rule = rule
	return casting


## Faktor auf den Schaden des nächsten Wurfs (jeder n-te stärker); zählt noch nicht.
func get_next_damage_factor() -> float:
	var every := _rule.every_nth_cast
	if every <= 0 or (_cast_count + 1) % every != 0:
		return 1.0
	return 1.0 + _rule.nth_cast_damage_percent / 100.0


## Zusätzliche Krit-Chance des nächsten Wurfs (0,02 = 2 Punkte).
func get_crit_chance_bonus() -> float:
	return _crit_chance_bonus


## Ein Wurf ist losgegangen: Er zählt für den n-ten, und Fehlschüsse dürfen wieder erstatten.
func count_cast() -> void:
	_cast_count += 1
	_refunded_this_cast = false


## Ein Treffer des Start-Zaubers: Ein Krit setzt die zusätzliche Krit-Chance zurück, ein Treffer
## ohne Krit erhöht sie (höchstens bis zur sicheren Krit-Chance).
func note_hit(is_crit: bool) -> void:
	if is_crit:
		_crit_chance_bonus = 0.0
		return
	_crit_chance_bonus = minf(1.0, _crit_chance_bonus + _rule.crit_chance_per_non_crit)


## `count` eingesammelte EP-Kugeln zur Laufzeit `now_ms`: um so viele Millisekunden verkürzt sich
## die laufende Abklingzeit (`full_cooldown_ms` = volle Abklingzeit eines Wurfs). Höchstens
## `xp_orb_max_per_s` Kugeln je Sekunde zählen.
func take_orb_reduction_ms(count: int, full_cooldown_ms: float, now_ms: float) -> float:
	if count <= 0 or _rule.xp_orb_cooldown_percent <= 0.0:
		return 0.0
	if now_ms - _orb_window_start_ms >= 1000.0:
		_orb_window_start_ms = now_ms
		_orbs_in_window = 0
	var counted := mini(count, _rule.xp_orb_max_per_s - _orbs_in_window)
	_orbs_in_window += counted
	return full_cooldown_ms * _rule.xp_orb_cooldown_percent / 100.0 * counted


## Ein Geschoss hat nichts getroffen: um so viele Millisekunden verkürzt sich die laufende
## Abklingzeit (einmal je Wurf, danach 0).
func take_miss_refund_ms(full_cooldown_ms: float) -> float:
	if _rule.miss_refund_percent <= 0.0 or _refunded_this_cast:
		return 0.0
	_refunded_this_cast = true
	return full_cooldown_ms * _rule.miss_refund_percent / 100.0


## Dieselben Werte des Dungeons mit dem Faktor des n-ten Wurfs und der zusätzlichen Krit-Chance
## (nur, wenn der Wurf kritisch treffen darf).
func adapt_ability_stats(stats: EffectiveAbilityStats) -> EffectiveAbilityStats:
	var factor := get_next_damage_factor()
	if factor == 1.0 and _crit_chance_bonus <= 0.0:
		return stats
	var adapted := stats.with_damage_factor(factor)
	if stats.trade_shape.allows_crit():
		adapted.crit_chance = minf(1.0, stats.crit_chance + _crit_chance_bonus)
	return adapted


## Dieselben Werte der Arena wie `adapt_ability_stats`; `allows_crit`: darf er kritisch treffen?
func adapt_combat_stats(stats: SpellCombatStats, allows_crit: bool) -> SpellCombatStats:
	var factor := get_next_damage_factor()
	if factor == 1.0 and _crit_chance_bonus <= 0.0:
		return stats
	var crit_chance := stats.crit_chance
	if allows_crit:
		crit_chance = minf(1.0, crit_chance + _crit_chance_bonus)
	var adapted := SpellCombatStats.create(
		stats.damage * factor, crit_chance, stats.crit_damage, stats.cooldown_reduction
	)
	adapted.area_scale = stats.area_scale
	return adapted
