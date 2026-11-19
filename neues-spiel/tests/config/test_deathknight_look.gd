extends GutTest

# Neu, ohne Vorbild in TheIdle (Sprite von Daniel 19.11.2026): die Optik des Deathknight, der
# Ritter Black Knight_C. Jede Fähigkeit hat ihren Clip aus den Angriffs-Sheets; kaputte Werte
# meldet `validate()`.

const LOOK_PATH: String = "res://src/config/deathknight_look.tres"


func _look() -> DeathknightLook:
	return load(LOOK_PATH) as DeathknightLook


func test_the_real_look_is_valid_and_has_every_clip() -> void:
	var look := _look()

	assert_eq(look.validate(), [] as Array[String])
	assert_eq(look.frame_size, 100)
	assert_eq(
		look.get_clips().keys(),
		[
			DeathknightLook.CLIP_IDLE,
			DeathknightLook.CLIP_WALK,
			DeathknightLook.CLIP_HURT,
			DeathknightLook.CLIP_DEATH,
			DeathknightLook.CLIP_CHARGE_WINDUP,
			DeathknightLook.CLIP_CHARGE_DASH,
			DeathknightLook.CLIP_CHARGE_RECOVERY,
			DeathknightLook.CLIP_GRIP_AIM,
			DeathknightLook.CLIP_GRIP_THROW,
			DeathknightLook.CLIP_NOVA,
		]
	)


func test_the_clips_use_the_sheets_of_the_knight() -> void:
	var look := _look()

	assert_eq(look.idle.frames, [1, 2, 3, 4, 5, 6] as Array[int])
	assert_true(look.idle.loop)
	assert_eq(look.walk.frames.size(), 8)
	assert_eq(look.death.frames.size(), 10)
	assert_false(look.death.loop, "er bleibt liegen")
	assert_eq(look.charge_dash.frames, [5] as Array[int], "der Stoß nach vorn")
	assert_eq(look.nova.frames.size(), 13)
	assert_string_contains(look.charge_windup.sheet.resource_path, "Attack02")
	assert_string_contains(look.grip_aim.sheet.resource_path, "Attack01")
	assert_string_contains(look.nova.sheet.resource_path, "No beam effects")


func test_a_missing_clip_and_a_bad_scale_are_reported() -> void:
	var look := _look().duplicate() as DeathknightLook
	look.nova = null
	look.scale = 0.0

	var problems := " ".join(look.validate())

	assert_string_contains(problems, "nova fehlt.")
	assert_string_contains(problems, "scale muss endlich und größer als 0")
