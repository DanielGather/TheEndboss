extends GutTest

# Zum Strahlenkreuz (PRD Warlock-Mechaniken, Abschnitt 10) gibt es keine Referenz in TheIdle: alle
# Tests sind neu, die Erwartung von Hand gerechnet. Treffer: nur beim Drehen, nicht in Vorwarnung
# und beim Verblassen, nicht im inneren Schutzradius, mit Schutz nach einem Treffer, mehrere
# Strahlen zugleich als einer. Zeitachse (Schritte zu 100 ms, Abklingzeit 1 s, Zauber im 10.
# Schritt): Das Drehen beginnt im Schritt 33, dauert bis Schritt 92, das Verblassen die Schritte 93
# bis 95, in 96 ist alles vorbei. Startwinkel 0, Uhrzeigersinn, Strahlbreite 28 (halbe Breite 14),
# Figur Radius 18.

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const CENTER: Vector2 = Vector2(900.0, 506.5)
const STEP_MS: float = 100.0
const FIRST_ACTIVE_STEP: int = 33
const FIRST_FADE_STEP: int = 93

var _config: WarlockRotatingBeamsConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	_config = WarlockRotatingBeamsConfig.new()
	_config.cooldown_s = 1.0
	_config.damage_per_hit = 20.0
	_config.randomize_start_angle = false
	_config.random_direction = false
	# Feste Zeitachse der Tests: 6 s Drehung, ohne Richtungswechsel (eigene Tests unten).
	_config.active_sec = 6.0
	_config.change_direction = false
	_rng = RandomNumberGenerator.new()
	_rng.seed = 1


## Der Schaden in jedem der ersten `step_count` Schritte (Index 0 = Schritt 1).
func _damages(
	player: CircleHitbox, step_count: int, boss_position: Vector2 = CENTER
) -> Array[float]:
	var ability := RotatingBeamsAbility.create(_config)
	var damages: Array[float] = []
	for step in step_count:
		var tick := ability.advance(
			STEP_MS, boss_position, player, ARENA, 1.0, 1.0, true, true, _rng
		)
		damages.append(tick.damage_to_player)
	return damages


func _total(damages: Array[float], from_step: int = 1, to_step: int = 999) -> float:
	var total := 0.0
	for step in range(from_step, mini(to_step, damages.size()) + 1):
		total += damages[step - 1]
	return total


func _on_first_beam(distance: float = 200.0) -> CircleHitbox:
	return CircleHitbox.create(CENTER + Vector2(distance, 0.0), 18.0)


func test_a_beam_hits_the_player_in_its_way_when_the_beams_start_to_turn() -> void:
	var damages := _damages(_on_first_beam(), FIRST_ACTIVE_STEP)

	assert_eq(damages[FIRST_ACTIVE_STEP - 1], 20.0)


func test_there_is_no_damage_before_the_beams_turn() -> void:
	# Teleport, Bodenkreis, Erscheinen und Vorwarnung: Die Figur steht auf dem Startstrahl.
	var damages := _damages(_on_first_beam(), FIRST_ACTIVE_STEP - 1)

	assert_eq(_total(damages), 0.0)


func test_there_is_no_damage_while_the_beams_fade() -> void:
	# Nach 6 s stehen die Strahlen bei 285, 15, 105 und 195 Grad. Die Figur steht 200 weit auf dem
	# Strahl bei 285 Grad, ab dem Verblassen kommt kein Schaden mehr.
	var on_faded_beam := CircleHitbox.create(
		CENTER + Vector2.from_angle(deg_to_rad(285.0)) * 200.0, 18.0
	)

	var damages := _damages(on_faded_beam, 96)

	assert_eq(_total(damages, FIRST_FADE_STEP), 0.0)


func test_the_damage_comes_from_the_config() -> void:
	_config.damage_per_hit = 33.0

	var damages := _damages(_on_first_beam(), FIRST_ACTIVE_STEP)

	assert_eq(damages[FIRST_ACTIVE_STEP - 1], 33.0)


func test_the_safe_radius_around_the_boss_does_no_damage() -> void:
	# Der Strahl beginnt bei 40. Eine Figur (Radius 18) mit der Mitte bei 20 reicht bis 38: Es bleiben
	# 2 Abstand. Mit der Mitte bei 25 reicht sie bis 43 und berührt den Strahl.
	var inside := _damages(_on_first_beam(20.0), FIRST_ACTIVE_STEP)
	var touching := _damages(_on_first_beam(25.0), FIRST_ACTIVE_STEP)

	assert_eq(inside[FIRST_ACTIVE_STEP - 1], 0.0)
	assert_eq(touching[FIRST_ACTIVE_STEP - 1], 20.0)


func test_a_player_staying_in_a_beam_is_hit_again_after_the_hit_cooldown() -> void:
	# Sehr breite Strahlen decken die Figur lange: Treffer im Schritt 33, danach alle 500 ms (alle fünf
	# Schritte): 38, 43, ...
	_config.beam_width_px = 2000.0

	var damages := _damages(_on_first_beam(), 44)

	assert_eq(damages[32], 20.0, "Schritt 33")
	assert_eq(_total(damages, 34, 37), 0.0, "Schutz")
	assert_eq(damages[37], 20.0, "Schritt 38")
	assert_eq(_total(damages, 39, 42), 0.0)
	assert_eq(damages[42], 20.0, "Schritt 43")


func test_the_hit_cooldown_comes_from_the_config() -> void:
	_config.beam_width_px = 2000.0
	_config.hit_cooldown_sec = 0.2

	var damages := _damages(_on_first_beam(), 36)

	assert_eq(damages[32], 20.0, "Schritt 33")
	assert_eq(damages[33], 0.0)
	assert_eq(damages[34], 20.0, "Schritt 35")


func test_several_beams_at_once_count_as_one_hit() -> void:
	# Bei dieser Breite überdecken alle vier Strahlen die Figur zugleich.
	_config.beam_width_px = 2000.0

	var damages := _damages(_on_first_beam(), FIRST_ACTIVE_STEP)

	assert_eq(damages[FIRST_ACTIVE_STEP - 1], 20.0)


func test_the_beams_stand_on_the_boss_where_ever_it_is() -> void:
	var boss_position := Vector2(400.0, 300.0)
	var player := CircleHitbox.create(boss_position + Vector2(200.0, 0.0), 18.0)

	var damages := _damages(player, FIRST_ACTIVE_STEP, boss_position)

	assert_eq(damages[FIRST_ACTIVE_STEP - 1], 20.0)


func test_there_is_no_safe_place_in_the_corner_of_the_arena() -> void:
	# Die Strahlen reichen über die halbe Diagonale hinaus, und in 6 s überstreichen sie jeden Winkel.
	var corner := CircleHitbox.create(Vector2(20.0, 20.0), 18.0)

	var damages := _damages(corner, 96)

	assert_gt(_total(damages), 0.0)
	assert_eq(_total(damages, 1, FIRST_ACTIVE_STEP - 1), 0.0)
