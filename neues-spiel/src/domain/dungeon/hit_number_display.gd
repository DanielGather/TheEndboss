class_name HitNumberDisplay
extends RefCounted
## Wo die Zahlen eines Dungeon-Laufs erscheinen (Schaden am Gegner, Heilung): in der Welt als eigene
## Szenen (`DungeonDamageNumbers`), in der Balancing-Simulation nirgends. Basisklasse: zeigt nichts.
##
## Takte (Brand, Feuerpfützen, Aschefelder) laufen über `show_tick_number`: Mit `tick_batcher`
## erscheinen sie je Gegner zusammengefasst (PRD Elemente und Zustände 6.5), sonst einzeln.

## Fasst die Takte je Gegner zusammen; `null` = jede Zahl sofort.
var tick_batcher: TickNumberBatcher = null


## Eine Zahl an dieser Stelle, in der Art `kind` (Treffer, Krit, Heilung, Schaden an der Figur).
func show_number(_number_position: Vector2, _amount: float, _kind: DamageNumberKind.Kind) -> void:
	pass


## Die Zahl eines Treffers mit seinem Element (Farbe) und ob er ein Krit auf einen geschockten
## Gegner war (größer, eigenes Zeichen). Standard: wie `show_number`.
func show_hit_number(
	number_position: Vector2,
	amount: float,
	kind: DamageNumberKind.Kind,
	_element: Element.Kind,
	_is_shock_crit: bool
) -> void:
	show_number(number_position, amount, kind)


## Ein Takt am Gegner `target_id` zur Laufzeit `now_ms`: gesammelt oder (ohne `tick_batcher`)
## sofort.
func show_tick_number(
	target_id: int, number_position: Vector2, amount: float, now_ms: float
) -> void:
	if tick_batcher == null:
		show_number(number_position, amount, DamageNumberKind.Kind.DUNGEON_BURN)
		return
	tick_batcher.add(target_id, number_position, amount, now_ms)


## Zeigt die gesammelten Takte, deren Intervall um ist.
func flush_tick_numbers(now_ms: float) -> void:
	if tick_batcher == null:
		return
	for batched in tick_batcher.take_due(now_ms):
		show_number(batched.position, batched.amount, DamageNumberKind.Kind.DUNGEON_BURN)
