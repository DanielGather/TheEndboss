class_name EmberPuddle
extends RefCounted
## Eine Feuerpfütze (Talent Glutsamen, Schweif der Korona; `EmberPuddleField`): wo sie liegt, wie
## groß sie ist, wie lange sie noch brennt und was ihr nächster Takt anrichtet. Zustand eines Laufs.

var position: Vector2
var radius_px: float
## Wie lange sie noch brennt (ms).
var remaining_ms: float
## Wie lange sie insgesamt brennt (ms).
var duration_ms: float
## Schaden je Takt an jedem Gegner in ihr.
var damage_per_tick: float
## Zeit bis zum nächsten Takt (ms).
var until_next_tick_ms: float
## Abstand der Takte (ms).
var tick_ms: float
## Wie stark ihr Schaden Lebensraub auslöst (1 = voll).
var lifesteal_coefficient: float
## Ihre Werte und ihr Aussehen (Farben, Tiefe).
var spec: FirePuddleParams
## Nachglut: ihre Explosion am Ende; `null` = keine.
var afterglow: AfterglowEffect = null
## Der Treffer, der sie gelegt hat (Schaden).
var hit_damage: float = 0.0
## Weltenherz (Runenwort): so viel wächst ihr Radius je Sekunde, solange sie liegt (0 = gar nicht).
var growth_px_per_s: float = 0.0
## Das Element ihrer Takte: Feuer, außer der Boden der Rune Verweilen liegt unter einem Zauber mit
## anderem Element (Wechsel-Rune).
var element: Element.Kind = Element.Kind.FIRE


## Wie viel ihrer Zeit noch übrig ist (1 = frisch, 0 = vorbei).
func get_remaining_fraction() -> float:
	if duration_ms <= 0.0:
		return 0.0
	return clampf(remaining_ms / duration_ms, 0.0, 1.0)
