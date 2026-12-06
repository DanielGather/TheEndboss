@abstract class_name InstantStartSpell
extends StartSpell
## Ein Start-Zauber ohne Flug im Dungeon ("Wurf ohne Flug", PRD Kettenblitz/Pulsschlag 4.3): Den
## Wurf, den die Cast-Animation freigibt, wertet der `DungeonSpellcaster` im nächsten Bild mit
## dessen Gegnern aus (`strike`). Kettenblitz und Pulsschlag sind solche Zauber; der Feuerball
## fliegt.
##
## Blinkfeuer (Schlüsselknoten: alle Treffer der nächsten Würfe nach einem Blink kritisch) und
## Seelenernte (Stabeigenschaft: Stapel je Kill) zählt die Klasse selbst, wie `DungeonFireballShots`
## für den Feuerball. Zustand eines Laufs.

var _blink_crits: BlinkCritShots = BlinkCritShots.create(0)
var _soul_harvest: SoulHarvestStacks = SoulHarvestStacks.create(null)
## Die Gegner des letzten Schritts (wer fehlt, ist tot: Seelenernte).
var _known_enemy_ids: Dictionary[String, bool] = {}

## Ein Wurf von der Figur `origin` aus; `first_target_id` ist das Ziel, das `plan_cast` gewählt hat.
## Gibt die Treffer zurück, dem Zauber zugeordnet, mit dem Element und dem Zuschlag der Werte; leer
## ohne Ziel.
@abstract func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]


func on_blink() -> void:
	_blink_crits.on_blink()


## Ein Bild des liegenden Bodens (Rune Verweilen) und dessen, was ein Wurf nachwirken lässt
## (Talent Nachzucken des Kettenblitzes): die Takte an `enemies`, dem Zauber zugeordnet. Ohne beides
## leer.
func advance_ground(_delta_ms: float, _enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	return [] as Array[AbilityHit]


## Der Boden, der gerade brennt (für die Ansicht); ohne leer.
func get_ground() -> Array[EmberPuddle]:
	return [] as Array[EmberPuddle]


## Seelenernte: Wer seit dem letzten Schritt aus der Liste der Gegner fehlt, ist gestorben; jeder
## gibt einen Stapel. Die Stapel laufen mit der Zeit ab. Einmal je Bild.
func track_kills(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	_soul_harvest.advance(delta_ms)
	var alive_ids: Dictionary[String, bool] = {}
	for enemy in enemies:
		alive_ids[enemy.id] = true
	var kills := 0
	for enemy_id in _known_enemy_ids:
		if not alive_ids.has(enemy_id):
			kills += 1
	_known_enemy_ids = alive_ids
	_soul_harvest.add(kills)


## Die Stapel der Seelenernte gerade (0 ohne die Stabeigenschaft).
func get_soul_harvest_count() -> int:
	return _soul_harvest.get_count()


## Die Werte für die Würfe eines Wurfs: Schaden eines Treffers mit der Seelenernte, Krit-Chance
## 100 % nach einem Blink (verbraucht einen Wurf des Blinkfeuers), Krit-Schaden der Werte.
func _take_roll_stats(stats: EffectiveAbilityStats) -> SpellCombatStats:
	_soul_harvest.set_trait(stats.talents.soul_harvest)
	var is_forced_crit := _blink_crits.take_shot()
	return SpellCombatStats.create(
		stats.damage_per_hit * _soul_harvest.get_damage_factor(),
		1.0 if is_forced_crit and stats.trade_shape.allows_crit() else stats.crit_chance,
		stats.crit_damage,
		0.0
	)


## Die Treffer dem Zauber zugeordnet, mit dem Element, dem Zuschlag und den Zusatzboni der Werte.
func _attribute(hits: Array[AbilityHit], stats: EffectiveAbilityStats) -> Array[AbilityHit]:
	for hit in hits:
		hit.element = stats.element
		hit.status_power_bonus = stats.status_power_bonus
		hit.corruption = stats.corruption_shape
	_claim_part(hits, DamageMeterSource.PART_DIRECT)
	return AbilityHit.attribute_all(hits, get_source_id())


## Gibt den Treffern ohne Meter-Quelle die Zeile dieses Zaubers mit dem Teil `part_id`
## (Damage-Meter) und gibt sie zurück.
func _claim_part(hits: Array[AbilityHit], part_id: StringName) -> Array[AbilityHit]:
	return AbilityHit.claim_meter_all(hits, DamageMeterSource.create(get_source_id(), part_id))
