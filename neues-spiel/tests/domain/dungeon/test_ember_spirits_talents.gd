extends GutTest

# Neu (PRD Talentbäume der Zauber 7.3, Etappe 11): die Glutgeister-Talente der Ränge 1 bis 3
# (Glutkrallen, Langlebig; Jagdfieber, Brandopfer, Schutzgeist; Weiterjagen, Trauerglut,
# Geisterwacht). Die erwarteten Werte kommen aus den Feldern der Effekte und der echten Config der
# Glutgeister.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const FRAME_MS: float = 100.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const ATTACK_DAMAGE: float = 10.0
const TOLERANCE: float = 0.0001

var _config: EmberSpiritsConfig
var _spell: EmberSpiritsStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberSpiritsConfig


func before_each() -> void:
	_spell = EmberSpiritsStartSpell.create(_config, 0)
	_spell.is_main = true
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


## Die Werte der Glutgeister mit diesen Talenten; `crit_chance` 0 (Treffer ohne Zufall).
func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)
	return AbilityStats.compute(
		_config, character, [] as Array[AbilityUpgradeEffect], null, talents
	)


func _enemy(id: String, offset: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, ORIGIN + offset, 10.0)


func _lead(
	frames: int, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		hits.append_array(_spell.lead(FRAME_MS, ORIGIN, enemies, stats, _rng))
	return hits


## Bis zum nächsten Angriffstakt (höchstens `max_frames` Bilder): wie viele Bilder es brauchte.
func _frames_to_attack(
	enemies: Array[TargetCandidate], stats: EffectiveAbilityStats, max_frames: int = 40
) -> int:
	_spell.take_started_casts()
	for frame in max_frames:
		_spell.lead(FRAME_MS, ORIGIN, enemies, stats, _rng)
		if _spell.take_started_casts() > 0:
			return frame + 1
	return -1


func _death(id: String, at: Vector2) -> EnemyDeath:
	var death := EnemyDeath.create(at, null)
	death.enemy_id = id
	death.source_ability_id = AbilityHit.SOURCE_EMBER_SPIRITS
	return death


func _hits_on(hits: Array[AbilityHit], target_id: String) -> Array[AbilityHit]:
	var on_target: Array[AbilityHit] = []
	for hit in hits:
		if hit.target_id == target_id:
			on_target.append(hit)
	return on_target


## Glutkrallen: +10 % Schaden je Stoß.
func test_ember_claws_raise_the_damage_of_a_strike() -> void:
	var claws := DamageBonusEffect.new()
	claws.percent = 10.0
	var plain := _stats([] as Array[AbilityUpgradeEffect])
	var clawed := _stats([claws] as Array[AbilityUpgradeEffect])
	var hits := _lead(1, [_enemy("a", Vector2(100, 0))] as Array[TargetCandidate], clawed)
	assert_almost_eq(hits[0].amount, plain.damage_per_hit * 1.1, TOLERANCE)


## Langlebig: Ein Geist lebt ein Drittel länger (12 → 16 s); ohne Talent ist er nach 12 s fort.
func test_long_lived_spirits_live_a_third_longer() -> void:
	var long_lived := SpiritLifetimeEffect.new()
	long_lived.lifetime_percent = 100.0 / 3.0
	var none: Array[TargetCandidate] = []
	_lead(121, none, _stats([] as Array[AbilityUpgradeEffect]))
	assert_false(_spell.get_pack().is_alive(0), "ohne Talent nach 12 s erloschen")
	before_each()
	var stats := _stats([long_lived] as Array[AbilityUpgradeEffect])
	_lead(121, none, stats)
	assert_true(_spell.get_pack().is_alive(0))
	_lead(40, none, stats)
	assert_false(_spell.get_pack().is_alive(0), "nach 16 s erloschen")


## Jagdfieber: Tötet ein Stoß sein Ziel, kommt der nächste Takt 25 % früher (900 statt 1.200 ms),
## einmal je Takt.
func test_hunting_fever_brings_the_next_attack_forward() -> void:
	var fever := HuntingFeverEffect.new()
	fever.speedup_percent = 25.0
	var enemies: Array[TargetCandidate] = [
		_enemy("a", Vector2(100, 0)), _enemy("b", Vector2(0, 90))
	]
	var frames_by_talent: Array[int] = []
	for with_fever: bool in [false, true]:
		before_each()
		var talents: Array[AbilityUpgradeEffect] = []
		if with_fever:
			talents.append(fever)
		var stats := _stats(talents)
		_lead(1, enemies, stats)
		_spell.note_deaths([_death("a", ORIGIN), _death("b", ORIGIN)] as Array[EnemyDeath])
		frames_by_talent.append(_frames_to_attack(enemies, stats))
	assert_eq(frames_by_talent, [12, 9] as Array[int])


## Brandopfer: Jeder Stoß macht 40 % mehr und kostet den Geist 1 s Lebenszeit.
func test_burnt_offering_trades_lifetime_for_damage() -> void:
	var offering := BurntOfferingEffect.new()
	offering.cost_ms = 1000.0
	offering.damage_percent = 40.0
	var plain := _stats([] as Array[AbilityUpgradeEffect])
	var stats := _stats([offering] as Array[AbilityUpgradeEffect])
	var hits := _lead(1, [_enemy("a", Vector2(100, 0))] as Array[TargetCandidate], stats)
	assert_almost_eq(hits[0].amount, plain.damage_per_hit * 1.4, TOLERANCE)
	var none: Array[TargetCandidate] = []
	_lead(107, none, stats)
	assert_true(_spell.get_pack().is_alive(0), "nach 10,8 s lebt er noch")
	_lead(2, none, stats)
	assert_false(_spell.get_pack().is_alive(0), "nach 11 s statt 12 s erloschen")


## Schutzgeist: Gegner höchstens 100 px von der Figur werden 50 px von ihr weggestoßen.
func test_guardian_spirit_pushes_close_enemies_away() -> void:
	var guardian := GuardianSpiritEffect.new()
	guardian.radius_px = 100.0
	guardian.push_px = 50.0
	var enemies: Array[TargetCandidate] = [
		_enemy("near", Vector2(0, 80)), _enemy("far", Vector2(150, 0))
	]
	var hits := _lead(1, enemies, _stats([guardian] as Array[AbilityUpgradeEffect]))
	assert_almost_eq(_hits_on(hits, "near")[0].push, Vector2(0, 50), Vector2(TOLERANCE, TOLERANCE))
	assert_eq(_hits_on(hits, "far")[0].push, Vector2.ZERO)


## Weiterjagen: Nach dem Kill eines Stoßes stößt der Geist im nächsten Bild auf den nächsten Gegner
## im Umkreis 120 um den Toten, mit 50 %; dieser Kill jagt nicht weiter.
func test_hunt_on_strikes_the_next_enemy_after_a_kill() -> void:
	var hunt_on := HuntOnEffect.new()
	hunt_on.radius_px = 120.0
	hunt_on.damage_percent = 50.0
	var stats := _stats([hunt_on] as Array[AbilityUpgradeEffect])
	var dead_at := ORIGIN + Vector2(100, 0)
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_lead(1, enemies, stats)
	_spell.note_deaths([_death("a", dead_at)] as Array[EnemyDeath])
	var after: Array[TargetCandidate] = [_enemy("b", Vector2(200, 0)), _enemy("c", Vector2(300, 0))]
	var hits := _lead(1, after, stats)
	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "b")
	assert_almost_eq(hits[0].amount, stats.damage_per_hit * 0.5, TOLERANCE)
	_spell.note_deaths([_death("b", ORIGIN + Vector2(200, 0))] as Array[EnemyDeath])
	assert_true(_lead(1, after, stats).is_empty(), "der Kill des zweiten Stoßes jagt nicht weiter")


