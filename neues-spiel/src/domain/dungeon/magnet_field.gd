class_name MagnetField
extends RefCounted
## Die Magnete eines Laufs (PRD_Magnet_Pickup 2.2, gleiches Muster wie `ItemDropField`): Spawn an
## einem Punkt aus `MagnetSpawnPoint`, Bewegung wie ein Item (Pop-Sprung, Schweben, Zug zur Figur
## ab dem Aufnahmeradius) und Lebensdauer. Erreicht ein Magnet die Figur, ist er aufgehoben und
## zieht die Beute im Feld zu ihr (`pull_all`, alles, auch was gerade aufpoppt). Mit
## `pull_duration_s` wirkt er danach noch eine Weile nach (`pull_landed`, was gelandet ist).
## Eingesammelt wird die Beute wie immer erst, wenn sie die Figur erreicht. Zustand eines Laufs.

var _magnets: Array[DungeonMagnet] = []
var _next_id: int = 1
## Wie lange der zuletzt aufgehobene Magnet noch nachwirkt, in Millisekunden.
var _pull_remaining_ms: float = 0.0


## Ein Magnet an `spawn_position` (Landepunkt und Phase des Schwebens wie bei `LootPickup.spawn`).
func spawn(spawn_position: Vector2, config: MagnetPickupConfig, rng: RandomNumberGenerator) -> void:
	var pickup := LootPickup.spawn(spawn_position, config.motion, rng)
	_magnets.append(DungeonMagnet.create(_next_id, pickup))
	_next_id += 1


## Ein Schritt aller Magnete, vor dem Schritt von Orbs und Drops. Gibt zurück, wie viele Magnete die
## Figur jetzt erreicht hat. `pickup_radius_factor` vergrößert den Aufnahmeradius (Upgrade
## „Magnetismus“), 1 = unverändert.
func advance(
	delta_ms: float,
	player_position: Vector2,
	config: MagnetPickupConfig,
	pickup_radius_factor: float,
	orbs: ExpOrbField,
	drops: ItemDropField
) -> int:
	_pull_remaining_ms = maxf(0.0, _pull_remaining_ms - delta_ms)
	var collected_count := _advance_magnets(
		delta_ms, player_position, config, config.pickup_radius_px * pickup_radius_factor
	)
	if collected_count > 0:
		trigger(config, orbs, drops)
	elif _pull_remaining_ms > 0.0:
		if config.pulls_exp_orbs:
			orbs.pull_landed(config.pull_speed_factor)
		if config.pulls_item_drops:
			drops.pull_landed(config.pull_speed_factor)
	return collected_count


## Die Wirkung eines aufgehobenen Magneten (auch ohne Magnet, für das Dev-Panel): Alles, was die
## Config anzieht, zieht jetzt zur Figur, und die Nachwirkung beginnt von vorn.
func trigger(config: MagnetPickupConfig, orbs: ExpOrbField, drops: ItemDropField) -> void:
	_pull_remaining_ms = config.pull_duration_s * 1000.0
	if config.pulls_exp_orbs:
		orbs.pull_all(config.pull_speed_factor)
	if config.pulls_item_drops:
		drops.pull_all(config.pull_speed_factor)


func get_magnets() -> Array[DungeonMagnet]:
	return _magnets


## Bewegt die Magnete, nimmt die aufgehobenen und die abgelaufenen heraus und zählt die
## aufgehobenen. Ein Magnet, der schon zur Figur zieht, läuft nicht mehr ab.
func _advance_magnets(
	delta_ms: float, player_position: Vector2, config: MagnetPickupConfig, pickup_radius: float
) -> int:
	var collected_count := 0
	var remaining: Array[DungeonMagnet] = []
	for magnet in _magnets:
		magnet.age_ms += delta_ms
		if magnet.pickup.advance(delta_ms, player_position, pickup_radius, config.motion):
			collected_count += 1
		elif not _has_expired(magnet, config):
			remaining.append(magnet)
	_magnets = remaining
	return collected_count


static func _has_expired(magnet: DungeonMagnet, config: MagnetPickupConfig) -> bool:
	if not config.has_lifetime() or magnet.pickup.state == LootPickup.State.MAGNET:
		return false
	return magnet.age_ms >= config.lifetime_s * 1000.0
