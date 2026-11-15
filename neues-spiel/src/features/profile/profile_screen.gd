class_name ProfileScreen
extends VBoxContainer
## Der Profil-Bildschirm mit drei Reitern (Entscheidung mit Daniel zu PRD Account-Meilensteine;
## Passivbaum seit 15.11.2026): „Übersicht“ mit Reset-Knöpfen und Statistik wie bisher,
## „Meilensteine“ mit Gesamt-Kills und Bonus-Verteilung (`MilestonesPanel`) und „Passivbaum“ mit
## Charakter-Level und Baum (`PassiveTreePage`). Es ist immer genau ein Reiter sichtbar.

## Die Reiter.
enum Tab { OVERVIEW, MILESTONES, PASSIVE_TREE }

## Beschriftung der Reiter.
@export var ui_config: MilestonesUiConfig

@onready var _overview_tab: Button = %OverviewTabButton
@onready var _milestones_tab: Button = %MilestonesTabButton
@onready var _passive_tree_tab: Button = %PassiveTreeTabButton
@onready var _overview_page: Control = %OverviewPage
@onready var _milestones_page: Control = %MilestonesPanel
@onready var _passive_tree_page: Control = %PassiveTreePage


func _ready() -> void:
	var group := ButtonGroup.new()
	for tab_button in [_overview_tab, _milestones_tab, _passive_tree_tab] as Array[Button]:
		tab_button.toggle_mode = true
		tab_button.button_group = group
	_overview_tab.text = ui_config.overview_tab_text
	_milestones_tab.text = ui_config.milestones_tab_text
	_passive_tree_tab.text = ui_config.passive_tree_tab_text
	_overview_tab.pressed.connect(show_tab.bind(Tab.OVERVIEW))
	_milestones_tab.pressed.connect(show_tab.bind(Tab.MILESTONES))
	_passive_tree_tab.pressed.connect(show_tab.bind(Tab.PASSIVE_TREE))
	show_tab(Tab.OVERVIEW)


## Zeigt diesen Reiter (auch von außen, etwa „Zu den Meilensteinen“ am Ende eines Laufs).
func show_tab(tab: Tab) -> void:
	_overview_page.visible = tab == Tab.OVERVIEW
	_milestones_page.visible = tab == Tab.MILESTONES
	_passive_tree_page.visible = tab == Tab.PASSIVE_TREE
	_overview_tab.set_pressed_no_signal(tab == Tab.OVERVIEW)
	_milestones_tab.set_pressed_no_signal(tab == Tab.MILESTONES)
	_passive_tree_tab.set_pressed_no_signal(tab == Tab.PASSIVE_TREE)


func get_tab() -> Tab:
	if _milestones_page.visible:
		return Tab.MILESTONES
	if _passive_tree_page.visible:
		return Tab.PASSIVE_TREE
	return Tab.OVERVIEW
