extends ItemDetailPanelTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Das bestätigte Zerstören löst `UI_ITEM_DESTROYED` aus
# (der Ablauf: test_item_detail_panel_destroy.gd).


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.UI_ITEM_DESTROYED])


func after_each() -> void:
	AudioTestHelper.restore()


func test_confirming_the_destruction_plays_item_destroyed() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	(panel.get_node("%DestroyButton") as Button).pressed.emit()

	(panel.get_node("%ConfirmDestroyButton") as Button).pressed.emit()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_ITEM_DESTROYED), 1)


func test_cancelling_plays_nothing() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	(panel.get_node("%DestroyButton") as Button).pressed.emit()

	(panel.get_node("%CancelDestroyButton") as Button).pressed.emit()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_ITEM_DESTROYED), 0)
