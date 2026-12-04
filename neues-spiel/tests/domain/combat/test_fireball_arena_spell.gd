extends GutTest
# PRD Kettenblitz/Pulsschlag 4.2, Etappe 1: Der Feuerball als `ArenaSpell` (`FireballArenaSpell`)
# liest alles live aus seiner Salve (`BossFireballVolley`). Erwartet aus der `fireball_config.tres`
# nachgerechnet (`Cooldown.calculate_cooldown_ms` mal Faktor der Schlüsselknoten).

const CONFIG: FireballConfig = preload("res://src/config/fireball_config.tres")

var _volley: BossFireballVolley
var _spell: FireballArenaSpell


func before_each() -> void:
	_volley = BossFireballVolley.create(CONFIG)
	_spell = FireballArenaSpell.create(_volley)


func test_the_fireball_is_an_arena_spell() -> void:
	assert_true(_spell is ArenaSpell)


func test_ready_until_the_cooldown_starts() -> void:
	assert_true(_spell.can_cast())

	_spell.start_cooldown(0.0)

	assert_false(_spell.can_cast())
	assert_false(_volley.can_throw(), "dieselbe Abklingzeit wie die Salve")
	assert_same(_spell.get_cooldown(), _volley.get_cooldown())


func test_the_cooldown_duration_comes_from_the_config_and_the_reduction() -> void:
	var expected := Cooldown.calculate_cooldown_ms(CONFIG.base_cooldown_s, 0.2)
	assert_almost_eq(_spell.get_cooldown_duration_ms(0.2), expected, 0.001)
	assert_eq(_spell.get_base_cooldown_s(), CONFIG.base_cooldown_s)


func test_a_boost_set_later_still_counts() -> void:
	var boost := BossFireballBoost.new()
	boost.cooldown_multiplier = 0.5
	_volley.boost = boost

	var expected := Cooldown.calculate_cooldown_ms(CONFIG.base_cooldown_s, 0.0) * 0.5
	assert_almost_eq(_spell.get_cooldown_duration_ms(0.0), expected, 0.001)
