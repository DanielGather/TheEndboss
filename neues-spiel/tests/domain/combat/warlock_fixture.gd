class_name WarlockFixture
extends RefCounted
## Gemeinsame Hilfen der Tests zum Warlock: Configs mit den Werten der Referenz, aber mit
## künstlichen Sheets (`ImageTexture`), damit ein Test weder von den Dateien in `assets/boss/` noch
## von späteren Balancing-Änderungen der `.tres` abhängt. Die echten Dateien prüfen die
## Config-Tests.
##
## Werte der Referenz, auf die sich die von Hand gerechneten Erwartungen der Tests stützen: Leben
## 100, Radius 11 mal Skalierung 5 = 55, Cast 6 Bilder bei 12 fps = 500 ms, Treffer 4 Bilder bei 14
## fps = 285,71 ms.

const ORB_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_arcane_orb.tres"
const WALL_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_sweep_wall.tres"
const BEAMS_CONFIG_PATH: String = "res://src/config/warlock_attacks/warlock_rotating_beams.tres"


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
## Bilder, Zauber 6, Treffer 4, Tod 11).
static func build_visual_config() -> WarlockVisualConfig:
	var config := WarlockVisualConfig.new()
	var walk_sheet := build_sheet(8)
	var cast_sheet := build_sheet(6)
	var hurt_sheet := build_sheet(4)
	var death_sheet := build_sheet(11)
	var walk_frames: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	var cast_frames: Array[int] = [1, 2, 3, 4, 5, 6]
	var hurt_frames: Array[int] = [1, 2, 3, 4]
	var death_frames: Array[int] = [1, 2, 3, 4, 5, 6, 7]
	config.walk = build_clip(walk_sheet, walk_frames, 10.0, true)
	config.cast = build_clip(cast_sheet, cast_frames, 12.0, false)
	config.hurt = build_clip(hurt_sheet, hurt_frames, 14.0, false)
	config.death = build_clip(death_sheet, death_frames, 8.0, false)
	var health_bar := HealthBarConfig.new()
	health_bar.width = 70.0
	health_bar.height = 7.0
	health_bar.offset_y = 100.0
	health_bar.corner_radius = 4.0
	config.health_bar = health_bar
	return config


## Die Gameplay-Config mit den Werten des PRD und der Referenz (die Klassen tragen sie als Standard,
## die Angriffe sind Kopien der echten `.tres`). Alle drei Angriffe sind ausgeschaltet: Ein Test,
## der einen braucht, schaltet ihn selbst ein und stellt seine Zeiten.
static func build_gameplay_config() -> WarlockGameplayConfig:
	var config := WarlockGameplayConfig.new()
	config.movement = BossMovementConfig.new()
	config.phases = WarlockPhasesConfig.new()
	config.arcane_orb = _copy_of(ORB_CONFIG_PATH) as WarlockArcaneOrbConfig
	config.arcane_orb.enabled = false
	config.sweep_wall = _copy_of(WALL_CONFIG_PATH) as WarlockSweepWallConfig
	config.sweep_wall.enabled = false
	# Feste Zeitachse der Tests: erste Wand nach der Abklingzeit, keine zweite Wand in der Wut.
	config.sweep_wall.starts_ready = false
	# Die Zahlen, auf die sich die Erwartungen der Tests stützen (Balancing in den `.tres` ändert sie).
	config.sweep_wall.damage = 30.0
	config.sweep_wall.cooldown_s = 8.0
	config.sweep_wall.second_wall_delay_s = 4.0
	config.sweep_wall.second_wall_in_phase_two = false
	config.rotating_beams = _copy_of(BEAMS_CONFIG_PATH) as WarlockRotatingBeamsConfig
	config.rotating_beams.enabled = false
	# Feste Zeitachse der Tests: 6 s Drehung, ohne Richtungswechsel.
	config.rotating_beams.active_sec = 6.0
	config.rotating_beams.change_direction = false
	config.rotating_beams.enrage_damage_taken_multiplier = 1.0
	config.rotating_beams.damage_per_hit = 25.0
	config.rotating_beams.cooldown_s = 10.0
	config.rotating_beams.enrage_rotation_multiplier = 1.5
	return config


## Eine Kopie der geladenen Config: Godot cached die Datei, eine Änderung wirkte sonst auf alle
## späteren Tests.
static func _copy_of(path: String) -> Resource:
	return load(path).duplicate()
