class_name WarlockWave
extends RefCounted
## Eine Welle des Warlock in der Luft (`WaterWave` und `currentWavePose` in warlock.behavior.ts in
## TheIdle): eine gerade Linie, die vom Boss in Richtung der Figur wandert und dabei länger wird.
## Sie hat zwei getrennte Uhren: den Reise-Radius (Ort, wächst mit dem Tempo, bestimmt die
## Lebensdauer) und die Zeit seit dem Auslösen (Länge, wächst unabhängig von Tempo und Reichweite,
## damit "wie schnell die Welle wächst" ein eigener, direkt lesbarer Wert bleibt). Zustand eines
## Echtzeit-Laufs, wird mit `advance` verändert; die Szene zeigt sie und räumt das Bild auf, wenn
## sie aus der Liste der Fähigkeit verschwindet (`id` ordnet beides zu).

## Eindeutige Nummer innerhalb eines Kampfes.
var id: int
## Wo der Boss stand, als er sie auslöste.
var origin: Vector2
## Flugrichtung im Bogenmaß, beim Auslösen auf die Figur gerichtet; ändert sich nie.
var travel_angle_rad: float
## Wie weit der Ort der Welle schon vom Ursprung entfernt ist (Einheiten).
var current_radius: float
## Die Reichweite: Jenseits davon ist die Welle verbraucht.
var max_radius: float
## Millisekunden seit dem Auslösen: die Uhr der Länge.
var elapsed_ms: float = 0.0
## Hat die Welle die Figur schon getroffen? Sie trifft höchstens einmal.
var has_hit_player: bool = false


static func create(
	wave_id: int, wave_origin: Vector2, angle_rad: float, start_radius: float, reach: float
) -> WarlockWave:
	var wave := WarlockWave.new()
	wave.id = wave_id
	wave.origin = wave_origin
	wave.travel_angle_rad = angle_rad
	wave.current_radius = start_radius
	wave.max_radius = reach
	return wave


## Ein Schritt: Der Ort wandert `speed` Einheiten pro Sekunde weiter, die Uhr der Länge läuft.
func advance(delta_ms: float, speed: float) -> void:
	current_radius += speed * (delta_ms / 1000.0)
	elapsed_ms += delta_ms


## Die Mitte der Welle: der Ursprung, um den Reise-Radius in Flugrichtung verschoben.
func get_position() -> Vector2:
	return origin + Vector2(cos(travel_angle_rad), sin(travel_angle_rad)) * current_radius


## Die Länge der Linie: Start- zu Endlänge entlang der Wachstumskurve, nach `growth_duration_s` ist
## sie fertig und bleibt. Ohne Wachstumszeit gilt sofort die Endlänge.
func get_length_px(config: WarlockWaveConfig) -> float:
	var growth_fraction := 1.0
	if config.growth_duration_s > 0.0:
		growth_fraction = elapsed_ms / (config.growth_duration_s * 1000.0)
	return lerpf(
		config.start_length_px,
		config.end_length_px,
		WarlockHitbox.apply_growth_curve(growth_fraction, config.growth_curve)
	)


## Ist die Welle über ihre Reichweite hinaus? Genau auf der Reichweite ist sie noch aktiv.
func is_spent() -> bool:
	return current_radius > max_radius
