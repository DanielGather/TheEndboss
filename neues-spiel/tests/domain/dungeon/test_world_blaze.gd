extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 5.2): die Verschmelzung zweiter Stufe Weltenbrand aus Feuersturm und
# Meteorschauer.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const PLAYER: Vector2 = Vector2(1500, 1000)

var _abilities: DungeonAbilitiesConfig


func before_each() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _frame() -> AbilityFrame:
	return AbilityFrame.create(
		AbilityStatsFixture.build_baseline_stats(),
		func(_ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]: return [],
		AbilityEffectTally.new(),
		PLAYER,
		Vector2(3000, 2000),
		RandomNumberGenerator.new()
	)


class ZoneProbe:
	extends UnlockedAbilitiesDisplay
	var zones: Array[HazardZone] = []
	var tint: Color = Color(0, 0, 0, 0)
	var storm_shown: bool = false

	func show_meteor_zones(
		shown: Array[HazardZone], _alpha: float = 1.0, warning_tint: Color = Color(0, 0, 0, 0)
	) -> void:
		zones = shown
		tint = warning_tint

	func show_firestorm(
		_center: Vector2, _radius_px: float, _scale_factor: float, _delta_ms: float, _peak: bool
	) -> void:
		storm_shown = true


func test_the_blaze_keeps_the_storm_and_drops_its_meteors_inside_the_storm_area() -> void:
	var probe := ZoneProbe.new()
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new(), probe)
	unlocked.sync([DungeonAbility.Id.WORLD_BLAZE] as Array[DungeonAbility.Id])

	unlocked.advance(16.0, [] as Array[TargetCandidate], _frame())

	assert_true(unlocked.is_unlocked(DungeonAbility.Id.WORLD_BLAZE))
	assert_true(probe.storm_shown)
	assert_eq(probe.zones.size(), 8)
	assert_eq(probe.tint, _abilities.world_blaze.accent_color)
	# Der Wirbel erbt den größeren Radius seiner Vorgänger (wie beim Feuersturm).
	var storm := _abilities.firestorm
	var storm_radius := maxf(
		storm.radius_px, maxf(_abilities.firewave.radius_px, _abilities.flame_cloak.radius_px)
	)
	var outer := storm_radius * storm.pulse_scale
	var inner := storm_radius * _abilities.world_blaze.inner_radius_ratio
	for zone in probe.zones:
		var distance := zone.position.distance_to(PLAYER)
		assert_between(distance, inner - 0.01, outer + 0.01)


func test_the_blaze_shows_up_in_the_ability_list_with_its_meteors() -> void:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.sync([DungeonAbility.Id.WORLD_BLAZE] as Array[DungeonAbility.Id])

	var infos := unlocked.build_infos(_frame())

	assert_eq(infos.size(), 1)
	assert_eq(infos[0].ability_id, DungeonAbility.Id.WORLD_BLAZE)
	assert_eq(infos[0].strikes_per_spawn, 8)
	assert_gt(infos[0].pulse_damage, 0.0)


func test_the_fusion_needs_the_firestorm_and_the_meteor_shower() -> void:
	var option := _abilities.get_upgrade("world_blaze")

	assert_true(option.is_fusion())
	assert_eq(option.fusion_requires_ids, PackedStringArray(["firestorm", "unlock_meteor_shower"]))
	assert_true(option.effect.unlocks(DungeonAbility.Id.WORLD_BLAZE))
	assert_eq(_abilities.world_blaze.validate(), [] as Array[String])
