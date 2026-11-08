extends WarlockBossTestCase

# Zur Optik der Wut gibt es in der Referenz keinen Test (PRD Warlock-Mechaniken, Abschnitt 5):
# Beim Beginn der Wut meldet der Boss einmal `enraged` mit den Werten der Config, der Körper
# bekommt den Farbton und den Cast mit dem Tempo der Config.

var _enraged_count: int = 0
var _shake_px: float = -1.0
var _shake_ms: float = -1.0


func _record_enrage(shake_px: float, shake_ms: float) -> void:
	_enraged_count += 1
	_shake_px = shake_px
	_shake_ms = shake_ms


## Ein ruhiger Boss, dessen Blitz sofort in den Farbton übergeht (Dauer 0).
func _build_enrage_boss() -> WarlockBoss:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.phases.enrage_screen_shake_ms = 0.0
	gameplay.phases.enrage_screen_shake_px = 6.0
	var boss := build_boss(gameplay)
	boss.enraged.connect(_record_enrage)
	return boss


func test_no_enrage_is_announced_above_the_enrage_ratio() -> void:
	var boss := _build_enrage_boss()
	boss.take_damage(50.0)

	steps(boss, 3)

	assert_eq(_enraged_count, 0)
	assert_eq(body_of(boss)._sprite.modulate, Color.WHITE)


func test_the_enrage_is_announced_once_with_the_values_of_the_config() -> void:
	var boss := _build_enrage_boss()
	boss.take_damage(75.0)

	steps(boss, 5)

	assert_eq(_enraged_count, 1)
	assert_eq(_shake_px, 6.0)
	assert_eq(_shake_ms, 0.0)


func test_the_body_keeps_the_tint_of_the_config_in_the_enrage() -> void:
	var boss := _build_enrage_boss()
	boss.take_damage(75.0)

	steps(boss, 1)

	assert_eq(body_of(boss)._sprite.modulate, Color(1.0, 0.75, 0.75))


func test_the_cast_plays_faster_in_the_enrage() -> void:
	var boss := _build_enrage_boss()
	boss.take_damage(75.0)

	steps(boss, 1)

	assert_eq(boss.get_state().get_animation().state, WarlockAnimation.State.CAST)
	assert_almost_eq(body_of(boss)._sprite.speed_scale, 1.3, 0.0001)
