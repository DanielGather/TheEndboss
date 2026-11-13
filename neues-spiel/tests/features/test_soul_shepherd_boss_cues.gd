extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 10): Ansagen und Töne des
# Seelenhirten. Der Boss meldet eine Ansage (`announced`) beim Portal einer Opferseele, beim Beginn
# einer Seelenernte, wenn sich der Käfig schließt, bei der Warnung der Seelenflut und beim Beginn
# des Berserkers („Berserker!“, Entscheidung mit Daniel); abgeschaltet meldet er keine. Töne:
# Portal, Ankunft der Seele, zerstörter Anker, Käfig schließt, Einschlag, Zauber fast voll (ab 80 %
# von Ernte oder Berserker), dazu die vorhandenen Ereignisse Zauberbeginn (Ernte, Käfig), Warnung
# der Wand (Flut) und Wut (Berserker).

const BossScene = preload("res://src/features/boss_arena/soul_shepherd_boss.tscn")
const STEP_MS: float = 100.0
const PLAYER: Vector2 = Vector2(400.0, 800.0)
const PROBED_EVENTS: Array[SoundEvent.Id] = [
	SoundEvent.Id.SOUL_PORTAL,
	SoundEvent.Id.SOUL_ARRIVED,
	SoundEvent.Id.ANCHOR_DESTROYED,
	SoundEvent.Id.CAGE_CLOSED,
	SoundEvent.Id.CAGE_BLAST,
	SoundEvent.Id.CAST_ALMOST_FULL,
	SoundEvent.Id.BOSS_CAST,
	SoundEvent.Id.BOSS_WALL_WARNING,
	SoundEvent.Id.BOSS_ENRAGE,
]

var _announcements: Array[String] = []


func before_each() -> void:
	_announcements.clear()
	AudioTestHelper.install_probe(PROBED_EVENTS)


func after_each() -> void:
	AudioTestHelper.restore()


func _build_boss(
	gameplay: SoulShepherdGameplayConfig, ui: SoulShepherdUiConfig = null
) -> SoulShepherdBoss:
	var boss := BossScene.instantiate() as SoulShepherdBoss
	boss.gameplay_config = gameplay
	if ui != null:
		boss.ui_config = ui
	add_child_autofree(boss)
	boss.rng = SoulShepherdFixture.seeded()
	boss.announced.connect(_announcements.append)
	boss.begin(SoulShepherdFixture.START)
	return boss


func _steps(boss: SoulShepherdBoss, count: int, point: Vector2 = PLAYER) -> void:
	for step in count:
		boss.advance(STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE)


func _voices(event: SoundEvent.Id) -> int:
	return AudioTestHelper.count_voices(event)


# --- Opferseele ---


func test_a_portal_announces_the_soul_and_plays_the_portal_once() -> void:
	var boss := _build_boss(SoulShepherdFixture.fast_soul_gameplay_config())

	_steps(boss, 1)
	assert_eq(_announcements, ["Opferseele!"] as Array[String])
	assert_eq(_voices(SoundEvent.Id.SOUL_PORTAL), 1)
	_steps(boss, 1)

	assert_eq(_announcements, ["Opferseele!"] as Array[String], "nur beim Öffnen")
	assert_eq(_voices(SoundEvent.Id.SOUL_PORTAL), 1)


func test_an_arriving_soul_plays_its_sound() -> void:
	var boss := _build_boss(SoulShepherdFixture.fast_soul_gameplay_config())
	_steps(boss, 1)
	assert_eq(_voices(SoundEvent.Id.SOUL_ARRIVED), 0)

	_steps(boss, 3)

	assert_eq(_voices(SoundEvent.Id.SOUL_ARRIVED), 1)


func test_switched_off_announcements_stay_silent_but_the_sounds_play() -> void:
	var ui := SoulShepherdUiConfig.new()
	ui.announcements_enabled = false
	var boss := _build_boss(SoulShepherdFixture.fast_soul_gameplay_config(), ui)

	_steps(boss, 1)

	assert_eq(_announcements, [] as Array[String])
	assert_eq(_voices(SoundEvent.Id.SOUL_PORTAL), 1)


