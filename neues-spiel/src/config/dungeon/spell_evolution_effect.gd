class_name SpellEvolutionEffect
extends AbilityUpgradeEffect
## Eine Entwicklung oder Vollendung des Start-Zaubers (PRD Karten, Builds und Entwicklungen 9.4).
## Die Entwicklung ist ein Träger: Sie legt fest, wer, wann oder wo geworfen wird, nie wie ein
## Wurf aussieht. Jeder Träger-Wurf hat die volle Gestalt der Talente. Die Vollendung ersetzt die
## Werte ihrer Entwicklung (die zuletzt gewählte gilt, `AbilityEffectTally.spell_evolution`).
##
## Je Träger zählen nur seine Felder:
## - Feuerkranz (Quelle): `count` Glutkugeln kreisen im Umkreis `radius_px` mit
##   `turn_deg_per_s`; jeder Wurf wirft je Kugel einen Feuerball mit `damage_percent`.
## - Salvenfeuer (Rhythmus): `count` Würfe in `spread_ms`, insgesamt `rate_factor`-mal so viele
##   Würfe wie ohne; jeder Wurf `ramp_percent` mehr Schaden als der davor (Trommelfeuer).
## - Himmelsfeuer (Ort): Jeder `every_nth`. Wurf fällt zusätzlich von oben auf den Gegner mit dem
##   meisten Leben im Umkreis `radius_px`, mit `damage_percent`, aus der Höhe `height_px`.
## - Blitzkugel (Quelle): `count` Kugeln wandern mit `speed_px` zur größten Gegnergruppe; jeder
##   Wurf startet zusätzlich an jeder Kugel mit `damage_percent`.
## - Dauerentladung (Rhythmus): `rate_factor`-mal so oft, je `damage_percent`; mit
##   `spreads_targets` jeder Wurf an einem anderen Startziel (Sturmgewitter).
## - Leiterbahn (Ort): Stirbt ein Getroffener innerhalb von `window_ms`, startet aus ihm ein
##   Kettenblitz mit `damage_percent`, höchstens `max_per_second` je Sekunde; mit `cascades` lösen
##   diese Ketten selbst Leiterbahnen aus (Kaskade).
## - Eisspiegel (Quelle, Etappe B2): `count` Spiegel schweben im Umkreis `radius_px` um dich; jeder
##   wirft jede Lanze aus seinem Winkel mit `damage_percent` auf dasselbe Ziel.
## - Kältestau (Rhythmus): Würfe werden gesammelt (höchstens `count`); alle `interval_ms` fliegen
##   alle auf verschiedene Ziele, je mit `damage_percent`.
## - Eisregen (Ort): Jede `every_nth`. Lanze fällt zusätzlich von oben auf den kältesten Gegner im
##   Umkreis `radius_px`, aus der Höhe `height_px`, mit `damage_percent`.
## - Pulsstein (Quelle): Alle `interval_ms` setzt du einen Stein (höchstens `count`, der älteste
##   verschwindet); jeder pulst bei jedem Wurf mit `damage_percent` mit, mit
##   `inside_damage_percent` (über 0), wenn du in ihrem Kreis stehst (Steinkreis).
## - Schrittpuls (Rhythmus): Die Abklingzeit ist `rate_factor`-mal so lang (0,5 = doppelt); je
##   `step_px` gelaufen ist sie sofort um. Ein Blink löst `count` Pulse aus (Marschtakt).
## - Fernpuls (Ort): Jeder `every_nth`. Wurf entsteht an der größten Gegnergruppe im Umkreis
##   `radius_px` statt bei dir; mit `keeps_own_throw` bleibt jeder Wurf bei dir und an der Gruppe
##   pulst zusätzlich einer mit `damage_percent` (Pulsregen).
## - Runenträger (Quelle): `count` Golems laufen mit `speed_px` zur größten Gegnergruppe; jedes
##   `every_nth`. Legen geschieht an einem Golem (reihum).
## - Minenteppich (Rhythmus): Legen wird gesammelt; nach `count` liegen alle auf einmal in einer
##   Linie in Laufrichtung, im Abstand `radius_px`, mit `damage_percent`; mit `line_count` 2 zwei
##   Linien links und rechts (Sperrgürtel, je `count` Minen).
## - Leichenrune (Ort): Stirbt ein Gegner durch eine Mine, liegt an seiner Stelle eine scharfe Mine
##   mit `damage_percent`, höchstens `max_per_second` je Sekunde; mit `cascades` lösen auch diese
##   Minen Leichenrunen aus (Kettenfeld).
## - Glutturm (Quelle): Alle `interval_ms` setzt du einen Turm (höchstens `count`), der
##   `window_ms` lang deinen Strahl mit `damage_percent` auf ein eigenes Ziel wirft (eigene Hitze);
##   mit `inside_damage_percent` (über 0) treffen die Linien zwischen den Türmen (Breite
##   `radius_px`) im Takt (Turmkette).
## - Hitzestöße (Rhythmus): `window_ms` an, `interval_ms` aus; jeder Stoß beginnt mit voller
##   Hitze; mit `keeps_heat` bleibt die Hitze in den Pausen (Dauerglut).
## - Glutsäule (Ort): Alle `interval_ms` bricht unter dem Ziel `window_ms` lang ein Strahl aus dem
##   Boden (Umkreis `radius_px`, `damage_percent` je Takt); `count` Säulen unter verschiedenen
##   Gegnern, die mit `speed_px` zu neuen wandern (Säulenfeld).
## - Geisterhort (Quelle): Ein Hort an der Figur ruft alle `interval_ms` einen Geist (höchstens
##   `max_spirits`, nicht in der Höchstzahl), der im Takt die nächsten Gegner am Hort mit
##   `damage_percent` stößt; ein neuer Hort entsteht, wenn die Figur weiter als `radius_px` weg ist
##   (höchstens `count`, Geisterburg: 2 mit mehr Schaden).
## - Ansturm (Rhythmus): Alle Geister stoßen gemeinsam auf den nächsten Gegner mit
##   `damage_percent`; mit `every_nth` (über 0) trifft jeder so vielte Ansturm doppelt
##   (Sturmangriff).
## - Seelenbindung (Ort): `count` Bindungen an die Gegner mit dem meisten Leben; jede stößt im
##   halben Takt der Geister mit `damage_percent` und springt, wenn ihr Gegner stirbt.

