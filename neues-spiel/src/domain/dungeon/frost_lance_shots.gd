class_name FrostLanceShots
extends RefCounted
## Was die Talente der Frostlanze an ihren Geschossen ändern (PRD Talentbäume der Zauber 7.1), aus
## `DungeonFireballShots` herausgelöst: die Marke jedes Geschosses (`FrostLanceMark`, Klirrkälte),
## die Kälte der Reifbahn, das erste Ziel jeder Lanze (Eisnagel, Nachsetzen, Notfrost), die Fächer
## (Polarwind), das Platzen des Frostkerns und das Ende der Bahn des Gletschers. Reine Kreis-
## Mathematik (Regel 10); der Stand liegt an den Geschossen.


## Ein Wurf der Geschosse `shots` beginnt (`number`: der wievielte): sein Stand (Grenzen von
## Kernsplitter und Frostkaskade, Notfrost), die Werte für die Eisgeburt und die Marken der
## `flights`. Beim Feuerball (ohne `frost_lance`) nur ein leerer Wurf.
static func start_cast(
	flights: Array[FireballFlight],
	shots: DungeonFireballShots,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator,
	number: int
) -> FrostLanceMark.Cast:
	var cast := FrostLanceMark.Cast.new()
	if shots.frost_lance == null:
		return cast
	var talents := stats.lance_talents
	cast.number = number
	cast.core_shatters_left = talents.core_shatter_max
	cast.cascades_left = talents.cascade_max
	cast.freezes_first = shots.lance_low_hp
	shots.lance_ground.note_launch(stats, rng, shots.frost_lance)
	prepare(flights, shots.frost_lance, talents, shots.lance_follow_up, cast, shots.lance_ground)
	return cast


## Die Geschosse eines Wurfs: jedes bekommt seine Marke mit dem Wurf `cast`; beim Eisspeer-Fächer
## teilen sich die Lanzen eines Geschosses (je `get_fan_count` hintereinander) einen Fächer.
static func prepare(
	flights: Array[FireballFlight],
	config: FrostLanceConfig,
	talents: FrostLanceTalents,
	follow_up: FrostLanceFollowUp,
	cast: FrostLanceMark.Cast,
	ground: FrostLanceGround
) -> void:
	var fan: FrostLanceMark.Fan = null
	for index in flights.size():
		var flight := flights[index]
		mark(flight, config, talents, follow_up, cast, ground)
		if talents.form != FrostLanceTalents.Form.FAN:
			continue
		var count := FrostLanceForms.get_fan_count(talents)
		if index % count == 0:
			fan = FrostLanceMark.Fan.new()
		flight.lance.fan = fan
		if count > 1:
			flight.lance.fan_side = float(index % count) / (count - 1) * 2.0 - 1.0


## Macht `flight` zur Lanze: mehr Kälte (Klirrkälte), Zersplittern am direkten Treffer (nicht beim
## zweiten Geschoss des Zwillingsfeuers) und die Marke mit den Talenten `talents` des Wurfs
## `cast`, falls sie noch keine hat.
static func mark(
	flight: FireballFlight,
	config: FrostLanceConfig,
	talents: FrostLanceTalents,
	follow_up: FrostLanceFollowUp,
	cast: FrostLanceMark.Cast,
	ground: FrostLanceGround
) -> void:
	var is_frost := flight.element == Element.Kind.FROST
	flight.chill_factor = (
		talents.get_chill_factor(config.chill_factor) if is_frost else config.chill_factor
	)
	flight.is_lance = true
	if not flight.is_twin:
		flight.shatter_share = config.shatter_damage_percent / 100.0
		flight.shatter_radius_px = config.shatter_radius_px
	if flight.lance != null:
		return
	flight.lance = FrostLanceMark.create(talents, is_frost)
	flight.lance.shatter_radius_px = config.shatter_radius_px
	flight.lance.shatter_share = config.shatter_damage_percent / 100.0
	flight.lance.follow_up = follow_up
	flight.lance.cast = cast
	flight.lance.ground = ground