# --- Seelenernte ---


func test_the_harvest_announces_and_destroyed_anchors_and_a_full_cast_sound() -> void:
	# Ernte I: 24 s Zauber, „fast voll“ ab 80 % (19,2 s).
	var boss := _build_boss(SoulShepherdFixture.harvest_gameplay_config())
	boss.take_damage(90.0)

	_steps(boss, 1)
	assert_eq(_announcements, ["Seelenernte – zerstöre die Anker!"] as Array[String])
	assert_eq(_voices(SoundEvent.Id.BOSS_CAST), 1)
	_steps(boss, 20)
	for target in boss.get_targets():
		if target.kind == CombatTarget.Kind.ANCHOR:
			boss.take_damage_on(target.target_id, 100.0)
			break
	_steps(boss, 1)
	assert_eq(_voices(SoundEvent.Id.ANCHOR_DESTROYED), 1)
	assert_eq(_voices(SoundEvent.Id.BOSS_CAST), 1, "nur zu Beginn der Ernte")
	while boss.get_state().get_harvest().get_cast_progress() < 0.79:
		_steps(boss, 1)
	assert_eq(_voices(SoundEvent.Id.CAST_ALMOST_FULL), 0)
	_steps(boss, 2)

	assert_eq(_voices(SoundEvent.Id.CAST_ALMOST_FULL), 1)


# --- Knochengefängnis ---


func test_the_cage_casts_then_closes_with_an_announcement_and_blasts() -> void:
	# Phase 2 ab dem ersten Schritt; Ansage bei 8 s, Käfig bei 9 s, Einschlag 4,5 s später.
	var boss := _build_boss(SoulShepherdFixture.cage_gameplay_config())
	boss.take_damage(90.0)

	_steps(boss, 80)
	assert_eq(_voices(SoundEvent.Id.BOSS_CAST), 1)
	assert_eq(_announcements, [] as Array[String])
	_steps(boss, 10)
	assert_eq(_announcements, ["Gefangen!"] as Array[String])
	assert_eq(_voices(SoundEvent.Id.CAGE_CLOSED), 1)
	_steps(boss, 5)
	_steps(boss, 40, PLAYER + Vector2(300.0, 0.0))

	assert_eq(_voices(SoundEvent.Id.CAGE_BLAST), 1)
	assert_eq(_announcements, ["Gefangen!"] as Array[String], "nur beim Schließen")
	assert_eq(_voices(SoundEvent.Id.CAGE_CLOSED), 1)


# --- Seelenflut ---


func test_the_flood_announces_with_the_wall_warning() -> void:
	var boss := _build_boss(SoulShepherdFixture.flood_gameplay_config())
	boss.take_damage(180.0)
	_steps(boss, 179)
	assert_eq(_announcements, [] as Array[String])

	_steps(boss, 1)
	assert_eq(_announcements, ["Seelenflut!"] as Array[String])
	_steps(boss, 5)

	assert_eq(_announcements, ["Seelenflut!"] as Array[String], "nur beim Beginn der Warnung")
	assert_eq(_voices(SoundEvent.Id.BOSS_WALL_WARNING), 1)


# --- Berserker ---


func test_the_berserk_announces_enrages_and_warns_when_almost_full() -> void:
	# Beginn nach 1 s, Zauber 8 s, „fast voll“ ab 6,4 s.
	var boss := _build_boss(SoulShepherdFixture.berserk_gameplay_config(1.0))

	_steps(boss, 10)
	assert_eq(_announcements, ["Berserker!"] as Array[String])
	assert_eq(_voices(SoundEvent.Id.BOSS_ENRAGE), 1)
	_steps(boss, 63)
	assert_eq(_voices(SoundEvent.Id.CAST_ALMOST_FULL), 0)
	_steps(boss, 2)

	assert_eq(_voices(SoundEvent.Id.CAST_ALMOST_FULL), 1)
