class_name BossDamageRecorder
extends RefCounted
## Zählt im Boss-Kampf den Schaden ins Damage-Meter (PRD Damage-Meter A2, A4, Etappe 4), damit
## `BossArena._deal_damage` nur zwei Zeilen braucht: Vor dem Treffer misst er am getroffenen Ziel
## (Boss, Kettenglied, Käfig, Opferseele, Anker, Schildträger oder das Übungsziel, E13) Leben,
## Schild und die besiegten Ziele (`measure`), danach noch einmal und bucht, was der Treffer
## angerichtet hat (`record`): effektiv = verlorenes Leben plus geschluckter Schild (E4, E12), der
## Rest Overkill, ein Kill, wenn der Kampf danach mehr besiegte Ziele hat. Ein Treffer, der nichts
## ändert (abgewehrt, schon besiegt), zählt nicht. Das Zählwerk ist `BossEncounter.damage_meter`
## (`null` = es wird nicht gezählt), seine Laufzeit die reine Kampfdauer. Nur Statistik: Schaden,
## Lebensraub und `get_damage_dealt` der Arena bleiben, wie sie waren.

## Teile, deren Schaden im Meter als Takt zählt (wie im Dungeon nur Brand und liegender Boden); was
## sonst mit den Takten der Arena kommt (Donnerschlag, Feuertod, Scherbenregen, Zersplittern), zählt
## als Treffer.
const TICK_PARTS: Array[StringName] = [DamageMeterSource.PART_BURN, DamageMeterSource.PART_GROUND]

## Warnt im Debug-Build einmal je Art (Treffer oder Takt), wenn ein Treffer keine Zeile hat
## (`DAMAGE_METER_UNATTRIBUTED`, dann fehlt einer Trefferstelle die Zuordnung). Setzt die Arena.
var warns_unattributed: bool = false

var _encounter: BossEncounter
var _boss: BossCharacter = null
var _practice_target: PracticeTarget = null
var _warned_kinds: Dictionary[bool, bool] = {}


## Für den Kampf `encounter` gegen `boss` oder (ohne Boss) am Übungsziel `practice_target`.
static func create(
	encounter: BossEncounter, boss: BossCharacter, practice_target: PracticeTarget
) -> BossDamageRecorder:
	var recorder := BossDamageRecorder.new()
	recorder._encounter = encounter
	recorder._boss = boss
	recorder._practice_target = practice_target
	return recorder


## Was das Ziel `target_id` gerade aushält; ohne Boss und Übungsziel nichts.
func measure(target_id: int) -> TargetHealth:
	if _boss != null:
		return _boss.get_target_health(target_id)
	if _practice_target != null:
		var state := _practice_target.state
		return TargetHealth.create(state.hp, 0.0, state.defeat_count)
	return TargetHealth.create(0.0, 0.0, 0)


## Bucht den Treffer `roll` am Ziel `target_id` (`before`: `measure` vor dem Treffer;
## `dealt_damage`: sein Schaden mit dem Faktor des Ziels; `is_tick`: ein Takt der Arena).
func record(
	target_id: int, before: TargetHealth, roll: DamageRoll, dealt_damage: float, is_tick: bool
) -> void:
	var tally := _encounter.damage_meter
	if tally == null or roll.damage <= 0.0:
		return
	var taken := TargetHealth.damage_between(before, measure(target_id), dealt_damage)
	if not taken.landed:
		return
	var source := roll.meter_source
	if source == null:
		_warn_unattributed(is_tick)
	var counts_as_tick := is_tick and source != null and TICK_PARTS.has(source.part_id)
	tally.record_hit(
		source,
		taken.get_effective(),
		taken.overkill,
		roll.is_crit,
		counts_as_tick,
		taken.killed,
		_encounter.get_fight_time_ms()
	)


func _warn_unattributed(is_tick: bool) -> void:
	if not warns_unattributed or _warned_kinds.has(is_tick):
		return
	_warned_kinds[is_tick] = true
	var kind := "Takt" if is_tick else "Treffer"
	push_warning("DAMAGE_METER_UNATTRIBUTED: %s im Boss-Kampf ohne Zeile im Damage-Meter" % kind)
