class_name SkillLine
extends HBoxContainer
## Eine schmale Zeile mit dem Stand eines Berufs für die Station-Fenster: Name, Level, XP-Balken und
## "XP im Level / XP bis zum nächsten". Auf dem höchsten Level steht "MAX". Die Zeile liest den
## `GameState` selbst und hört auf `skill_changed`, damit sie nach jedem Herstellen stimmt.

## Der Beruf, dessen Stand die Zeile zeigt.
@export var skill_type: Skills.SkillType = Skills.SkillType.SMITHING
## Name des Berufs in der Zeile.
@export var skill_name: String = ""

@onready var _name_label: Label = %NameLabel
@onready var _level_label: Label = %LevelLabel
@onready var _progress_bar: LabeledProgressBar = %ProgressBar
@onready var _xp_label: Label = %XpLabel


func _ready() -> void:
	_name_label.text = skill_name
	GameState.skill_changed.connect(_on_skill_changed)
	GameState.load_state_changed.connect(_on_load_state_changed)
	_refresh()


func _refresh() -> void:
	if not GameState.has_game():
		return
	var progress := GameState.save_data.skills.get_progress(skill_type)
	var curve := GameState.game_content.get_level_curve(skill_type)
	_progress_bar.show_progress(curve.xp_progress_fraction(progress.xp, progress.level))
	var next_level_threshold: Variant = curve.xp_for_next_level(progress.level)
	if next_level_threshold == null:
		_level_label.text = "MAX"
		_xp_label.text = ""
		return
	var current_level_threshold := curve.xp_to_reach_level(progress.level)
	_level_label.text = "Lvl %d" % progress.level
	_xp_label.text = (
		"%d / %d XP"
		% [progress.xp - current_level_threshold, next_level_threshold - current_level_threshold]
	)


func _on_skill_changed(changed_skill: Skills.SkillType) -> void:
	if changed_skill == skill_type:
		_refresh()


func _on_load_state_changed(_new_state: int) -> void:
	_refresh()
