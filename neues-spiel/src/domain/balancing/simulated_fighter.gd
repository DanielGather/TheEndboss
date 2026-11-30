class_name SimulatedFighter
extends RefCounted
## Die Figur einer Simulation (PRD Balancing-Simulation 2.3, Schritt 1): ihre Endwerte, die Features
## ihrer Schlüsselknoten für den Feuerball und ihre Talente. Talente wirken nur im Dungeon, nicht im
## Boss-Kampf (Entscheidung mit Daniel vom 14.11.2026); Kunstwerk-Effekte tragen die
## Referenzfiguren noch nicht. Nach `create` nie verändert.

## Die Endwerte (Leben, Schaden, Krit, Abklingzeit, Regeneration, Lebensraub).
var final_stats: FinalStats
## Alle Effekte der vergebenen Knoten des Passivbaums, ohne Filter nach Tags.
var passive_effects: Array[AbilityUpgradeEffect] = []
## Die Tags der Fertigkeit des Stabs: Von den Effekten des Baums bekommt sie nur, was dazu passt.
var start_ability_tags: int = AbilityStats.ALL_TAGS
## Die Effekte der gewählten Talente des Feuerballs, von Rang 1 aufwärts (nur im Dungeon).
var talent_effects: Array[AbilityUpgradeEffect] = []
## Die IDs der gewählten Talente: Sie bringen ihre Meisterkarten in den Level-up-Pool.
var talent_node_ids: Array[StringName] = []
## Wählt die Figur im Dungeon Level-up-Karten? Aus = sie kämpft den ganzen Lauf nur mit dem, was
## sie mitbringt (für Messungen, bei denen das Kartenglück sonst alles überdeckt).
var takes_cards: bool = true
## Was die Runen im Stab an der Fertigkeit ändern (Dungeon und Boss-Kampf); leer ohne Stab.
var rune_effects: Array[AbilityUpgradeEffect] = []
## Die Grenzen der Upgrades (wie in der Arena: Der Schaden fällt durch die Preise der Runen nie
## unter den Mindestanteil). `null` = ohne Grenzen.
var upgrade_limits: UpgradeLimits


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
	var start_ability_id := DungeonAbility.BASE_ABILITY
	if loadout != null:
		fighter.rune_effects = loadout.effects
		start_ability_id = loadout.get_start_ability_id()
	if content.dungeon != null:
		fighter.start_ability_tags = content.dungeon.abilities.get_ability_tags()[start_ability_id]
		fighter.upgrade_limits = content.dungeon.dungeon_config.upgrade_limits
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
	effects.append_array(AbilityStats.filter_by_tags(passive_effects, start_ability_tags))
	return effects


## Was der Passivbaum einer anderen Fähigkeit des Laufs mit diesen Tags gibt (vor ihren Karten).
func get_passive_effects_for_tags(ability_tags: int) -> Array[AbilityUpgradeEffect]:
	return AbilityStats.filter_by_tags(passive_effects, ability_tags)
