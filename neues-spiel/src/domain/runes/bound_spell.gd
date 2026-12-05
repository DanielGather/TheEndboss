class_name BoundSpell
extends RefCounted
## Der gebundene Zauber eines Boss-Stabs, bereit zum Auslösen (PRD Zauber, Auslöser, Runenwörter
## 5.1, 5.2): welcher Zauber, welcher Auslöser (mit Stufe) und was für ihn gilt. Es gibt ihn nur mit
## beiden Runen; ohne Auslöser tut der gebundene Zauber nichts. Er wirkt mit seinen eigenen
## Grundwerten und seinem Element; die Unterstützungs-Runen des Stabs und die Karten des Laufs
## gelten nicht für ihn (Annahme A4), Schlüsselknoten des Passivbaums und Knoten der Berufung nur,
## wo sie zu seinen Tags passen. Seine Talente gibt ihm nur der Dungeon dazu (`DungeonBoundCaster`),
## im Boss-Kampf wirken sie nicht. Nach dem Erzeugen nie verändert.

## Der gebundene Zauber (nie der Hauptzauber).
var ability_id: DungeonAbility.Id
## Die Auslöser-Rune und ihre Stufe (was sie auslöst: `TriggerRuneState`, `DungeonTriggers`,
## `ArenaTriggers`).
var trigger: TriggerRuneDef
var trigger_level: int
## Schlüsselknoten und Knoten der Berufung, die zu seinen Tags passen.
var effects: Array[AbilityUpgradeEffect] = []
## Anteil am Schaden, Dauer von Strahl und Geist.
var config: BoundSpellConfig


static func create(
	bound_ability_id: DungeonAbility.Id,
	trigger_rune: TriggerRuneDef,
	rune_level: int,
	fitting_effects: Array[AbilityUpgradeEffect],
	bound_config: BoundSpellConfig
) -> BoundSpell:
	var bound := BoundSpell.new()
	bound.ability_id = bound_ability_id
	bound.trigger = trigger_rune
	bound.trigger_level = rune_level
	bound.effects = fitting_effects.duplicate()
	bound.config = bound_config
	return bound


## Wem seine Treffer gehören (`AbilityHit.source_ability_id`): seinem Zauber.
func get_source_id() -> StringName:
	return DungeonAbility.get_source_id(ability_id)


## Faktor auf seinen Schaden (`BoundSpellConfig.triggered_damage_percent`).
func get_damage_factor() -> float:
	return config.get_damage_factor()
