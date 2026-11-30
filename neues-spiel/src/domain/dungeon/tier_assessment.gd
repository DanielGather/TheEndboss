class_name TierAssessment
extends RefCounted
## Wie gut ein Charakter zu einer Stufe passt (PRD_Dungeon_Skalierung 11 und 14.2): seine Stärke,
## die empfohlene Stärke der Stufe und die Bewertung. Nach `assess` nie verändert.

## Die Stärke des Charakters mit ihren Teilen.
var player: PlayerPowerResult
## Die empfohlene Stärke dieser Stufe.
var recommended_power: float
## Die Bewertung.
var rating: RecommendedPower.Rating


## Bewertet den Charakter (`final_stats`, `reference_stats` ohne Ausrüstung) für diese Stufe des
## Dungeons. Ein Pflichtargument ist der ganze `DungeonContent`: Die Empfehlung braucht seine
## Skalierung, den Resolver, die Power-Configs und die Fähigkeit. `talent_nodes` sind die gewählten
## Talente des Feuerballs (PRD Balancing-Leiter 5.1), `passive_nodes` die vergebenen Knoten des
## Passivbaums (ihre Features zählen wie Talente), `loadout` der Aufbau des Stabs (`null` = ohne).
static func assess(
	content: DungeonContent,
	dungeon: DungeonDef,
	tier: int,
	final_stats: FinalStats,
	reference_stats: FinalStats,
	character_config: CharacterConfig,
	talent_nodes: Array[MasteryNodeDef] = [],
	passive_nodes: Array[PassiveNode] = [],
	loadout: StaffLoadout = null
) -> TierAssessment:
	var assessment := TierAssessment.new()
	assessment.player = PlayerPower.compute(
		final_stats,
		reference_stats,
		content.abilities.fireball,
		character_config,
		content.power,
		talent_nodes,
		passive_nodes,
		loadout
	)
	var resolver := content.create_resolver()
	var recommended_config := resolver.resolve(dungeon, null, tier).recommended_power
	var reference_enemy_id := RecommendedPower.find_reference_enemy_id(
		recommended_config, dungeon, tier
	)
	var reference := resolver.resolve(dungeon, content.get_enemy(reference_enemy_id), tier)
	assessment.recommended_power = RecommendedPower.compute(recommended_config, reference, tier)
	assessment.rating = RecommendedPower.rate(
		assessment.player.power, assessment.recommended_power, recommended_config
	)
	return assessment