enum Carrier {
	FIRE_RING,
	SALVO,
	SKY_FIRE,
	BALL_LIGHTNING,
	STEADY_DISCHARGE,
	CONDUCTOR,
	ICE_MIRROR,
	COLD_STORE,
	ICE_RAIN,
	PULSE_STONE,
	STEP_PULSE,
	FAR_PULSE,
	RUNE_GOLEM,
	MINE_CARPET,
	CORPSE_RUNE,
	GLOW_TOWER,
	HEAT_BURSTS,
	GLOW_PILLAR,
	SPIRIT_HORT,
	SPIRIT_CHARGE,
	SOUL_BOND,
}

## Der Träger dieser Entwicklung.
@export var carrier: Carrier = Carrier.FIRE_RING
## Ist es die Vollendung (Rang 10) statt der Entwicklung (Rang 5)?
@export var is_completion: bool = false

@export_group("Würfe")
## Kugeln (Feuerkranz, Blitzkugel) oder Würfe einer Salve (Salvenfeuer).
@export var count: int = 0
## Schaden eines Träger-Wurfs in Prozent des eigenen Wurfs (Dauerentladung: jedes Wurfs).
@export var damage_percent: float = 100.0
## Salvenfeuer: so viele Würfe wie ohne mal diesen Faktor; Dauerentladung: so viel öfter.
@export var rate_factor: float = 1.0
## Trommelfeuer: Jeder Wurf der Salve macht so viel Prozent mehr Schaden als der davor.
@export var ramp_percent: float = 0.0
## Himmelsfeuer: jeder wievielte Wurf fällt zusätzlich von oben (1 = jeder).
@export var every_nth: int = 0
## Sturmgewitter: Jeder Wurf beginnt an einem anderen Startziel.
@export var spreads_targets: bool = false
## Steinkreis: Schaden der Steine in Prozent, wenn du in ihrem Kreis stehst (0 = wie sonst).
@export var inside_damage_percent: float = 0.0
## Pulsregen: Der eigene Wurf bleibt bei dir; an der Gruppe pulst zusätzlich ein Träger.
@export var keeps_own_throw: bool = false
## Minenteppich: so viele Linien (2 = Sperrgürtel, links und rechts).
@export var line_count: int = 1
## Dauerglut: Die Hitze des Strahls bleibt in den Pausen der Hitzestöße.
@export var keeps_heat: bool = false
## Geisterhort: so viele Geister ruft ein Hort höchstens.
@export var max_spirits: int = 0

