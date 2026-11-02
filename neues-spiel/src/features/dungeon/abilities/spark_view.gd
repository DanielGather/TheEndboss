class_name SparkView
extends Node2D
## Die Funken von "Funkenseelen" und der helle Blitz an der Figur beim Einsammeln eines Orbs. Alles
## wird in einem Zeichenaufruf gemalt (Kreis plus Schweif aus den letzten Lagen), es gibt keinen
## Knoten je Funke: Bei vielen Orbs bleibt es billig (PRD Fähigkeiten-Upgrades 7.1, Pooling). Nur
## Optik: Wen ein Funke trifft, entscheidet `SparkField`.

var _sparks: Array[Spark] = []
var _params: SparkSoulsParams = null
var _flash_position: Vector2 = Vector2.ZERO
var _flash_age_ms: float = INF


## Zeigt diese Funken mit dem Aussehen aus `params`.
func show_sparks(sparks: Array[Spark], params: SparkSoulsParams) -> void:
	_sparks = sparks
	_params = params
	queue_redraw()


## Ein heller Blitz an dieser Stelle.
func flash_at(flash_position: Vector2) -> void:
	_flash_position = flash_position
	_flash_age_ms = 0.0
	queue_redraw()


## Lässt den Blitz altern.
func advance(delta_ms: float) -> void:
	if _params == null or _flash_age_ms >= _params.flash_duration_ms:
		return
	_flash_age_ms += delta_ms
	queue_redraw()


## Wie viele Funken gerade gezeichnet werden (zum Prüfen).
func get_spark_count() -> int:
	return _sparks.size()


## Ist der Blitz gerade zu sehen (zum Prüfen)?
func is_flash_visible() -> bool:
	return _params != null and _flash_age_ms < _params.flash_duration_ms


func _draw() -> void:
	if _params == null:
		return
	for spark in _sparks:
		_draw_spark(spark)
	if is_flash_visible():
		var fade := 1.0 - _flash_age_ms / maxf(_params.flash_duration_ms, 1.0)
		var flash_color := Color(_params.spark_color.lightened(0.6), fade)
		draw_circle(_flash_position, _params.flash_radius_px * (1.0 - fade * 0.5), flash_color)


func _draw_spark(spark: Spark) -> void:
	var trail_size := spark.trail.size()
	for index in trail_size:
		var fade := float(index + 1) / float(trail_size + 1)
		var trail_color := Color(_params.spark_color, fade * 0.6)
		draw_circle(spark.trail[index], _params.draw_radius_px * fade, trail_color)
	draw_circle(spark.position, _params.draw_radius_px, _params.spark_color)
