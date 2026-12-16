extends GutTest

# Neu (PRD Boss-Bedingungen, Etappe 3): der eine Wortlaut für die Zahl der Bedingungen. Gebucht wird
# weiter als Stufe (1 + Zahl der Bedingungen, höchstens 4), gezeigt wird nur die Zahl; die letzte
# Stufe steht für „so viele oder mehr“.

var _texts: BossConditionTextConfig


func before_each() -> void:
	_texts = SaveFixture.load_content().dungeon.info_ui.boss_conditions


func test_the_real_texts_are_valid() -> void:
	assert_eq(_texts.validate(), [] as Array[String])


func test_a_broken_text_is_named() -> void:
	var broken := BossConditionTextConfig.new()
	broken.count_one_text = ""
	broken.from_format = "ab vielen"

	var problems := broken.validate()

	assert_eq(problems.size(), 2, str(problems))


func test_a_count_is_singular_only_for_one() -> void:
	assert_eq(_texts.describe_count(0), "ohne Bedingung")
	assert_eq(_texts.describe_count(1), "mit 1 Bedingung")
	assert_eq(_texts.describe_count(5), "mit 5 Bedingungen")


func test_the_last_tier_means_that_many_or_more() -> void:
	var shown: Array[String] = []
	for tier in range(1, 5):
		shown.append(_texts.describe_tier(tier, 4))

	assert_eq(
		shown,
		(
			["ohne Bedingung", "mit 1 Bedingung", "mit 2 Bedingungen", "ab 3 Bedingungen"]
			as Array[String]
		)
	)
	assert_eq(_texts.describe_tier(1, 1), "ohne Bedingung", "ein Boss mit einer Stufe")


func test_a_minimum_and_a_range() -> void:
	assert_eq(_texts.describe_from_tier(1), "auch ohne Bedingung")
	assert_eq(_texts.describe_from_tier(2), "ab 1 Bedingung")
	assert_eq(_texts.describe_from_tier(4), "ab 3 Bedingungen")
	assert_eq(_texts.describe_tier_range(1, 1), "ohne Bedingung")
	assert_eq(_texts.describe_tier_range(1, 2), "bis 1 Bedingung")
	assert_eq(_texts.describe_tier_range(1, 3), "bis 2 Bedingungen")
	assert_eq(_texts.describe_tier_range(2, 2), "mit 1 Bedingung")
	assert_eq(_texts.describe_tier_range(2, 3), "mit 1 bis 2 Bedingungen")
