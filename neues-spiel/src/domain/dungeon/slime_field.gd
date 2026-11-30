class_name SlimeField
extends RefCounted
## Alle Schleimklumpen und Giftpfützen der Spucker eines Laufs (Seuchen-Ghul, Wunsch von Daniel vom
## 29.11.2026). Sie gehören der Horde, nicht dem Spucker: Ein Klumpen fliegt und eine Pfütze liegt
## weiter, wenn er stirbt. Ein Schritt bewegt die Klumpen, lässt gelandete treffen und zu Pfützen
## werden und rechnet die Takte der Pfützen ab. Zustand eines Laufs, nie im Spielstand.

var _globs: Array[SlimeGlob] = []
var _puddles: Array[SlimePuddle] = []
var _next_id: int = 1


## Nimmt einen Klumpen auf (er bekommt eine Nummer).
func add_glob(glob: SlimeGlob) -> void:
	glob.id = _take_id()
	_globs.append(glob)


## Ein Schritt (das gedeckelte Delta in Millisekunden) gegen den Kreis der Figur; gibt den Schaden
## zurück, nach dem Filter je Treffer (`PlayerHitFilter`, im Spiel `null`).
func advance(delta_ms: float, player_hitbox: CircleHitbox, hit_filter: PlayerHitFilter) -> float:
	var damage := 0.0
	var remaining: Array[SlimePuddle] = []
	for puddle in _puddles:
		var ticks := puddle.advance(delta_ms, player_hitbox)
		for tick in ticks:
			damage += PlayerHitFilter.apply(
				hit_filter, CombatMechanic.Kind.SLIME_PUDDLE, puddle.get_tick_damage()
			)
		if not puddle.is_finished():
			remaining.append(puddle)
	_puddles = remaining
	var flying: Array[SlimeGlob] = []
	for glob in _globs:
		glob.advance(delta_ms)
		if not glob.has_landed():
			flying.append(glob)
			continue
		if glob.is_hitting(player_hitbox):
			damage += PlayerHitFilter.apply(hit_filter, CombatMechanic.Kind.SLIME_GLOB, glob.damage)
		var puddle := SlimePuddle.create(glob.target, glob.spitter)
		puddle.id = _take_id()
		_puddles.append(puddle)
	_globs = flying
	return damage


func get_globs() -> Array[SlimeGlob]:
	return _globs


func get_puddles() -> Array[SlimePuddle]:
	return _puddles


func _take_id() -> int:
	var taken_id := _next_id
	_next_id += 1
	return taken_id