## Reifbahn: Gegner, an denen die Lanze in diesem Schritt (von `from` bis zu ihrer Stelle)
## vorbeigeflogen ist, ohne sie zu treffen, und deren Kreis höchstens `frost_path_px` neben ihrer
## Bahn liegt (Bahn = Trefferkreis `hit_radius`), bekommen einmal je Lanze Kälte ohne Schaden:
## den Anteil der Kälte ihres Treffers. Wer vor ihr steht, wird noch nicht gezählt.
static func chill_path(
	flight: FireballFlight, from: Vector2, enemies: Array[TargetCandidate], hit_radius: float
) -> Array[AbilityHit]:
	var cold: Array[AbilityHit] = []
	var mark := flight.lance
	if mark == null or not mark.is_frost or mark.talents.frost_path_px <= 0.0:
		return cold
	var step := flight.position - from
	var step_length_squared := step.length_squared()
	if step_length_squared <= 0.0:
		return cold
	for enemy in enemies:
		if flight.has_struck(enemy.id):
			continue
		var along := (enemy.position - from).dot(step) / step_length_squared
		if along < 0.0 or along > 1.0:
			continue
		var gap := enemy.position.distance_to(from + step * along) - enemy.radius - hit_radius
		if gap <= 0.0 or gap > mark.talents.frost_path_px or not mark.take_path_chill(enemy.id):
			continue
		var share := mark.talents.frost_path_percent / 100.0
		cold.append(cold_hit(enemy.id, flight.damage_roll.damage * share, flight))
	return cold


## Ein Treffer ohne Schaden, der nur Kälte auflegt (Reifbahn, Frostkern): so viel, wie ein Treffer
## mit `cold_amount` Schaden dieses Geschosses (vor den Faktoren des Gegners). Frost, zählt nicht
## als Treffer (`is_minor_tick`), kein Lebensraub.
static func cold_hit(target_id: String, cold_amount: float, flight: FireballFlight) -> AbilityHit:
	return FrostLanceGround.cold_hit_of(
		target_id, cold_amount, flight.lance, flight.chill_factor, flight.status_power_bonus
	)


## Der direkte Treffer `main_hit` einer Lanze: Ist es ihr erstes Ziel, merkt die Marke es sich
## (Eisnagel und Notfrost am Treffer, Nachsetzen beim Hauptzauber).
static func note_strike(flight: FireballFlight, main_hit: AbilityHit) -> void:
	var mark := flight.lance
	if mark == null or not mark.first_target_id.is_empty():
		return
	mark.first_target_id = main_hit.target_id
	main_hit.is_lance_first_target = true
	if mark.follow_up != null:
		mark.follow_up.note_first_target(
			main_hit.target_id, mark.cast.number, mark.talents.follow_up_window_ms
		)


## Frostkern: Am ersten Treffer platzt die Lanze in Kälte; alle anderen Gegner im Umkreis bekommen
## die volle Kälte ihres Treffers `main_hit` ohne Schaden. Nur als Frost.
static func burst_core(
	flight: FireballFlight, main_hit: AbilityHit, enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var cold: Array[AbilityHit] = []
	var mark := flight.lance
	if mark == null or not mark.is_frost or mark.get_form() != FrostLanceTalents.Form.FROST_CORE:
		return cold
	if not main_hit.is_lance_first_target:
		return cold
	var radius := mark.talents.core_radius_px
	if mark.ground != null:
		mark.ground.note_flash(flight.position, radius)
	for target_id in Targeting.find_enemies_in_radius(flight.position, enemies, radius):
		if target_id != main_hit.target_id:
			var hit := cold_hit(target_id, main_hit.amount, flight)
			hit.is_core_cold = true
			cold.append(hit)
	return cold


## Polarwind: Ist das Ziel des Fächers zersplittert, lenkt jede Lanze des Fächers, die noch nichts
## getroffen hat, zum nächsten anderen Gegner vor ihr (Zielsuche der Geschosse); das Ziel gilt für
## sie als getroffen.
static func steer_fan(flight: FireballFlight) -> void:
	var mark := flight.lance
	if mark == null or mark.fan == null or mark.is_steered:
		return
	if mark.fan.released_target_id.is_empty() or not mark.first_target_id.is_empty():
		return
	mark.is_steered = true
	flight.register_strike(int(mark.fan.released_target_id))
	flight.seek_turn_deg_per_s = maxf(flight.seek_turn_deg_per_s, mark.talents.polar_turn_deg_per_s)


## Gletscher: Hat die Lanze ihre Reichweite erreicht, endet ihre Bahn (die Wand entsteht dort).
static func ends_at_range(flight: FireballFlight) -> bool:
	var mark := flight.lance
	if mark == null or mark.get_form() != FrostLanceTalents.Form.GLACIER or flight.is_returning:
		return false
	return flight.has_reached_range()
