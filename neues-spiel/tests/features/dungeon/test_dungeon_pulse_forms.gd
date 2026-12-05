extends DungeonWorldTestCase

# Neu (PRD Talentbäume der Zauber 6, Etappe 6): die Formen und späten Talente des Pulsschlags
# auf dem Weg durch den `DungeonSpellcaster` und den `DungeonBoundCaster` (wartende Pulse,
# Heilung von Zähes Feuer, Standhaft im Schadensfaktor der Figur). Die Rechenregeln prüfen
# test_pulse_forms.gd und test_pulse_late_talents.gd.

const STAFF: String = "staff-pulse-forms"
const FRAME_MS: float = 16.0
## Genug Bilder für jeden wartenden Puls (Zwillingspuls 0,25 s, Mittelschlag 0,15 s).
const MAX_FRAMES: int = 60
const WORLD_SIZE: Vector2 = Vector2(3000.0, 3000.0)

var _world: DungeonWorld = null


func before_each() -> void:
	super.before_each()
	without_waves()


## Ein Boss-Stab mit `main` als Hauptzauber und `bound` im Bindungsplatz hinter dem Krit-Auslöser;
## die Talente des Pulsschlags mit `kills` und den gewählten Optionen `chosen`.
func _start_with(main: StringName, bound: StringName, kills: int, chosen: Array[int]) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_set := StaffRuneSet.create(main, no_supports).with_bound_skill(bound).with_trigger(
		&"trigger_crit", 1
	)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set}
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"pulse": AbilityMasteryProgress.create(&"pulse", kills, chosen)
	}
	start_game_with(
		(
			save
			. with_meta_progression(
				save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
			)
			. with_ability_mastery(mastery)
		)
	)
	_world = build_world()
	_world.run_frame(FRAME_S)


## `count` Gegner direkt an der Figur.
func _crowd(count: int) -> Array[TargetCandidate]:
	var figure := _world.get_player().position
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, figure + Vector2(10.0, 0.0), 0.0))
	return enemies


## Ein freigegebener Wurf des Hauptzaubers, wie ihn die Cast-Animation einreiht.
func _queue_cast() -> void:
	var caster := _world._caster
	var strike := DungeonSpellcaster.PendingStrike.new()
	strike.origin = _world.get_player().position
	strike.stats = caster.compute_stats(_world._ability_character_stats)
	caster._pending_strikes.append(strike)


## Die Treffer des Pulsschlags je Bild, `frames` Bilder lang (ohne Takte; ein ausgelöster
## gebundener Zauber hat seine eigene Quelle).
func _hits_per_frame(targets: Array[TargetCandidate], frames: int) -> Array[int]:
	var counts: Array[int] = []
	for _frame in frames:
		var pulse_hits := 0
		for hit in _world._caster.advance(FRAME_MS, targets, WORLD_SIZE, false):
			if hit.source_ability_id == AbilityHit.SOURCE_PULSE and not hit.is_burn:
				pulse_hits += 1
		counts.append(pulse_hits)
	return counts


## Zwillingspuls als Hauptzauber: Der zweite Puls kommt erst nach seinem Abstand, nicht im Bild des
## Wurfs.
func test_the_twin_pulse_of_the_main_spell_strikes_again_later() -> void:
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL, 3500, [0, 0, 0, 2])
	var twin := (
		game_content.mastery.get_tree(&"pulse").ranks[3].options[2].effects[0] as TwinPulseEffect
	)
	_queue_cast()

	var counts := _hits_per_frame(_crowd(1), MAX_FRAMES)

	assert_eq(counts[0], 1, "der erste Puls im Bild des Wurfs")
	var later := counts.slice(1)
	assert_eq(later.count(1), 1, "genau ein weiterer Puls")
	assert_almost_eq((later.find(1) + 1) * FRAME_MS, twin.delay_ms, FRAME_MS)


## Zähes Feuer am Hauptzauber: Der Puls heilt die Figur um den Anteil je getroffenem Gegner.
func test_tough_fire_heals_the_figure() -> void:
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL, 8000, [0, 0, 0, 0, 0, 2])
	var tough := (
		game_content.mastery.get_tree(&"pulse").ranks[5].options[2].effects[0] as ToughFireEffect
	)
	var vitals := _world._vitals
	vitals.hp = vitals.max_hp / 2.0
	var before := vitals.hp
	_queue_cast()

	_hits_per_frame(_crowd(3), 1)

	assert_almost_eq(
		vitals.hp - before, vitals.max_hp * 3.0 * tough.heal_percent_per_enemy / 100.0, 0.001
	)


## Standhaft am Hauptzauber: Gegner im Radius senken den Schaden an der Figur.
func test_steadfast_lowers_the_damage_taken_by_the_figure() -> void:
	_start_with(
		AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL, 15000, [0, 0, 0, 0, 0, 0, -1, 0]
	)
	var steadfast := (
		game_content.mastery.get_tree(&"pulse").ranks[7].options[0].effects[0] as SteadfastEffect
	)

	_world._caster.cast(FRAME_MS, _crowd(3), _world._ability_character_stats, _world._vitals, false)

	assert_almost_eq(
		_world._vitals.damage_taken_factor, 1.0 - 3.0 * steadfast.percent_per_enemy / 100.0, 0.0001
	)


## Der gebundene Pulsschlag mit Implosion: Sein Mittelschlag kommt nach dem Puls über den
## `DungeonBoundCaster`.
func test_the_bound_pulse_strikes_its_center_later() -> void:
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_PULSE, 3500, [0, 0, 0, 1])
	var bound := _world._caster.get_bound()
	var targets := _crowd(1)
	var character_stats := _world._ability_character_stats
	bound.fire_at_figure()

	var counts: Array[int] = []
	for _frame in MAX_FRAMES:
		bound.cast(FRAME_MS, targets, character_stats)
		counts.append(bound.advance(FRAME_MS, targets, WORLD_SIZE, false).size())

	assert_eq(counts[0], 1, "der Puls")
	assert_eq(counts.slice(1).count(1), 1, "genau ein Mittelschlag")
