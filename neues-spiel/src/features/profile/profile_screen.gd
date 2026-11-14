class_name ProfileScreen
extends VBoxContainer
## Der Profil-Bildschirm mit zwei Reitern (Entscheidung mit Daniel zu PRD Account-Meilensteine):
## „Übersicht“ mit Reset-Knöpfen und Statistik wie bisher, „Meilensteine“ mit Gesamt-Kills und
## Bonus-Verteilung (`MilestonesPanel`). Es ist immer genau ein Reiter sichtbar.

## Die Reiter.
enum Tab { OVERVIEW, MILESTONES }

## Beschriftung der Reiter.
@export var ui_config: MilestonesUiConfig

@onready var _overview_tab: Button = %OverviewTabButton
@onready var _milestones_tab: Button = %MilestonesTabButton
@onready var _overview_page: Control = %OverviewPage
@onready var _milestones_page: Control = %MilestonesPanel


func _ready() -> void:
	var group := ButtonGroup.new()
	for tab_button in [_overview_tab, _milestones_tab] as Array[Button]:
		tab_button.toggle_mode = true
		tab_button.button_group = group
	_overview_tab.text = ui_config.overview_tab_text
	_milestones_tab.text = ui_config.milestones_tab_text
	_overview_tab.pressed.connect(show_tab.bind(Tab.OVERVIEW))
	_milestones_tab.pressed.connect(show_tab.bind(Tab.MILESTONES))
	show_tab(Tab.OVERVIEW)


## Zeigt diesen Reiter (auch von außen, etwa „Zu den Meilensteinen“ am Ende eines Laufs).
func show_tab(tab: Tab) -> void:
	_overview_page.visible = tab == Tab.OVERVIEW
	_milestones_page.visible = tab == Tab.MILESTONES
	_overview_tab.set_pressed_no_signal(tab == Tab.OVERVIEW)
	_milestones_tab.set_pressed_no_signal(tab == Tab.MILESTONES)


func get_tab() -> Tab:
	return Tab.MILESTONES if _milestones_page.visible else Tab.OVERVIEW
