class_name SimulatedFighter
extends RefCounted
## Die Figur einer Simulation (PRD Balancing-Simulation 2.3, Schritt 1): ihre Endwerte und die
## Features, die ihr Feuerball im Boss-Kampf trägt (Schlüsselknoten des Passivbaums). Talente
## wirken im Boss-Kampf nicht (Entscheidung mit Daniel vom 14.11.2026), Kunstwerk-Effekte tragen
## die Referenzfiguren noch nicht. Nach `create` nie verändert.

## Die Endwerte (Leben, Schaden, Krit, Abklingzeit, Regeneration, Lebensraub).
var final_stats: FinalStats
## Die Features der vergebenen Schlüsselknoten für den Feuerball.
var passive_effects: Array[AbilityUpgradeEffect] = []


static func create(
	stats: FinalStats, effects: Array[AbilityUpgradeEffect] = []
) -> SimulatedFighter:
	var fighter := SimulatedFighter.new()
	fighter.final_stats = stats
	fighter.passive_effects = effects
	return fighter


## Die Figur einer Referenzfigur der Balancing-Leiter: dieselben Rechnungen wie für die echte Figur.
static func from_figure(figure: ReferenceCharacterDef, content: GameContent) -> SimulatedFighter:
	var tree := PassiveTree.build(content.passive_tree)
	return create(
		ReferenceCharacterCalc.compute_stats(figure, content),
		PassiveAllocation.active_effects(tree, figure.passive_nodes)
	)
