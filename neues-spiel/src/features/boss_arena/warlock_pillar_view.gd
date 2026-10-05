class_name WarlockPillarView
extends Node2D
## Eine Feuersäule des Warlock in der Szene (`createWarlockPillarSprite`,
## `updateWarlockPillarSprite` und `createWarlockPillarFadeOutSprite` in warlock.visuals.ts in
## TheIdle): ein `AnimatedSprite2D`, der Ring (der Anker im Bild) auf der Ringmitte, die Flamme ragt
## darüber hinaus. In der Warnung ein stehendes Bild (`pillar_warning`), im Schaden eine Schleife
## (`pillar_damage`), beim Ausklingen einmal `pillar_fade_out`. Der Behälter sortiert nach y
## ("weiter unten = weiter vorn").
##
## Die Ansicht führt nur aus: Welcher Zustand gilt, entscheidet die Domain (`HazardZone` für Warnung
## und Schaden, `WarlockPillarFadeOut` für das Ausklingen); `show_zone` und `show_fade_out` bekommen
## ihn jeden Frame und schalten den Clip nur bei einem Wechsel um. Die Hitbox-Ellipse ist unabhängig
## von diesem Bild (Regel 8, `WarlockShapes`).

var _shared_frames: SpriteFrames = null
var _visual: WarlockVisualConfig = null
var _zone_id: int = -1
var _fade_out_id: int = -1
var _shown_clip: StringName = &""

@onready var _sprite: AnimatedSprite2D = %Sprite


## Gibt der Ansicht, was sie zum Zeigen braucht (die `SpriteFrames` der Effekte teilen sich alle
## Säulen). Wird vor dem Einhängen aufgerufen; angewendet wird es in `_ready()`.
func setup(shared_frames: SpriteFrames, visual: WarlockVisualConfig) -> void:
	_shared_frames = shared_frames
	_visual = visual


func _ready() -> void:
	_sprite.sprite_frames = _shared_frames
	# Das Bild hängt mit der Ringmitte (dem Anker) an der Position, die Skalierung wirkt um sie.
	_sprite.offset = -_visual.pillar_anchor_px
	_sprite.scale = Vector2.ONE * _visual.pillar_scale


## Zeigt die Säule in ihrem Zustand: Warnung (stehendes Bild) oder Schaden (Schleife). Ein Wechsel
## beginnt den Clip von vorn, derselbe Zustand lässt ihn weiterlaufen.
func show_zone(zone: HazardZone) -> void:
	_zone_id = zone.id
	position = zone.position
	if zone.state == HazardZone.State.WARNING:
		_show_clip(WarlockVisualConfig.CLIP_PILLAR_WARNING, false)
	else:
		_show_clip(WarlockVisualConfig.CLIP_PILLAR_DAMAGE, true)


## Zeigt das Ausklingen einer Säule an ihrer Stelle: Der Clip spielt einmal.
func show_fade_out(fade_out: WarlockPillarFadeOut) -> void:
	_fade_out_id = fade_out.id
	position = fade_out.position
	_show_clip(WarlockVisualConfig.CLIP_PILLAR_FADE_OUT, true)


## Die Nummer der Säule der Domain (`-1`, solange die Ansicht keine Säule zeigt).
func get_zone_id() -> int:
	return _zone_id


## Die Nummer des Ausklingens der Domain (`-1`, solange die Ansicht keins zeigt).
func get_fade_out_id() -> int:
	return _fade_out_id


## Schaltet auf den Clip um, wenn er noch nicht läuft. `should_play` aus: Das erste Bild bleibt
## stehen.
func _show_clip(clip_name: StringName, should_play: bool) -> void:
	if _shown_clip == clip_name:
		return
	_shown_clip = clip_name
	_sprite.animation = clip_name
	if should_play:
		_sprite.play(clip_name)
	else:
		_sprite.pause()