## Trauerglut: Erlischt ein Geist (der zweite nach 6 s), stoßen die Geister eine Weile 15 % stärker
## (hier 2 s statt der 5 s des Baums, damit kein weiterer Geist dazwischen erlischt).
func test_mourning_ember_strengthens_the_others_after_a_burnout() -> void:
	var mourning := MourningEmberEffect.new()
	mourning.damage_percent = 15.0
	mourning.duration_ms = 2000.0
	mourning.max_stacks = 3
	var stats := _stats([mourning] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var before_burnout := _lead(60, enemies, stats)
	var after_burnout := _lead(12, enemies, stats)
	assert_almost_eq(before_burnout[-1].amount, stats.damage_per_hit, TOLERANCE)
	assert_almost_eq(after_burnout[-1].amount, stats.damage_per_hit * 1.15, TOLERANCE)
	var later := _lead(14, enemies, stats)
	assert_almost_eq(later[-1].amount, stats.damage_per_hit, TOLERANCE, "nach 2 s vorbei")


## Geisterwacht: je lebendem Geist (auch ausgelösten) 3 % weniger Schaden, höchstens 15 %; nur am
## Hauptzauber.
func test_spirit_ward_lowers_the_damage_per_spirit() -> void:
	var ward := SpiritWardEffect.new()
	ward.percent_per_spirit = 3.0
	ward.max_percent = 15.0
	var stats := _stats([ward] as Array[AbilityUpgradeEffect])
	_lead(1, [] as Array[TargetCandidate], stats)
	assert_almost_eq(_spell.get_damage_taken_factor(0), 1.0 - 2.0 * 0.03, TOLERANCE)
	assert_almost_eq(_spell.get_damage_taken_factor(1), 1.0 - 3.0 * 0.03, TOLERANCE)
	assert_almost_eq(_spell.get_damage_taken_factor(10), 0.85, TOLERANCE)
	_spell.is_main = false
	assert_eq(_spell.get_damage_taken_factor(0), 1.0)


## Alle Treffer der Talente gehören den Glutgeistern (Herdenführer) und tragen ihr Feuer.
func test_talent_hits_belong_to_the_spirits_and_burn() -> void:
	var hunt_on := HuntOnEffect.new()
	var stats := _stats([hunt_on] as Array[AbilityUpgradeEffect])
	_lead(1, [_enemy("a", Vector2(100, 0))] as Array[TargetCandidate], stats)
	_spell.note_deaths([_death("a", ORIGIN + Vector2(100, 0))] as Array[EnemyDeath])
	var hits := _lead(1, [_enemy("b", Vector2(150, 0))] as Array[TargetCandidate], stats)
	assert_eq(hits.size(), 1)
	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_EMBER_SPIRITS)
	assert_eq(hits[0].element, Element.Kind.FIRE)
