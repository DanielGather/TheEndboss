class_name WarlockFixture
extends RefCounted
## Gemeinsame Hilfen der Tests zum Warlock: Configs mit den Werten der Referenz, aber mit
## künstlichen Sheets (`ImageTexture`), damit ein Test weder von den Dateien in `assets/boss/` noch
## von späteren Balancing-Änderungen der `.tres` abhängt. Die echten Dateien prüfen die
## Config-Tests.
##
## Werte der Referenz, auf die sich die von Hand gerechneten Erwartungen der Tests stützen: Leben
## 100, Radius 11 mal Skalierung 5 = 55, Cast 6 Bilder bei 12 fps = 500 ms, Treffer 4 Bilder bei 14
## fps = 285,71 ms, Ausklingen 2 Bilder bei 10 fps = 200 ms.


static func build_sheet(frame_count: int) -> Texture2D:
	return ImageTexture.create_from_image(
		Image.create(frame_count * 100, 100, false, Image.FORMAT_RGBA8)
	)


static func build_clip(
	sheet: Texture2D, frame_numbers: Array[int], fps: float, loop: bool
) -> SpriteClipDef:
	var clip := SpriteClipDef.new()
	clip.sheet = sheet
	clip.frames = frame_numbers
	clip.fps = fps
	clip.loop = loop
	return clip


## Die Optik-Config der Referenz mit künstlichen Sheets gleicher Breite wie die echten (Laufen 8
## Bilder, Zauber 6, Treffer 4, Tod 11, Effekte 9).
static func build_visual_config() -> WarlockVisualConfig:
	var config := WarlockVisualConfig.new()
	var walk_sheet := build_sheet(8)
	var cast_sheet := build_sheet(6)
	var hurt_sheet := build_sheet(4)
	var death_sheet := build_sheet(11)
	var effect_sheet := build_sheet(9)
	var walk_frames: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	var cast_frames: Array[int] = [1, 2, 3, 4, 5, 6]
	var hurt_frames: Array[int] = [1, 2, 3, 4]
	var death_frames: Array[int] = [1, 2, 3, 4, 5, 6, 7]
	var projectile_frames: Array[int] = [9]
	var warning_frames: Array[int] = [3]
	var damage_frames: Array[int] = [4, 5, 6, 7]
	var fade_out_frames: Array[int] = [8, 9]
	config.walk = build_clip(walk_sheet, walk_frames, 10.0, true)
	config.cast = build_clip(cast_sheet, cast_frames, 12.0, false)
	config.hurt = build_clip(hurt_sheet, hurt_frames, 14.0, false)
	config.death = build_clip(death_sheet, death_frames, 8.0, false)
	config.projectile = build_clip(death_sheet, projectile_frames, 10.0, true)
	config.wave_sheet = effect_sheet
	config.pillar_warning = build_clip(effect_sheet, warning_frames, 10.0, false)
	config.pillar_damage = build_clip(effect_sheet, damage_frames, 10.0, true)
	config.pillar_fade_out = build_clip(effect_sheet, fade_out_frames, 10.0, false)
	var health_bar := HealthBarConfig.new()
	health_bar.width = 70.0
	health_bar.height = 7.0
	health_bar.offset_y = 100.0
	health_bar.corner_radius = 4.0
	config.health_bar = health_bar
	return config


## Die Gameplay-Config mit den Werten der Referenz (die Klassen tragen sie als Standard).
static func build_gameplay_config() -> WarlockGameplayConfig:
	var config := WarlockGameplayConfig.new()
	config.movement = BossMovementConfig.new()
	# Bis die alten Fähigkeiten ersetzt sind, gelten die Zahlen der Referenz: Phase 2 bei 70 %, die
	# Abstände in der Wut halbiert.
	config.phases = WarlockPhasesConfig.new()
	config.phases.phase2_hp_ratio = 0.7
	config.phases.enrage_cooldown_multiplier = 0.5
	config.arcane_orb = (
		(
			(
				load("res://src/config/warlock_attacks/warlock_arcane_orb.tres")
				as WarlockArcaneOrbConfig
			)
			. duplicate()
		)
		as WarlockArcaneOrbConfig
	)
	# Die Tests der alten Fähigkeiten brauchen die Kugel nicht; ihre eigenen Tests schalten sie ein.
	config.arcane_orb.enabled = false
	config.sweep_wall = (
		(
			(
				load("res://src/config/warlock_attacks/warlock_sweep_wall.tres")
				as WarlockSweepWallConfig
			)
			. duplicate()
		)
		as WarlockSweepWallConfig
	)
	config.sweep_wall.enabled = false
	config.rotating_beams = (
		(
			(
				load("res://src/config/warlock_attacks/warlock_rotating_beams.tres")
				as WarlockRotatingBeamsConfig
			)
			. duplicate()
		)
		as WarlockRotatingBeamsConfig
	)
	config.rotating_beams.enabled = false
	config.bolt = WarlockBoltConfig.new()
	config.wave = WarlockWaveConfig.new()
	config.pillars = WarlockPillarsConfig.new()
	return config