@export_group("Ort und Zeit")
## Feuerkranz: Umkreis der Kugeln; Himmelsfeuer: Suchumkreis um dich; Blitzkugel: Umkreis einer
## Gegnergruppe. In Einheiten.
@export var radius_px: float = 0.0
## Feuerkranz: Drehung der Kugeln in Grad je Sekunde.
@export var turn_deg_per_s: float = 0.0
## Blitzkugel: Tempo der Kugeln in Einheiten je Sekunde.
@export var speed_px: float = 0.0
## Himmelsfeuer: Höhe, aus der der Feuerball fällt, in Einheiten.
@export var height_px: float = 0.0
## Salvenfeuer: Dauer einer Salve in Millisekunden.
@export var spread_ms: float = 0.0
## Leiterbahn: So lange nach dem Treffer zählt ein Tod, in Millisekunden.
@export var window_ms: float = 0.0
## Schrittpuls: so viele Einheiten gelaufen, und die Abklingzeit ist um.
@export var step_px: float = 0.0
## Kältestau: Takt, in dem die gesammelten Würfe fliegen; Pulsstein: Takt, in dem ein Stein
## kommt. In Millisekunden.
@export var interval_ms: float = 0.0
## Leiterbahn: höchstens so viele Ketten je Sekunde.
@export var max_per_second: int = 0
## Kaskade: Ketten der Leiterbahn lösen selbst Leiterbahnen aus.
@export var cascades: bool = false


func accumulate_into(tally: AbilityEffectTally) -> void:
	if tally.spell_evolution != null and tally.spell_evolution.is_completion and not is_completion:
		return
	tally.spell_evolution = self


## Der Anteil eines Träger-Wurfs als Faktor (0,5 = halber Schaden).
func get_damage_factor() -> float:
	return damage_percent / 100.0


## Ist es ein Träger der Geschosse (Feuerball, Frostlanze)?
func is_fireball_carrier() -> bool:
	return (
		carrier
		in [
			Carrier.FIRE_RING,
			Carrier.SALVO,
			Carrier.SKY_FIRE,
			Carrier.ICE_MIRROR,
			Carrier.COLD_STORE,
			Carrier.ICE_RAIN,
		]
	)


## Der Schlüssel des Stärke-Texts in `CardStrengthTexts.evolution_formats` (Träger ab Phase B);
## leer für die Träger aus Phase A, die eigene Felder haben.
func get_text_key() -> String:
	var key := ""
	match carrier:
		Carrier.ICE_MIRROR:
			key = "ice_mirror" if count == 1 else "ice_mirrors"
		Carrier.COLD_STORE:
			key = "cold_store"
		Carrier.ICE_RAIN:
			key = "ice_rain_every" if every_nth == 1 else "ice_rain"
		Carrier.PULSE_STONE:
			key = "pulse_stone_circle" if inside_damage_percent > 0.0 else "pulse_stone"
		Carrier.STEP_PULSE:
			key = "march_beat" if count > 0 else "step_pulse"
		Carrier.FAR_PULSE:
			key = "pulse_rain" if keeps_own_throw else "far_pulse"
		Carrier.RUNE_GOLEM:
			key = "rune_golems" if count > 1 else "rune_golem"
		Carrier.MINE_CARPET:
			key = "mine_belt" if line_count > 1 else "mine_carpet"
		Carrier.CORPSE_RUNE:
			key = "chain_field" if cascades else "corpse_rune"
		Carrier.GLOW_TOWER:
			key = "tower_chain" if inside_damage_percent > 0.0 else "glow_tower"
		Carrier.HEAT_BURSTS:
			key = "lasting_glow" if keeps_heat else "heat_bursts"
		Carrier.GLOW_PILLAR:
			key = "pillar_field" if count > 1 else "glow_pillar"
		Carrier.SPIRIT_HORT:
			key = "spirit_castle" if count > 1 else "spirit_hort"
		Carrier.SPIRIT_CHARGE:
			key = "storm_charge" if every_nth > 0 else "spirit_charge"
		Carrier.SOUL_BOND:
			key = "spirit_chains" if count > 1 else "soul_bond"
	return key


