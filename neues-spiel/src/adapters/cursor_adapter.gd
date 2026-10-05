class_name CursorAdapter
extends RefCounted
## Alles, was den Mauszeiger des Betriebssystems betrifft (Regel 3): ihn verstecken, solange die
## Arena ihr eigenes Fadenkreuz zeichnet (`canvas.style.cursor = "none"` in BossGame.ts in TheIdle),
## und wieder zeigen. Der Rest des Spiels sieht nur diese Schnittstelle; die Tests nehmen eine
## Fälschung (`FakeCursorAdapter`).


## Versteckt den Zeiger. `HIDDEN` liefert weiter Mausbewegungen und Klicks (anders als `CAPTURED`),
## `get_global_mouse_position()` gilt also weiter.
func hide_system_cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## Zeigt den Zeiger wieder (beim Schließen der Arena).
func show_system_cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
