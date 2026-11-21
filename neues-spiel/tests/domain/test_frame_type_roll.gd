extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 3.2 und 8 B, Etappe 1): Der Typ eines Rahmens
# wird beim Herstellen nach den Gewichten gewürfelt. Ein Rahmen ohne gespeicherten Typ (alte
# Spielstände, Dev) bekommt einen Typ aus einem festen Zufall seiner Instanz-ID, also bei jedem
# Laden denselben; ein gespeicherter, bekannter Typ gewinnt.

const CONFIG_PATH: String = "res://src/config/frames/frame_types.tres"


func _two_types() -> FrameTypeConfig:
	var config := FrameTypeConfig.new()
	var light := FrameTypeDef.new()
	light.id = "light"
	light.display_name = "Leicht"
	light.stats = [Stats.StatKey.MAX_HP] as Array[Stats.StatKey]
	light.weight = 1.0
	var heavy := FrameTypeDef.new()
	heavy.id = "heavy"
	heavy.display_name = "Schwer"
	heavy.stats = [Stats.StatKey.HP_REGEN] as Array[Stats.StatKey]
	heavy.weight = 3.0
	config.types = [light, heavy] as Array[FrameTypeDef]
	return config


func test_the_roll_follows_the_weights() -> void:
	var config := _two_types()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var heavy_count := 0
	for roll in 4000:
		if FrameTypeRoll.roll(config, rng) == "heavy":
			heavy_count += 1

	assert_almost_eq(heavy_count / 4000.0, 0.75, 0.03)


func test_a_stored_known_type_wins() -> void:
	var stored: Dictionary[String, String] = {"crafted-3": "light"}

	assert_eq(FrameTypeRoll.resolve("crafted-3", stored, _two_types()).id, "light")


func test_a_frame_without_a_stored_type_always_gets_the_same_one() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig
	var empty: Dictionary[String, String] = {}
	var seen: Array[String] = []
	for number in 30:
		var instance_id := "crafted-%d" % number
		var first := FrameTypeRoll.resolve(instance_id, empty, config)
		assert_eq(FrameTypeRoll.resolve(instance_id, empty, config), first, instance_id)
		if not seen.has(first.id):
			seen.append(first.id)

	assert_gt(seen.size(), 3, "verschiedene Rahmen bekommen verschiedene Typen")


func test_an_unknown_stored_type_falls_back_to_the_fixed_one() -> void:
	var config := _two_types()
	var gone: Dictionary[String, String] = {"x": "gibt-es-nicht"}
	var empty: Dictionary[String, String] = {}

	assert_eq(
		FrameTypeRoll.resolve("x", gone, config).id, FrameTypeRoll.resolve("x", empty, config).id
	)
