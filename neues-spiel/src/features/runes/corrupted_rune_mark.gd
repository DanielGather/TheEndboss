class_name CorruptedRuneMark
extends Control
## Der Rahmen einer verderbten Rune (PRD Barriere/Schwarzglut/Verderben 6.7, Etappe 9): ein Rand in
## Dunkelkarmesin, glimmende Risse am Rand (Shader `corrupted_cracks.gdshader`, die Mitte mit dem
## Runenbild bleibt frei) und unten rechts das Zeichen des Zusatzbonus – eine Raute in seiner
## Akzentfarbe, bei einem zweischneidigen Bonus geteilt (eine Hälfte im Glutrot). Ohne Bonus
## (Überladen, Umformung, Nichts) nur Rand und Risse. Liegt über dem Bild (`RuneIcon`,
## `GridItemView`) und nimmt keine Maus an. Werte aus der `RuneCorruptionUiConfig`.

const SHADER: Shader = preload("res://src/features/runes/corrupted_cracks.gdshader")
const UI_CONFIG: RuneCorruptionUiConfig = preload(
	"res://src/config/runes/corruption/rune_corruption_ui_config.tres"
)

var _bonus: CorruptionBonusDef = null
var _cracks: ColorRect = ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cracks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cracks.color = Color.WHITE
	_cracks.material = create_cracks_material(
		UI_CONFIG.crack_color, UI_CONFIG.crack_clear_share, true
	)
	add_child(_cracks)
	resized.connect(_fit_cracks)


## Ein eigenes Material für Risse in dieser Farbe; `glimmers`: glimmen sie (ohne „Animationen
## reduzieren“)? `clear_share`: innerer Anteil ohne Risse.
static func create_cracks_material(
	color: Color, clear_share: float, glimmers: bool
) -> ShaderMaterial:
	var cracks := ShaderMaterial.new()
	cracks.shader = SHADER
	cracks.set_shader_parameter(&"crack_color", color)
	cracks.set_shader_parameter(&"clear_share", clear_share)
	var cycle_s := UI_CONFIG.glimmer_cycle_s
	if not glimmers or InterfaceService.is_motion_reduced():
		cycle_s = 0.0
	cracks.set_shader_parameter(&"glimmer_cycle_s", cycle_s)
	cracks.set_shader_parameter(&"glimmer_low", UI_CONFIG.glimmer_low)
	return cracks


## Zeigt den Rahmen mit dem Zeichen dieses Bonus (`null` = ohne Bonus, nur Rand und Risse).
func show_bonus(bonus: CorruptionBonusDef) -> void:
	_bonus = bonus
	queue_redraw()


## Der Bonus, dessen Zeichen der Rahmen zeigt (`null` = keiner).
func get_bonus() -> CorruptionBonusDef:
	return _bonus


func _fit_cracks() -> void:
	_cracks.position = Vector2.ZERO
	_cracks.size = size


func _draw() -> void:
	var edge := minf(size.x, size.y)
	var width := maxf(1.0, edge * UI_CONFIG.frame_width_share)
	draw_rect(
		Rect2(Vector2.ONE * width / 2.0, size - Vector2.ONE * width),
		UI_CONFIG.frame_color,
		false,
		width
	)
	if _bonus == null:
		return
	var badge := edge * UI_CONFIG.badge_share
	var center := size - Vector2.ONE * (badge / 2.0 + width * 0.5)
	var half := badge / 2.0
	var top := center + Vector2(0.0, -half)
	var right := center + Vector2(half, 0.0)
	var bottom := center + Vector2(0.0, half)
	var left := center + Vector2(-half, 0.0)
	var outline := PackedVector2Array([top, right, bottom, left, top])
	draw_colored_polygon(PackedVector2Array([top, right, bottom, left]), _bonus.accent_color)
	if _bonus.is_double_edged:
		# Zweischneidig: die rechte Hälfte im Glutrot der Risse.
		draw_colored_polygon(PackedVector2Array([top, right, bottom]), UI_CONFIG.crack_color)
		draw_line(top, bottom, UI_CONFIG.badge_outline_color, maxf(1.0, badge * 0.08))
	draw_polyline(outline, UI_CONFIG.badge_outline_color, maxf(1.0, badge * 0.1), true)
