class_name UnlockedAbilities
extends RefCounted
## Die freigeschalteten Fähigkeiten eines Dungeon-Laufs: Feuerwelle, Flammenmantel und
## Meteorschauer mit ihrem Takt und ihren Ansichten (`updateUnlockedAbilities` in TheIdle). Aus der
## Welt herausgelöst, damit sie Platz für weitere Fähigkeiten behält. Die Welt gibt je Bild den
## Stand der Figur und der Upgrades (`AbilityFrame`) und wendet die gelieferten Treffer an; die
## Klasse selbst kennt weder Welt noch Spielstand. Zustand eines Laufs.

## Radius des Flammenmantels in diesem Bild, 0 ohne Mantel (für die Anfälligkeit der Gegner darin).
var cloak_radius_px: float = 0.0

var _abilities: DungeonAbilitiesConfig
var _limits: UpgradeLimits
var _firewave: AreaPulseAbility = null
var _flame_cloak: AreaPulseAbility = null
var _meteor_shower: MeteorShowerAbility = null
var _firewave_view: FirewaveView
var _flame_cloak_view: FlameCloakView
var _meteor_shower_view: MeteorShowerView


static func create(
	abilities: DungeonAbilitiesConfig,
	limits: UpgradeLimits,
	firewave_view: FirewaveView,
	flame_cloak_view: FlameCloakView,
	meteor_shower_view: MeteorShowerView
) -> UnlockedAbilities:
	var unlocked := UnlockedAbilities.new()
	unlocked._abilities = abilities
	unlocked._limits = limits
	unlocked._firewave_view = firewave_view
	unlocked._flame_cloak_view = flame_cloak_view
	unlocked._meteor_shower_view = meteor_shower_view
	return unlocked


## Legt die Fähigkeiten an, die gewählte Upgrades freischalten (`unlockAbility`), jede einmal.
func unlock(unlocked_ids: Array[DungeonAbility.Id]) -> void:
	if unlocked_ids.has(DungeonAbility.Id.FIREWAVE) and _firewave == null:
		_firewave = AreaPulseAbility.new()
	if unlocked_ids.has(DungeonAbility.Id.FLAME_CLOAK) and _flame_cloak == null:
		_flame_cloak = AreaPulseAbility.new()
	if unlocked_ids.has(DungeonAbility.Id.METEOR_SHOWER) and _meteor_shower == null:
		_meteor_shower = MeteorShowerAbility.new()


## Ist diese Fähigkeit in diesem Lauf freigeschaltet? Der Feuerball ist es immer.
func is_unlocked(ability_id: DungeonAbility.Id) -> bool:
	match ability_id:
		DungeonAbility.Id.FIREWAVE:
			return _firewave != null
		DungeonAbility.Id.FLAME_CLOAK:
			return _flame_cloak != null
		DungeonAbility.Id.METEOR_SHOWER:
			return _meteor_shower != null
	return ability_id == DungeonAbility.BASE_ABILITY


