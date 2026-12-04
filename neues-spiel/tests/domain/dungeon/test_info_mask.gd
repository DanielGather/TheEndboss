extends GutTest

# Neu (Enzyklopädie): Namen gesperrter Inhalte werden verdeckt, der Rest bleibt gleich.


func test_hidden_names_are_replaced_everywhere() -> void:
	var data := DungeonInfoData.new()
	data.title = "Gruft · Stufe 1"
	var section := InfoSection.create("Gruft", InfoSection.Category.LADDER)
	section.with_heading_color(Color.RED)
	section.add(
		(
			InfoLine
			. create("Gruft: 10 Stufen", InfoLine.Tone.BETTER)
			. with_tooltip("in der Gruft")
			. with_icon("ore")
			. with_color(Color.BLUE)
			. with_swatch(Color.GREEN)
		)
	)
	section.add(InfoLine.create("Krypta"))
	data.add_section(section)

	var masked := InfoMask.apply(data, ["Gruft"] as Array[String], "???")

	var line := masked.sections[0].lines[0]
	assert_eq(masked.title, "??? · Stufe 1")
	assert_eq(masked.sections[0].heading, "???")
	assert_eq(masked.sections[0].heading_color, Color.RED)
	assert_eq(line.text, "???: 10 Stufen")
	assert_eq(line.tooltip, "in der ???")
	assert_eq(line.tone, InfoLine.Tone.BETTER)
	assert_eq([line.icon_ref, line.color, line.swatch_color], ["ore", Color.BLUE, Color.GREEN])
	assert_eq(masked.sections[0].lines[1].text, "Krypta")
	assert_eq(data.sections[0].heading, "Gruft", "das Original bleibt")


func test_a_key_line_keeps_its_key_and_masks_its_effect() -> void:
	var data := DungeonInfoData.new()
	var section := InfoSection.create("Steuerung", InfoSection.Category.FIRST_STEPS)
	section.add(InfoLine.create("W: zur Gruft").with_key("W", "zur Gruft"))
	data.add_section(section)

	var line := InfoMask.apply(data, ["Gruft"] as Array[String], "???").sections[0].lines[0]

	assert_eq([line.text, line.key_text, line.key_effect], ["W: zur ???", "W", "zur ???"])


func test_a_closed_section_shows_nothing() -> void:
	var data := DungeonInfoData.new()
	var section := InfoSection.create("Ring", InfoSection.Category.BOSS_LOOT)
	section.add(InfoLine.create("+5 Leben").with_icon("ring"))
	data.add_section(section)

	var masked := InfoMask.apply(data, [] as Array[String], "???", ["Ring"] as Array[String])

	assert_eq(masked.sections[0].heading, "???")
	assert_eq(masked.sections[0].lines.size(), 1)
	assert_eq(masked.sections[0].lines[0].text, "???")
	assert_eq(masked.sections[0].lines[0].icon_ref, "")


# Neu (PRD Berufungen und Passivbaum 6, Etappe 9): Ein lesbarer Name, in dem ein verdeckter steckt,
# bleibt ganz (die Berufung „Blutmagier“ neben der noch ungefundenen Rune „Blutmagie“).
func test_kept_names_stay_readable_even_if_a_hidden_name_is_inside() -> void:
	var data := DungeonInfoData.new()
	var section := InfoSection.create("Blutmagier", InfoSection.Category.VOCATIONS)
	section.add(InfoLine.create("Blutmagier und Blutmagie").with_tooltip("Blutmagie"))
	data.add_section(section)

	var masked := InfoMask.apply(
		data,
		["Blutmagie"] as Array[String],
		"???",
		[] as Array[String],
		["Blutmagier"] as Array[String]
	)

	assert_eq(masked.sections[0].heading, "Blutmagier")
	assert_eq(masked.sections[0].lines[0].text, "Blutmagier und ???")
	assert_eq(masked.sections[0].lines[0].tooltip, "???")
