extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 3.2 und 8 B, Etappe 1): Der Typ eines Rahmens
# wird beim Herstellen nach den Gewichten gewürfelt. Ein Rahmen ohne gespeicherten Typ (alte
# Spielstände, Dev) bekommt einen Typ aus einem festen Zufall seiner Instanz-ID, also bei jedem
# Laden denselben; ein gespeicherter, bekannter Typ gewinnt.

const CONFIG_PATH: String = "res://src/config/frames/frame_types.tres"

# PRD Elemente und Zustände, Etappe 5: Die neuen Typen Weite und Nachwirkung nehmen nicht am festen
# Wurf teil. Ein Rahmen ohne gespeicherten Typ behält den Typ, den er vor der Etappe hatte. Die
# Tabelle stammt aus `resolve` mit frame_types.tres vor der Etappe (13 Typen, 03.12.2026).
const TYPES_BEFORE_STAGE_FIVE: Dictionary[String, String] = {
	"frame_0": "regeneration",
	"frame_1": "wucht",
	"frame_2": "haerte",
	"frame_3": "leben",
	"frame_4": "haerte",
	"frame_5": "regeneration",
	"frame_6": "blutdurst",
	"frame_7": "eile",
	"frame_8": "haerte",
	"frame_9": "haerte",
	"frame_10": "raserei",
	"frame_11": "wucht",
	"frame_12": "blutdurst",
	"frame_13": "tempo",
	"frame_14": "wucht",
	"frame_15": "zaehigkeit",
	"frame_16": "eile",
	"frame_17": "fluss",
	"frame_18": "fluss",
	"frame_19": "wucht",
	"frame_20": "krit",
	"frame_21": "fluss",
	"frame_22": "fluss",
	"frame_23": "wucht",
	"frame_24": "eile",
	"frame_25": "blutdurst",
	"frame_26": "regeneration",
	"frame_27": "wucht",
	"frame_28": "leben",
	"frame_29": "wucht",
	"a1b2c3": "haerte",
	"kupfer-rahmen-7": "fluss",
	"inst_42": "raserei",
	"x": "blutdurst",
}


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


func test_frames_without_a_stored_type_keep_their_type_from_before_the_new_types() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig
	var empty: Dictionary[String, String] = {}

	for instance_id: String in TYPES_BEFORE_STAGE_FIVE:
		assert_eq(
			FrameTypeRoll.resolve(instance_id, empty, config).id,
			TYPES_BEFORE_STAGE_FIVE[instance_id],
			instance_id
		)


func test_crafting_can_roll_the_new_types() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen: Dictionary[String, bool] = {}
	for roll in 2000:
		seen[FrameTypeRoll.roll(config, rng)] = true

	assert_true(seen.has("weite"))
	assert_true(seen.has("nachwirkung"))


func test_the_fixed_roll_never_picks_a_type_outside_it() -> void:
	var config := _two_types()
	config.types[1].in_fixed_roll = false
	var empty: Dictionary[String, String] = {}

	for number in 50:
		assert_eq(FrameTypeRoll.resolve("frame-%d" % number, empty, config).id, "light")
