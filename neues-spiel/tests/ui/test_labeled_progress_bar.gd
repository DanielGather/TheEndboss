extends GutTest

# Portiert aus ProgressBar.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): ein Balken
# mit optionaler Beschriftung darüber. Der Anteil wird auf 0 bis 1 begrenzt
# (`Math.min(1, Math.max(0, fraction))`). Die Farbe des Füllstands (Prop `color`) ist hier eine
# Theme-Variante des Balkens (`bar_theme_variation`), keine Zahl im Code.

const LabeledProgressBarScene = preload("res://src/ui/labeled_progress_bar.tscn")


func _build_bar(bar_variation: StringName = &"") -> LabeledProgressBar:
	var bar := LabeledProgressBarScene.instantiate() as LabeledProgressBar
	bar.bar_theme_variation = bar_variation
	add_child_autofree(bar)
	return bar


func _progress_bar(bar: LabeledProgressBar) -> ProgressBar:
	return bar.get_node("%Bar") as ProgressBar


func _caption_label(bar: LabeledProgressBar) -> Label:
	return bar.get_node("%CaptionLabel") as Label


func test_the_fraction_is_the_value_of_the_bar() -> void:
	var bar := _build_bar()

	bar.show_progress(0.25)

	assert_almost_eq(_progress_bar(bar).value / _progress_bar(bar).max_value, 0.25, 0.0001)


func test_a_fraction_above_one_is_clamped_to_a_full_bar() -> void:
	var bar := _build_bar()

	bar.show_progress(1.7)

	assert_eq(_progress_bar(bar).value, _progress_bar(bar).max_value)


func test_a_negative_fraction_is_clamped_to_an_empty_bar() -> void:
	var bar := _build_bar()

	bar.show_progress(-0.4)

	assert_eq(_progress_bar(bar).value, _progress_bar(bar).min_value)


func test_a_caption_is_shown_above_the_bar() -> void:
	var bar := _build_bar()

	bar.show_progress(0.5, "Schmilzt zu Kupferbarren")

	assert_true(_caption_label(bar).visible)
	assert_eq(_caption_label(bar).text, "Schmilzt zu Kupferbarren")


func test_without_a_caption_the_caption_line_is_hidden() -> void:
	var bar := _build_bar()

	bar.show_progress(0.5)

	assert_false(_caption_label(bar).visible)


func test_the_caption_disappears_again() -> void:
	var bar := _build_bar()
	bar.show_progress(0.5, "Text")

	bar.show_progress(0.6)

	assert_false(_caption_label(bar).visible)


func test_the_bar_does_not_show_a_percentage_text() -> void:
	var bar := _build_bar()

	assert_false(_progress_bar(bar).show_percentage)


func test_the_theme_variation_of_the_bar_is_applied() -> void:
	var bar := _build_bar(&"XpProgressBar")

	assert_eq(_progress_bar(bar).theme_type_variation, &"XpProgressBar")


func test_without_a_variation_the_bar_keeps_the_default_look() -> void:
	var bar := _build_bar()

	assert_eq(_progress_bar(bar).theme_type_variation, &"")
