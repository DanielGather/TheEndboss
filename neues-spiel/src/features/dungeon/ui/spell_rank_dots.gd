class_name SpellRankDots
extends Control
## Die Punkte des Zauberrangs unter dem Symbol des Start-Zaubers (PRD Karten, Builds und
## Entwicklungen 9.2): so viele Punkte wie Ränge bis zur Entwicklung, voll je erreichtem Rang, nach
## der Entwicklung wieder von vorn bis zur Vollendung. Farbe aus `AbilityListUiConfig`; die Zahl
## steht im Infokasten (nicht nur Farbe). Nur Optik, fängt keine Maus.

var _info: AbilityInfo = null
var _config: AbilityListUiConfig = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Zeigt den Rang dieser Info unter einem Symbol der Breite `icon_width`.
func show_rank(info: AbilityInfo, config: AbilityListUiConfig, icon_width: float) -> void:
	var is_changed := (
		_info == null
		or _info.spell_rank != info.spell_rank
		or _info.evolution_rank != info.evolution_rank
	)
	_info = info
	_config = config
	position = Vector2(0.0, icon_width + config.rank_dot_gap_px)
	size = Vector2(icon_width, config.rank_dot_size_px)
	if is_changed:
		queue_redraw()


## Wie viele Punkte voll sind (zum Prüfen).
func get_filled_count() -> int:
	return _info.get_filled_rank_dots() if _info != null else 0


func _draw() -> void:
	if _info == null or _info.evolution_rank < 1:
		return
	var count := _info.evolution_rank
	var dot := _config.rank_dot_size_px
	var row_width := count * dot + (count - 1) * _config.rank_dot_gap_px
	var left := (size.x - row_width) / 2.0 + dot / 2.0
	var filled := _info.get_filled_rank_dots()
	var color := _config.get_rank_color(_info)
	for index in count:
		var center := Vector2(left + index * (dot + _config.rank_dot_gap_px), dot / 2.0)
		draw_circle(center, dot / 2.0 + 0.5, _config.rank_dot_empty_color)
		if index < filled:
			draw_circle(center, dot / 2.0, color)