## Ein Schritt aller freigeschalteten Fähigkeiten: je ihr Takt. Gibt alle Treffer dieses Bildes
## zurück, die die Welt wie die des Feuerballs anwendet. `enemies` sind die Ziele nach den Treffern
## des Feuerballs.
func advance(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	_firewave_view.advance(delta_ms)
	if _firewave != null:
		hits.append_array(_advance_firewave(delta_ms, enemies, frame))
	if _flame_cloak != null:
		hits.append_array(_advance_flame_cloak(delta_ms, enemies, frame))
	if _meteor_shower != null:
		hits.append_array(_advance_meteor_shower(delta_ms, enemies, frame))
	return hits


## Die freigeschalteten Fähigkeiten nach dem Feuerball, jede mit ihren aktuellen Zahlen (dieselben
## Stats wie im Kampf, Regel 9), in der Reihenfolge der Freischaltung.
func build_infos(frame: AbilityFrame) -> Array[AbilityInfo]:
	var infos: Array[AbilityInfo] = []
	if _firewave != null:
		infos.append(AbilityInfo.from_firewave(_compute_firewave(frame), _firewave.get_cooldown()))
	if _flame_cloak != null:
		infos.append(
			AbilityInfo.from_flame_cloak(_compute_flame_cloak(frame), _flame_cloak.get_cooldown())
		)
	if _meteor_shower != null:
		infos.append(
			AbilityInfo.from_meteor_shower(
				_compute_meteor_shower(frame), _meteor_shower.get_cooldown()
			)
		)
	return infos


## Die Feuerwelle: ein Puls im Takt, auf Stufe 5 gefolgt von einem zweiten.
func _advance_firewave(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var stats := _compute_firewave(frame)
	var damage := FireballCombatStats.create(
		stats.damage_per_pulse, stats.crit_chance, stats.crit_damage, 0.0
	)
	var pulse := _firewave.advance(
		delta_ms,
		stats.cooldown_ms,
		frame.player_position,
		stats.radius_px,
		enemies,
		damage,
		frame.rng
	)
	if pulse != null:
		_firewave_view.show_pulse(pulse)
		hits.append_array(pulse.hits)
		if frame.run_bonuses.firewave_second_wave_delay_ms > 0.0:
			_firewave.schedule_follow_up(frame.run_bonuses.firewave_second_wave_delay_ms)
	var follow_up := _firewave.advance_follow_up(
		delta_ms, frame.player_position, stats.radius_px, enemies, damage, frame.rng
	)
	if follow_up != null:
		_firewave_view.show_pulse(follow_up)
		hits.append_array(follow_up.hits)
	return hits


## Der Meteorschauer: Schwünge in Spielernähe mit den Werten der Upgrades ("Meteorschwarm",
## "größerer Radius", "mehr Schaden"), Schaden am Basiswert von `attack_damage` (Regel 9).
func _advance_meteor_shower(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var hits := _meteor_shower.advance(
		delta_ms,
		_compute_meteor_shower(frame),
		_abilities.meteor_shower,
		frame.player_position,
		frame.world_size,
		enemies,
		frame.rng
	)
	_meteor_shower_view.show_zones(_meteor_shower.get_zones())
	return hits


## Der Flammenmantel: passive Aura, tickt unabhängig vom Feuerball; ihr Radius wächst mit
## "größerer Radius" (`FlameCloakStats` mit den Effekten, die für ihn gelten).
func _advance_flame_cloak(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var stats := _compute_flame_cloak(frame)
	_flame_cloak_view.show_aura(frame.player_position, stats.radius_px)
	cloak_radius_px = stats.radius_px
	var pulse := _flame_cloak.advance(
		delta_ms,
		stats.tick_interval_ms,
		frame.player_position,
		stats.radius_px,
		enemies,
		FireballCombatStats.create(
			stats.damage_per_tick, stats.crit_chance, stats.crit_damage, 0.0
		),
		frame.rng
	)
	var hits: Array[AbilityHit] = []
	if pulse != null:
		hits.append_array(pulse.hits)
	return hits


func _compute_firewave(frame: AbilityFrame) -> FirewaveStats:
	return FirewaveStats.compute(
		_abilities.firewave,
		frame.character_stats,
		frame.effects_for.call(DungeonAbility.Id.FIREWAVE),
		_limits
	)


func _compute_flame_cloak(frame: AbilityFrame) -> FlameCloakStats:
	return FlameCloakStats.compute(
		_abilities.flame_cloak,
		frame.character_stats,
		frame.effects_for.call(DungeonAbility.Id.FLAME_CLOAK),
		_limits
	)


func _compute_meteor_shower(frame: AbilityFrame) -> MeteorShowerStats:
	return MeteorShowerStats.compute(
		_abilities.meteor_shower,
		frame.character_stats,
		frame.effects_for.call(DungeonAbility.Id.METEOR_SHOWER),
		_limits
	)
