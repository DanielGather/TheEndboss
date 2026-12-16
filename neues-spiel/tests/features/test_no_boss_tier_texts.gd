extends UiStateTestCase

# Neu (PRD Boss-Bedingungen, Etappe 3): Kein Text nennt noch eine Boss-Stufe. Geprüft werden die
# fertig gebauten Seiten mit dem echten Inhalt: das Boss-Kapitel der Enzyklopädie für jeden Boss und
# jede Zahl von Bedingungen und alle Seiten des Regeln-Fensters. „Stufe“ bleibt richtig bei
# Dungeons, Runen und Qualitäten.

## So nennt ein Text eine Boss-Stufe, egal auf welcher Seite.
const BOSS_TIER_PATTERN: String = (
	"Boss-Stufe|Boss-Affix|Boss-Sieg ab Stufe|nur Stufe \\d|Stufe eines Bosses"
	+ "|Sieg auf (der )?Stufe|höchsten Stufe"
)
## Auf den Seiten eines Bosses ist „Stufe“ nur bei einer Rune richtig.
const RUNE_PATTERN: String = "Rune"

var _screen: EncyclopediaScreen


func _beat_every_boss() -> void:
	var records: Dictionary[String, BossRecord] = {}
	for encounter in game_content.boss_encounters:
		records = BossRecord.add_result_to_records(
			records, encounter.boss_id, true, 1000, 1, "1", 1
		)
	start_game_with(SaveData.create_new(game_content).with_boss_records(records))
	_screen = add_child_autofree(
		(
			(load("res://src/features/encyclopedia/encyclopedia_screen.tscn") as PackedScene)
			. instantiate()
		)
	)


func _texts_of(section: InfoSection) -> Array[String]:
	var texts: Array[String] = [section.heading]
	for line in section.lines:
		texts.append(line.text)
		texts.append(line.tooltip)
	return texts


func test_no_page_of_a_boss_names_a_tier() -> void:
	_beat_every_boss()
	var checked := 0
	for boss in EncyclopediaSource.list_bosses(_screen.roster, _screen.fireball_config):
		assert_eq(boss.max_tier, 4, boss.title)
		for tier in range(boss.min_tier, boss.max_tier + 1):
			for section in boss.build_info(tier).sections:
				for text in _texts_of(section):
					checked += 1
					if text.contains("Stufe") and not text.contains(RUNE_PATTERN):
						fail_test("%s (%d): %s" % [boss.title, tier, text])
	assert_gt(checked, 100)


func test_no_rules_page_names_a_boss_tier() -> void:
	_beat_every_boss()
	var pattern := RegEx.create_from_string(BOSS_TIER_PATTERN)
	var checked := 0
	var subjects := EncyclopediaSource.list_dungeons(_screen.config.info)
	subjects.append_array(EncyclopediaSource.list_bosses(_screen.roster, _screen.fireball_config))
	for subject in subjects:
		for section in subject.build_info(subject.start_tier).sections:
			for text in _texts_of(section):
				checked += 1
				if pattern.search(text) != null:
					fail_test("%s: %s" % [section.heading, text])
	assert_gt(checked, 500)
