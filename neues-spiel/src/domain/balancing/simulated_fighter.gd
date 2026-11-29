class_name SimulatedFighter
extends RefCounted
## Die Figur einer Simulation (PRD Balancing-Simulation 2.3, Schritt 1): ihre Endwerte, die Features
## ihrer Schlüsselknoten für den Feuerball und ihre Talente. Talente wirken nur im Dungeon, nicht im
## Boss-Kampf (Entscheidung mit Daniel vom 14.11.2026); Kunstwerk-Effekte tragen die
## Referenzfiguren noch nicht. Nach `create` nie verändert.

## Die Endwerte (Leben, Schaden, Krit, Abklingzeit, Regeneration, Lebensraub).
var final_stats: FinalStats
## Die Features der vergebenen Schlüsselknoten für den Feuerball (Dungeon und Boss-Kampf).
var passive_effects: Array[AbilityUpgradeEffect] = []
## Die Effekte der gewählten Talente des Feuerballs, von Rang 1 aufwärts (nur im Dungeon).
var talent_effects: Array[AbilityUpgradeEffect] = []
## Die IDs der gewählten Talente: Sie bringen ihre Meisterkarten in den Level-up-Pool.
var talent_node_ids: Array[StringName] = []
## Was die Runen im Stab an der Fertigkeit ändern (Dungeon und Boss-Kampf); leer ohne Stab.
var rune_effects: Array[AbilityUpgradeEffect] = []


static func create(
	stats: FinalStats,
	effects: Array[AbilityUpgradeEffect] = [],
	talents: Array[MasteryNodeDef] = []
) -> SimulatedFighter:
	var fighter := SimulatedFighter.new()
	fighter.final_stats = stats
	fighter.passive_effects = effects
	for talent in talents:
		fighter.talent_effects.append_array(talent.effects)
		fighter.talent_node_ids.append(talent.id)
	return fighter


## Die Figur einer Referenzfigur der Balancing-Leiter: dieselben Rechnungen wie für die echte Figur.
static func from_figure(figure: ReferenceCharacterDef, content: GameContent) -> SimulatedFighter:
	var tree := PassiveTree.build(content.passive_tree)
	var fighter := create(
		ReferenceCharacterCalc.compute_stats(figure, content),
		PassiveAllocation.active_effects(tree, figure.passive_nodes),
		ReferenceCharacterCalc.get_talent_nodes(figure, content)
	)
	var loadout := ReferenceCharacterCalc.get_staff_loadout(figure, content)
	if loadout != null:
		fighter.rune_effects = loadout.effects
	return fighter


## Was vor den Upgrades eines Dungeon-Laufs auf den Feuerball wirkt: die Runen, die
## Schlüsselknoten, dann die Talente (wie `GameState.get_mastery_effects`).
func get_fireball_mastery_effects() -> Array[AbilityUpgradeEffect]:
	var effects := get_boss_effects()
	effects.append_array(talent_effects)
	return effects


## Was im Boss-Kampf auf die Fertigkeit wirkt: die Runen, dann die Schlüsselknoten (wie
## `GameState.get_boss_ability_effects`).
func get_boss_effects() -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	effects.append_array(rune_effects)
	effects.append_array(passive_effects)
	return effects
