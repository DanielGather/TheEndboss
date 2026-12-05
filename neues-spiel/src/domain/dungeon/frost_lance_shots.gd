class_name FrostLanceShots
extends RefCounted
## Was die Talente der Frostlanze an ihren Geschossen ändern (PRD Talentbäume der Zauber 7.1), aus
## `DungeonFireballShots` herausgelöst: die Marke jedes Geschosses (`FrostLanceMark`, Klirrkälte),
## die Kälte der Reifbahn und das erste Ziel jeder Lanze (Eisnagel, Nachsetzen). Reine Kreis-
## Mathematik (Regel 10); der Stand liegt an den Geschossen.


## Macht `flight` zur Lanze: mehr Kälte (Klirrkälte), Zersplittern am direkten Treffer (nicht beim
## zweiten Geschoss des Zwillingsfeuers) und die Marke mit den Talenten `talents` des Wurfs
## `cast_number`.
static func mark(
	flight: FireballFlight,
	config: FrostLanceConfig,
	talents: FrostLanceTalents,
	follow_up: FrostLanceFollowUp,
	cast_number: int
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
	flight.lance.cast_number = cast_number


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
	var hit := AbilityHit.create(target_id, 0.0)
	hit.cold_only_amount = cold_amount
	hit.element = Element.Kind.FROST
	hit.chill_factor = flight.chill_factor
	hit.status_power_bonus = flight.status_power_bonus
	hit.lifesteal_coefficient = 0.0
	hit.is_minor_tick = true
	hit.lance = flight.lance
	return hit


## Der direkte Treffer `main_hit` einer Lanze: Ist es ihr erstes Ziel, merkt die Marke es sich
## (Eisnagel am Treffer, Nachsetzen beim Hauptzauber).
static func note_strike(flight: FireballFlight, main_hit: AbilityHit) -> void:
	var mark := flight.lance
	if mark == null or not mark.first_target_id.is_empty():
		return
	mark.first_target_id = main_hit.target_id
	main_hit.is_lance_first_target = true
	if mark.follow_up != null:
		mark.follow_up.note_first_target(
			main_hit.target_id, mark.cast_number, mark.talents.follow_up_window_ms
		)
