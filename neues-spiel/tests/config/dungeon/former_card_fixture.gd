class_name FormerCardFixture
extends RefCounted
## Die drei Karten, die seit PRD Stäbe/Runen/Passivbaum (Etappe 5) keine Level-up-Karten mehr sind
## (Mehrfachschuss, Feuerring, Durchschlag; jetzt Unterstützungs-Runen), mit ihren alten Werten.
## Die Oberflächen-Tests brauchen weiter eine seltene Karte mit zwei Stufen und eine ohne Bild, und
## die Effekt-Klassen dahinter leben in den Runen weiter.

const MULTI_SHOT_ID: String = "multi_shot"
const PIERCING_ID: String = "fireball_piercing"
const RING_ID: String = "fireball_directional_ring"


## Die echte Option dieser ID oder, für die drei früheren Karten, ihr Nachbau.
static func get_option(
	abilities: DungeonAbilitiesConfig, option_id: String
) -> AbilityUpgradeOption:
	match option_id:
		MULTI_SHOT_ID:
			return build_multi_shot()
		PIERCING_ID:
			return build_piercing()
		RING_ID:
			return build_ring()
	return abilities.get_upgrade(option_id)


## Mehrfachschuss: selten, zwei Stufen, je zwei Geschosse im Fächer (±30°, dann ±60°).
static func build_multi_shot() -> AbilityUpgradeOption:
	var option := _build(MULTI_SHOT_ID, "Mehrfachschuss", _fan(30.0), 2)
	option.later_stack_effects = [_fan(60.0)] as Array[AbilityUpgradeEffect]
	option.required_tags = AbilityTag.Tag.PROJECTILE
	return option


## Durchschlag: selten, drei Stufen, je ein Gegner mehr.
static func build_piercing() -> AbilityUpgradeOption:
	var piercing := PiercingEffect.new()
	piercing.additional_hits = 1
	return _build(PIERCING_ID, "Durchschlag", piercing, 3)


## Feuerring: selten, vier Stufen.
static func build_ring() -> AbilityUpgradeOption:
	var ring := DirectionalRingEffect.new()
	ring.tier_angles_deg = [
		PackedFloat64Array([45.0, -45.0]),
		PackedFloat64Array([90.0, -90.0]),
		PackedFloat64Array([135.0, -135.0]),
		PackedFloat64Array([180.0]),
	]
	return _build(RING_ID, "Feuerring", ring, 4)


static func _fan(angle_offset_deg: float) -> AdditionalProjectilesEffect:
	var fan := AdditionalProjectilesEffect.new()
	fan.count = 2
	fan.angle_offset_deg = angle_offset_deg
	return fan


static func _build(
	option_id: String, label: String, effect: AbilityUpgradeEffect, max_picks: int
) -> AbilityUpgradeOption:
	var option := AbilityUpgradeOption.new()
	option.id = option_id
	option.label = label
	option.description = label
	option.scope = AbilityUpgradeOption.Scope.FIREBALL
	option.effect = effect
	option.rarity = UpgradeRarity.Rarity.RARE
	option.max_picks_per_run = max_picks
	return option