## Kreisen Kugeln oder Spiegel um die Figur (Feuerkranz, Eisspiegel)?
func has_orbs() -> bool:
	return carrier in [Carrier.FIRE_RING, Carrier.ICE_MIRROR]


## Fällt etwas zusätzlich von oben (Himmelsfeuer, Eisregen)?
func falls_from_sky() -> bool:
	return carrier in [Carrier.SKY_FIRE, Carrier.ICE_RAIN]


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_evolution(self)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(damage_percent) or damage_percent <= 0.0:
		problems.append("damage_percent muss größer als 0 sein (ist %s)." % damage_percent)
	if not is_finite(rate_factor) or rate_factor <= 0.0:
		problems.append("rate_factor muss größer als 0 sein (ist %s)." % rate_factor)
	match carrier:
		Carrier.FIRE_RING, Carrier.BALL_LIGHTNING, Carrier.ICE_MIRROR:
			if count < 1:
				problems.append("count muss mindestens 1 sein (ist %d)." % count)
		Carrier.COLD_STORE, Carrier.PULSE_STONE:
			if count < 1 or interval_ms <= 0.0:
				problems.append("count muss ab 1 und interval_ms über 0 sein.")
		Carrier.STEP_PULSE:
			if step_px <= 0.0 or rate_factor <= 0.0 or count < 0:
				problems.append("Schrittpuls braucht step_px und rate_factor über 0, count ab 0.")
		Carrier.FAR_PULSE:
			if every_nth < 1 or radius_px <= 0.0:
				problems.append("Fernpuls braucht every_nth ab 1 und radius_px über 0.")
		Carrier.RUNE_GOLEM:
			if count < 1 or every_nth < 1 or speed_px <= 0.0:
				problems.append("Runenträger braucht count und every_nth ab 1, speed_px über 0.")
		Carrier.MINE_CARPET:
			if count < 1 or radius_px <= 0.0 or line_count < 1 or line_count > 2:
				problems.append(
					"Minenteppich braucht count ab 1, radius_px über 0, 1 bis 2 Linien."
				)
		Carrier.GLOW_TOWER, Carrier.GLOW_PILLAR:
			if count < 1 or interval_ms <= 0.0 or window_ms <= 0.0:
				problems.append(
					"Turm und Säule brauchen count ab 1, interval_ms und window_ms über 0."
				)
		Carrier.SPIRIT_HORT:
			if count < 1 or max_spirits < 1 or interval_ms <= 0.0 or radius_px <= 0.0:
				problems.append(
					"Der Geisterhort braucht count und max_spirits ab 1, Takt und Umkreis."
				)
		Carrier.SOUL_BOND:
			if count < 1:
				problems.append("Die Seelenbindung braucht count ab 1.")
		Carrier.HEAT_BURSTS:
			if interval_ms <= 0.0 or window_ms <= 0.0:
				problems.append("Hitzestöße brauchen interval_ms und window_ms über 0.")
		Carrier.CORPSE_RUNE:
			if max_per_second < 1:
				problems.append("Leichenrune braucht max_per_second ab 1.")
		Carrier.SALVO:
			if count < 2 or spread_ms <= 0.0:
				problems.append("Die Salve braucht count ab 2 und spread_ms über 0.")
		Carrier.SKY_FIRE, Carrier.ICE_RAIN:
			if every_nth < 1 or radius_px <= 0.0:
				problems.append("Himmelsfeuer braucht every_nth ab 1 und radius_px über 0.")
		Carrier.CONDUCTOR:
			if window_ms <= 0.0 or max_per_second < 1:
				problems.append("Leiterbahn braucht window_ms über 0 und max_per_second ab 1.")
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.IMPROVEMENT
