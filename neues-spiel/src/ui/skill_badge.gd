class_name SkillBadge
extends VBoxContainer
## Name, Level und XP-Balken eines Skills (SkillBadge.tsx in TheIdle), darunter die Zeile "XP im
## Level / XP bis zum nächsten Level" (`skill-xp-detail` im Schmelz-Fenster). Auf dem höchsten Level
## steht "MAX". Der Baustein kennt den `GameState` nicht: Wer ihn einsetzt, übergibt Stand und
## Kurve.

@onready var _name_label: Label = %NameLabel
@onready var _level_label: Label = %LevelLabel
@onready var _progress_bar: LabeledProgressBar = %ProgressBar
@onready var _xp_detail_label: Label = %XpDetailLabel


## Zeigt den Stand eines Skills. `curve` ist die Levelkurve dieses Skills
## (`GameContent.get_level_curve`).
func show_skill(skill_name: String, progress: SkillProgress, curve: LevelCurve) -> void:
	_name_label.text = skill_name
	_progress_bar.show_progress(curve.xp_progress_fraction(progress.xp, progress.level))

	var next_level_threshold: Variant = curve.xp_for_next_level(progress.level)
	if next_level_threshold == null:
		_level_label.text = "MAX"
		_xp_detail_label.text = "MAX"
		return

	var current_level_threshold := curve.xp_to_reach_level(progress.level)
	_level_label.text = "Lvl %d" % progress.level
	_xp_detail_label.text = (
		"%d / %d XP"
		% [progress.xp - current_level_threshold, next_level_threshold - current_level_threshold]
	)
