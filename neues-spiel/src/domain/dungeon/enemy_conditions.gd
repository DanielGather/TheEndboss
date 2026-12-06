class_name EnemyConditions
extends RefCounted
## Die Zustände eines Gegners aus den Elementen (PRD Elemente und Zustände 6.1): Brand (Feuer),
## Kälte bis zum Einfrieren (Frost) und Schock (Blitz). `DungeonEnemy` hält sie und lässt sie in
## `advance_conditions` laufen. Zustand eines Laufs.

## Der Brand; brennt nicht, solange keiner ihn entzündet hat.
var burn: EnemyBurn = EnemyBurn.new()
## Kälte und Einfrieren.
var chill: EnemyChill = EnemyChill.new()
## Der Schock.
var shock: EnemyShock = EnemyShock.new()


## Legt den Zustand aus `status` auf, aus dem angerichteten Schaden `hit_damage` (nach allen
## Faktoren) der Fähigkeit `source_id`, an einem Gegner mit `max_hp` Leben (Kälte).
## `hit_meter_source`: die Quelle des Treffers im Damage-Meter (der Brand erbt sie); `null` = keine.
func apply(
	status: StatusParams,
	hit_damage: float,
	source_id: StringName,
	max_hp: float,
	is_elite: bool,
	hit_meter_source: DamageMeterSource = null
) -> void:
	match status.element:
		Element.Kind.FIRE:
			burn.ignite(status, hit_damage, source_id, hit_meter_source)
		Element.Kind.FROST:
			chill.add(status, hit_damage, max_hp, is_elite)
		Element.Kind.LIGHTNING:
			shock.apply(status)


## Lässt die Zustände laufen (das gedeckelte Delta in Millisekunden). Gibt den fälligen Brandschaden
## zurück (0 ohne Brand); anwenden muss ihn der Aufrufer.
func advance(delta_ms: float) -> float:
	chill.advance(delta_ms)
	shock.advance(delta_ms)
	return burn.advance(delta_ms)


## Der Farbton der Zustände (PRD 6.5, Rückfall bis zur eigenen Optik): eingefroren vor Brand vor
## Schock vor unterkühlt; Weiß ohne Zustand.
func get_tint() -> Color:
	if chill.is_frozen():
		return chill.get_tint()
	if burn.is_burning():
		return burn.tint
	if shock.is_shocked():
		return shock.tint
	if chill.is_chilled():
		return chill.get_tint()
	return Color.WHITE
