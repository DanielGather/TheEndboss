extends GutTest

# Zum Zusammenspiel aller drei Angriffe (Fehlermeldung von Daniel: "ab irgendeinem Punkt hat der
# Boss nicht mehr geschossen") gibt es keine Referenz in TheIdle. Wand und Strahlenkreuz warten
# aufeinander und liefen im Wechsel ohne Pause, sodass die Arkankugel nie startete. Schritte zu
# 100 ms, die echten Abklingzeiten (Kugel 2 s, Wand 8 s, Kreuz 16 s, Wut ×0,5).

const STEP_MS: float = 100.0


func _real_attacks_gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 2.0
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.cooldown_s = 8.0
	gameplay.sweep_wall.starts_ready = true
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.cooldown_s = 16.0
	gameplay.rotating_beams.active_sec = 10.0
	gameplay.rotating_beams.change_direction = false
	return gameplay


## Wie oft die Kugel in `step_count` Schritten zu zaubern beginnt.
func _count_orb_casts(boss: WarlockBossState, step_count: int) -> int:
	var casts := 0
	var was_casting := false
	var player := CircleHitbox.create(Vector2(1700.0, 950.0), 18.0)
	for step in step_count:
		WarlockBossFixture.step(boss, STEP_MS, player)
		var is_casting := boss.get_attacks().orbs.is_casting()
		casts += 1 if is_casting and not was_casting else 0
		was_casting = is_casting
	return casts


func test_the_boss_keeps_shooting_orbs_in_the_enrage_between_wall_and_beams() -> void:
	var boss := WarlockBossFixture.build(_real_attacks_gameplay())
	boss.take_damage(75.0)

	var casts := _count_orb_casts(boss, 3000)

	assert_gt(casts, 50, "in 300 s kommen deutlich mehr als 50 Kugeln")


func test_the_boss_keeps_shooting_orbs_in_phase_two_between_wall_and_beams() -> void:
	var boss := WarlockBossFixture.build(_real_attacks_gameplay())
	boss.take_damage(40.0)

	var casts := _count_orb_casts(boss, 3000)

	assert_gt(casts, 20)


func test_in_the_enrage_wall_and_beams_both_come_and_overlap_with_the_real_cooldowns() -> void:
	# Mit den Abklingzeiten der Wut (Wand 4 s, Kreuz 8 s): Das Kreuz läuft 12 s, die Wand ist
	# währenddessen wieder bereit und beginnt in der Wut mitten im Kreuz.
	var boss := WarlockBossFixture.build(_real_attacks_gameplay())
	boss.take_damage(75.0)
	var player := CircleHitbox.create(Vector2(1700.0, 950.0), 18.0)
	var walls := 0
	var beams := 0
	var overlaps := 0
	var wall_was_active := false
	var beams_were_active := false
	for step in 3000:
		WarlockBossFixture.step(boss, STEP_MS, player)
		var attacks := boss.get_attacks()
		var wall_is_active := attacks.wall.is_active()
		var beams_are_active := attacks.beams.is_active()
		walls += 1 if wall_is_active and not wall_was_active else 0
		beams += 1 if beams_are_active and not beams_were_active else 0
		overlaps += 1 if wall_is_active and beams_are_active else 0
		wall_was_active = wall_is_active
		beams_were_active = beams_are_active

	assert_gt(walls, 3)
	assert_gt(beams, 3)
	assert_gt(overlaps, 0, "Wand und Kreuz überschneiden sich")
