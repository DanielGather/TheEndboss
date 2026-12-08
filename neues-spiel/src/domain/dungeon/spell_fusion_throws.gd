class_name SpellFusionThrows
extends RefCounted
## Die Würfe der Verschmelzungen des Start-Zaubers (PRD Karten, Builds und Entwicklungen 9.5):
## Glutring wirft bei jeder Welle rundum Feuerbälle, die Gewitterkrone bei jedem Takt des Mantels
## einen Kettenblitz. Wie die Träger der Entwicklungen hat jeder Wurf die volle Gestalt der
## Talente (dieselben Wege wie ein eigener Wurf), zählt aber nicht als eigener Wurf. Reine
## Funktionen; `stats` sind die Werte des Start-Zaubers mit der Verschmelzung in `spell_fusion`.


## Glutring: je Welle `count` Feuerbälle, gleichmäßig rundum von ihrer Mitte aus, mit dem Anteil
## der Verschmelzung. Leer ohne Glutring.
static func wave_flights(
	stats: EffectiveAbilityStats, pulses: Array[AreaPulse], rng: RandomNumberGenerator
) -> Array[FireballFlight]:
	var flights: Array[FireballFlight] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.WAVE_PULSE:
		return flights
	var ring_stats := stats.with_damage_factor(fusion.get_damage_factor())
	for pulse in pulses:
		for index in fusion.count:
			var angle := TAU * index / fusion.count
			flights.append_array(FireballVolley.launch(ring_stats, angle, pulse.center, rng))
	for flight in flights:
		flight.is_carrier = true
	return flights


## Gewitterkrone: je Takt des Mantels, der jemanden traf (`target_ids`, je Takt einer), `count`
## Kettenblitze von `origin` auf diesen Getroffenen. Leer ohne Gewitterkrone.
static func cloak_strikes(
	stats: EffectiveAbilityStats, origin: Vector2, target_ids: Array[String]
) -> Array[ChainCarriers.CarrierStrike]:
	var strikes: Array[ChainCarriers.CarrierStrike] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.CLOAK_TICK:
		return strikes
	for target_id in target_ids:
		for _index in fusion.count:
			strikes.append(
				ChainCarriers.CarrierStrike.create(origin, target_id, fusion.get_damage_factor())
			)
	return strikes
