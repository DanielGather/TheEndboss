class_name WarlockWaveView
extends Node2D
## Eine Welle des Warlock in der Szene (`createWarlockWaveSprite` und `updateWarlockWaveSprite` in
## warlock.visuals.ts in TheIdle): der Inhaltsausschnitt von Bild 2 des Effekt-Sheets (eine dünne
## Linie) wird um seine Mitte auf Dicke mal Länge gestreckt, um den Flugwinkel (plus Versatz der
## Config) gedreht und auf die Mitte der Welle gesetzt. Optional tönt eine Farbe die Linie, und ein
## zweites, additives Bild macht sie auf dunklem Grund besser sichtbar (`wave_glow`). Gedreht wird
## die Wurzel, gestreckt werden die Bilder.
##
## Die Ansicht führt nur aus: Ort, Winkel und Länge der Welle entscheidet die Domain
## (`WarlockWave`), die Ansicht bekommt sie jeden Frame (`show_wave`). Das Rechteck der Hitbox
## rechnet `WarlockShapes` aus denselben Werten, damit Bild und Hitbox nicht auseinanderlaufen
## (Debug-Overlay).

var _visual: WarlockVisualConfig = null

@onready var _line: Sprite2D = %Line
@onready var _glow: Sprite2D = %Glow


## Gibt der Ansicht die Config. Wird vor dem Einhängen aufgerufen; angewendet wird sie in
## `_ready()`.
func setup(visual: WarlockVisualConfig) -> void:
	_visual = visual


func _ready() -> void:
	var texture := AtlasTexture.new()
	texture.atlas = _visual.wave_sheet
	# Bild n liegt bei x = (n - 1) * Bildgröße; der Ausschnitt ist frame-lokal.
	texture.region = Rect2(
		(_visual.wave_frame - 1) * _visual.frame_size + _visual.wave_source_rect.position.x,
		_visual.wave_source_rect.position.y,
		_visual.wave_source_rect.size.x,
		_visual.wave_source_rect.size.y
	)
	_line.texture = texture
	_line.modulate = _visual.wave_tint

	_glow.texture = texture
	_glow.visible = _visual.wave_glow
	_glow.modulate = Color(1.0, 1.0, 1.0, _visual.wave_glow_alpha)
	var additive_material := CanvasItemMaterial.new()
	additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = additive_material


## Setzt die Welle auf diese Mitte, diesen Flugwinkel (Bogenmaß), diese Länge und Dicke (Einheiten).
func show_wave(
	wave_position: Vector2, travel_angle_rad: float, length_px: float, thickness_px: float
) -> void:
	position = wave_position
	rotation = travel_angle_rad + deg_to_rad(_visual.wave_rotation_offset_deg)
	var line_scale := Vector2(
		thickness_px / _visual.wave_source_rect.size.x, length_px / _visual.wave_source_rect.size.y
	)
	_line.scale = line_scale
	_glow.scale = Vector2(line_scale.x * _visual.wave_glow_width_factor, line_scale.y)
