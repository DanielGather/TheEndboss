class_name FireballFlight
extends RefCounted
## Ein fliegender Feuerball als reine Entscheidung (`launch` und `update` in fireball.behavior.ts in
## TheIdle): wo er ist, wohin er fliegt, welchen Schaden er mitbringt und ob er etwas getroffen hat
## oder die Arena verlassen hat. Die Szene zeigt ihn (Sprite) und räumt ihn auf; was er trifft,
## entscheidet diese Klasse mit reiner Kreis-Mathematik (Regel 10, keine Godot-Physik).
##
## Der Schaden wird beim Abschuss gewürfelt (`FireballAttack.launch`, "Pro Treffer würfeln") und
## fliegt mit: Wurf und Trefferauswertung sehen nie verschiedene Werte. Die Position wird mit
## `advance` verändert (ein Echtzeit-Lauf führt sie über die Frames); die Richtung ändert sich nie.

## Wie es dem Feuerball nach einem Schritt geht.
enum Status {
	## Noch in der Luft.
	FLYING,
	## Das Ziel getroffen.
	HIT,
	## Die Arena verlassen, ohne etwas zu treffen (verfehlt).
	LEFT_ARENA,
}

## Wo der Feuerball ist (Mitte, Arena-Einheiten).
var position: Vector2
## Wie weit er schon geflogen ist (Einheiten, Summe aller Schritte); daraus Weitschuss und die
## Wende des Bumerangs.
var traveled_px: float = 0.0
## Flugrichtung mal Fluggeschwindigkeit (Einheiten pro Sekunde).
var velocity: Vector2
## Der beim Abschuss gewürfelte Schaden.
var damage_roll: DamageRoll
## Nur im Dungeon (Upgrade "Durchschlag", `pierceHitsRemaining`): wie viele weitere Gegner er noch
## durchschlägt; 0 = der nächste Treffer ist der letzte. Beim Abschuss fest, damit spätere Upgrades
## schon fliegende Feuerbälle nicht verändern.
var pierce_hits_remaining: int = 0
## Nur im Dungeon (Upgrade "Explosionsradius"): Radius des Flächenschadens um den Einschlag; 0 =
## keine Explosion.
var explosion_radius: float = 0.0
## Schaden der Explosion relativ zum Treffer.
var explosion_damage_multiplier: float = 1.0
## Wie stark der Treffer dieses Feuerballs Lebensraub auslöst (1 = voll). Der zweite Feuerball des
## Zwillingsfeuers setzt ihn auf den Wert aus seiner Config.
var lifesteal_coefficient: float = 1.0
## Wie stark der Flächenschaden der Explosion Lebensraub auslöst (Glutkern setzt den Wert).
var explosion_lifesteal_coefficient: float = 1.0
## Ist das der zweite Feuerball des Zwillingsfeuers (Kunstwerk-Effekt)? Er ist kein Fehlschuss.
var is_twin: bool = false
## Wirft ihn ein Träger einer Entwicklung (Feuerkranz, Himmelsfeuer, PRD Karten 9.4)? Er ist kein
## eigener Wurf und darum kein Fehlschuss.
var is_carrier: bool = false
## Wie viel später als sein Schuss dieser Feuerball startet, in Millisekunden (Stabeigenschaft
## Brennglas); 0 = zugleich.
var launch_delay_ms: float = 0.0
## Ist das ein Glutkern-Feuerball (Kunstwerk-Effekt, größer und heller, explodiert)?
var is_ember_core: bool = false
## Wie groß und wie hell das Geschoss aussieht (1 = normal); Glutkern setzt die Werte aus seiner
## Config. Der Trefferkreis ändert sich dadurch nicht.
var visual_scale: float = 1.0
var visual_brightness: float = 1.0
## Nur im Dungeon: die Sonderverhalten der Feuerball-Talente (Versengen, Weitschuss, Rückstoß),
## beim Abschuss fest; `null` = keine.
var talents: FireballTalents = null
## Nur im Dungeon (Bumerang): nach dieser Flugstrecke kehrt er um; 0 = ohne Grenze.
var max_range_px: float = 0.0
## Fliegt er auf dem Rückweg zur Figur (Bumerang)?
var is_returning: bool = false
## Nur im Dungeon (Sonnenfeuer): Faktor auf den Trefferkreis (1 = der aus der Config).
var hit_radius_scale: float = 1.0
## Nur im Dungeon (Splitterglut): die wievielte Zerfallsstufe er ist; 0 = der Feuerball selbst,
## 1 = ein Splitter, 2 = ein Splitter eines Splitters.
var shard_generation: int = 0
## Nur im Dungeon (Suchsplitter): der Gegner, den der Splitter verfolgt; leer = keiner.
var seek_target_id: String = ""
## Nur im Dungeon (Korona): ab dieser Flugstrecke legt er die nächste Pfütze seines Schweifs.
var next_trail_drop_px: float = 0.0
## Nur im Dungeon (Rückenwind): bei dieser Flugstrecke ist er umgekehrt.
var turned_at_px: float = 0.0
## Wie oft er noch vom Rand abprallt (Rune Abpraller, `ProjectileCourse`); 0 = er verschwindet dort.
var bounces_remaining: int = 0
## Faktor auf seinen Schaden je Abprall (1 = kein Abzug).
var bounce_damage_factor: float = 1.0
## Wie weit er je Sekunde zum nächsten Ziel dreht, in Grad (Rune Zielsuche); 0 = fliegt gerade.
var seek_turn_deg_per_s: float = 0.0
## Sog und Zeitzünder (Runen, `ProjectileCourse`), beim Abschuss fest; `null` = keine.
var rune_course: ProjectileCourse = null
## Das Element seiner Treffer (Haupttreffer und Explosion), beim Abschuss fest; NONE = ohne Art.
var element: Element.Kind = Element.Kind.NONE
## Zuschlag auf die Zustandsstärke seiner Treffer (Wechsel-Rune), 0,15 = +15 %.
var status_power_bonus: float = 0.0
## Die Zusatzboni verderbter Runen für seine Treffer; `null` = keine.
var corruption: CorruptionShape = null
## Nur im Dungeon (Frostlanze): Faktor auf die Kälte aller seiner Treffer und Zersplittern seines
## direkten Treffers (`AbilityHit.chill_factor`, `shatter_share`, `shatter_radius_px`).
var chill_factor: float = 1.0
var shatter_share: float = 0.0
var shatter_radius_px: float = 0.0
## Runenwort Wintergrab: feste Kälte (Dungeon) bzw. Frostleiste (Boss-Kampf), die seine Explosion an
## jedem Getroffenen füllt; 0 = keine.
var explosion_chill_fill: float = 0.0
## Die Zusatzregeln der Runenwörter seines Zaubers (`RuneWordShots`); `null` = keine. Dazu sein
## Stand: wie oft er mit Jägerinstinkt schon durchschlagen hat, ob er sich mit Querschläger schon
## geteilt hat, ob er selbst ein Teil davon ist (kein eigener Fehlschuss) und (Sonnenrad, nur
## Geschosse des Rings) die Mitte seiner Spirale (`Vector2.INF` = fliegt keine Spirale).
var rune_words: RuneWordShape = null
var hunt_pierces: int = 0
var has_split: bool = false
var is_split_part: bool = false
var spiral_origin: Vector2 = Vector2.INF
## Ist es eine Frostlanze (Etappe 5: eigenes Bild statt Feuerball)? Nur für die Anzeige.
var is_lance: bool = false
## Nur im Dungeon: die Marke der Frostlanze mit ihren Talenten (`FrostLanceShots`); jeder Treffer
## trägt sie. `null` = keine Lanze.
var lance: FrostLanceMark = null
## Die Meisterschaften „Geschosse“ und „Flächen“ (PRD Berufungen und Passivbaum 5.4): mehr Schaden
## am ersten Ziel, größer nach einer Flugstrecke, stärkere Explosionen; `null` = keine.
var specialization: SpecializationRules = null

## Die schon getroffenen Gegner dieses Flugs: Ein durchschlagender Feuerball trifft denselben nie
## zweimal.
var _struck_target_ids: Dictionary[String, bool] = {}


## Ein Feuerball an `origin` (die Stabspitze) mit fester Flugrichtung `direction_rad` (Bogenmaß,
## `Aim.launch_angle_rad`).
static func launch(
	origin: Vector2, direction_rad: float, speed: float, rolled_damage: DamageRoll
) -> FireballFlight:
	var flight := FireballFlight.new()
	flight.position = origin
	flight.velocity = Vector2(cos(direction_rad), sin(direction_rad)) * speed
	flight.damage_roll = rolled_damage
	return flight


## Ein Schritt: Position plus Geschwindigkeit mal Zeit (das auf `max_frame_delta_ms` gedeckelte
## Delta des Frames, in Sekunden).
func advance(delta_s: float) -> void:
	var step := velocity * delta_s
	position += step
	traveled_px += step.length()


## Sonnenwende und Meisterschaft „Anlauf“: Wie viel größer ist er durch seinen Flug schon (1 =
## normal)? Ein Splitter wächst nicht.
func get_size_growth() -> float:
	var growth := 1.0
	if talents != null and talents.solstice != null:
		growth = get_growth_factor_of(talents.solstice.max_size_percent)
	if specialization != null and not is_shard():
		growth *= specialization.projectile.get_growth_factor(traveled_px)
	return growth


## Meisterschaft „Volltreffer“: Faktor auf den Treffer am ersten Ziel dieses Geschosses (vor dem
## Merken des Ziels gefragt).
func _get_first_target_factor() -> float:
	if specialization == null or has_struck_a_target():
		return 1.0
	return specialization.projectile.get_first_target_factor()


## Sonnenwende: Faktor für einen Zuschlag, der am Ende `max_percent` erreicht; ein Splitter wächst
## nicht.
func get_growth_factor_of(max_percent: float) -> float:
	if is_shard():
		return 1.0
	return 1.0 + talents.get_solstice_fraction(traveled_px) * max_percent / 100.0


## Hat er dieses Ziel schon getroffen?
func has_struck(target_id: String) -> bool:
	return _struck_target_ids.has(target_id)


## Bumerang: Kann er (noch) umkehren? Nur mit dem Talent, nur einmal und nie als Splitter.
func can_turn_back() -> bool:
	return talents != null and talents.has_boomerang() and not is_returning and not is_shard()


## Ist er ein Splitter (Splitterglut)?
func is_shard() -> bool:
	return shard_generation > 0


## Splitterglut: In wie viele Splitter zerfällt er bei seinem Treffer? Der Feuerball in so viele,
## wie das Talent sagt, ein Splitter höchstens noch einmal (Meisterkarte Splitterregen), sonst 0.
func get_shatter_count() -> int:
	if talents == null or talents.shatter == null:
		return 0
	match shard_generation:
		0:
			return talents.shatter.count
		1:
			return talents.shard_resplit_count
		_:
			return 0


## Übernimmt die schon getroffenen Gegner (ein Splitter trifft den Gegner nicht, an dem sein
## Feuerball zerfallen ist).
func copy_struck_targets_from(parent: FireballFlight) -> void:
	_struck_target_ids = parent._struck_target_ids.duplicate()


## Merkt sich ein getroffenes Ziel der Arena (Durchschlag): `find_first_target` übergeht es ab
## jetzt.
func register_strike(target_id: int) -> void:
	_struck_target_ids[str(target_id)] = true


## Hat er schon ein Ziel getroffen (und fliegt mit Durchschlag weiter)?
func has_struck_a_target() -> bool:
	return not _struck_target_ids.is_empty()


## Bumerang: Hat er seine größte Reichweite erreicht?
func has_reached_range() -> bool:
	return max_range_px > 0.0 and traveled_px >= max_range_px


## Ist der Splitter zu Ende geflogen? Solange er ein Ziel verfolgt (Suchsplitter), fliegt er ein
## Stück über seine Reichweite hinaus.
func is_spent_shard() -> bool:
	if not is_shard() or not has_reached_range():
		return false
	if seek_target_id.is_empty():
		return true
	return traveled_px >= max_range_px + talents.seeking_shards.chase_extra_px


## Bumerang: ab jetzt auf dem Rückweg (lenken: `steer_toward`).
func turn_back() -> void:
	is_returning = true
	turned_at_px = traveled_px
	if talents.tailwind != null:
		velocity *= 1.0 + talents.tailwind.speed_percent / 100.0


## Lenkt ihn mit gleichem Tempo auf `target` zu (der Rückweg folgt der Figur).
func steer_toward(target: Vector2) -> void:
	var offset := target - position
	if offset.is_zero_approx():
		return
	velocity = offset.normalized() * velocity.length()


## Was ist mit dem Feuerball? Ein Treffer ist: Abstand der Mitten <= Radius des Feuerballs plus
## Radius des Ziels. Er zählt vor dem Verlassen der Arena. Verlassen hat er sie, sobald er mehr als
## `exit_margin` außerhalb liegt (genau auf dem Rand fliegt er noch). `target` ist `null`, wenn es
## nichts zu treffen gibt (ein Release-Build ohne Gegner): Der Feuerball fliegt dann nur.
func get_status(
	target: CircleHitbox, hit_radius: float, arena_size: Vector2, exit_margin: float
) -> Status:
	return get_status_in(target, hit_radius, Rect2(Vector2.ZERO, arena_size), exit_margin)


## Wie `get_status` für einen Bereich, der nicht im Ursprung beginnt.
func get_status_in(
	target: CircleHitbox, hit_radius: float, play_rect: Rect2, exit_margin: float
) -> Status:
	if target != null and position.distance_to(target.center) <= hit_radius + target.radius:
		return Status.HIT

	var has_left_the_arena := (
		position.x < play_rect.position.x - exit_margin
		or position.x > play_rect.end.x + exit_margin
		or position.y < play_rect.position.y - exit_margin
		or position.y > play_rect.end.y + exit_margin
	)
	return Status.LEFT_ARENA if has_left_the_arena else Status.FLYING


## Das Ziel, das der Feuerball in diesem Frame trifft (Boss-Arena mit mehreren Zielen, PRD
## Seelenhirte, Abschnitt 6): eines, das er berührt (Abstand der Mitten <= `hit_radius` plus Radius
## des Ziels, wie `get_status`). Berührt er mehrere, das erste auf seinem Weg: das, in dessen
## berührbaren Kreis er auf seiner geraden Bahn am frühesten eingetreten ist (nicht die Reihenfolge
## der Liste; bei Gleichstand das vordere der Liste). `null`, wenn er keines berührt.
##
## Der Käfig (`CombatTarget.Kind.CAGE`, PRD 3.5) ist eine Wand: Berührt ist er, wenn der Feuerball
## seine Kreislinie berührt, von innen wie von außen; innen fern der Wand fliegt er frei. Ein schon
## getroffenes Ziel (`register_strike`, Durchschlag) zählt nicht mehr.
func find_first_target(targets: Array[CombatTarget], hit_radius: float) -> CombatTarget:
	var direction := velocity.normalized()
	var first: CombatTarget = null
	var first_entry := INF
	for target in targets:
		if _struck_target_ids.has(str(target.target_id)):
			continue
		var entry := _find_entry(target, hit_radius, direction)
		if entry < first_entry:
			first = target
			first_entry = entry
	return first


## Wo der Feuerball auf seiner Bahn in den berührbaren Bereich des Ziels eingetreten ist, gemessen
## ab der jetzigen Position (negativ = schon hinter ihr); `INF`, wenn er das Ziel nicht berührt.
func _find_entry(target: CombatTarget, hit_radius: float, direction: Vector2) -> float:
	var radius := target.hitbox.radius
	var offset := target.hitbox.center - position
	var distance := offset.length()
	var along := offset.dot(direction)
	var across_squared := offset.length_squared() - along * along
	if target.kind != CombatTarget.Kind.CAGE or distance > radius:
		var reach := hit_radius + radius
		if distance > reach:
			return INF
		return along - sqrt(maxf(0.0, reach * reach - across_squared))
	# Innen im Käfig: berührt erst ab dem inneren Rand der Wand; eingetreten ist er dort, wo er
	# diesen Kreis zuletzt verlassen hat.
	var inner := maxf(0.0, radius - hit_radius)
	if distance < inner:
		return INF
	return along + sqrt(maxf(0.0, inner * inner - across_squared))


## Wo der Einschlag gezeigt wird: dort, wo der Feuerball ist, bei einem Fehlschuss am Rand der
## Arena statt außerhalb des sichtbaren Bereichs (PRD 6.2: "Bahnende: Einschlag am Kartenrand").
func get_impact_position(arena_size: Vector2) -> Vector2:
	return get_impact_position_in(Rect2(Vector2.ZERO, arena_size))


## Wie `get_impact_position` für einen Bereich, der nicht im Ursprung beginnt.
func get_impact_position_in(play_rect: Rect2) -> Vector2:
	return position.clamp(play_rect.position, play_rect.end)


## Der Treffer in einer Menge von Gegnern (Dungeon, `advanceProjectiles`): der erste noch nicht
## getroffene Gegner der Liste, dessen Kreis den Feuerball berührt (Abstand <= `hit_radius` plus
## sein Radius). Mit Explosion bekommen alle anderen Gegner im Radius (ihr Radius zählt mit) den
## Anteil des Schadens, ohne Krit-Flag. Mit Durchschlag fliegt er weiter (einer weniger), sonst ist
## er zu Ende. `null`, wenn er keinen trifft.
##
## Mit Talenten: Weitschuss erhöht den Schaden aller Treffer nach der Flugstrecke, auf dem Rückweg
## des Bumerangs trifft er schwächer, jeder Treffer trägt die Talente (Versengen, Brand), der
## direkte Treffer stößt den Gegner in Flugrichtung (Rückstoß); mit Sonnenfeuer fliegt er immer
## weiter.
func strike_crowd(candidates: Array[TargetCandidate], hit_radius: float) -> CrowdStrike:
	var struck: TargetCandidate = null
	for candidate in candidates:
		if _struck_target_ids.has(candidate.id):
			continue
		if position.distance_to(candidate.position) <= hit_radius + candidate.radius:
			struck = candidate
			break
	if struck == null:
		return null

	var first_target_factor := _get_first_target_factor()
	_struck_target_ids[struck.id] = true
	var damage := damage_roll.damage
	if talents != null:
		damage *= talents.get_long_shot_factor(traveled_px)
		if is_returning:
			damage *= talents.get_return_damage_factor()
			damage *= talents.get_tailwind_factor(traveled_px - turned_at_px)
		damage *= get_growth_factor_of(
			talents.solstice.max_damage_percent if talents.solstice != null else 0.0
		)
	var main_hit := AbilityHit.create(struck.id, damage * first_target_factor, damage_roll.is_crit)
	main_hit.lifesteal_coefficient = lifesteal_coefficient
	main_hit.shatter_share = shatter_share
	main_hit.shatter_radius_px = shatter_radius_px
	if talents != null:
		main_hit.push = velocity.normalized() * talents.knockback_px
	var hits: Array[AbilityHit] = [main_hit]
	if explosion_radius > 0.0:
		var splash_damage := damage * explosion_damage_multiplier
		var splash_ids := Targeting.find_enemies_in_radius(position, candidates, explosion_radius)
		for splash_id in splash_ids:
			if splash_id != struck.id:
				var area_factor := _get_area_factor(splash_id, candidates, splash_ids.size())
				var splash_hit := AbilityHit.create(splash_id, splash_damage * area_factor)
				splash_hit.lifesteal_coefficient = explosion_lifesteal_coefficient
				hits.append(splash_hit)
	for hit in hits:
		hit.talents = talents
		hit.element = element
		hit.status_power_bonus = status_power_bonus
		hit.corruption = corruption
		hit.chill_factor = chill_factor
		hit.lance = lance
		if explosion_radius > 0.0:
			hit.chill_fill = explosion_chill_fill
	if talents != null and talents.pierces_all:
		return CrowdStrike.create(hits, false)
	if pierce_hits_remaining > 0:
		pierce_hits_remaining -= 1
		return CrowdStrike.create(hits, false)
	return CrowdStrike.create(hits, true)


## Meisterschaften „Brennpunkt“ und „Gedränge“ an der Explosion: Faktor für den Gegner `target_id`,
## wenn `crowd_count` Gegner in ihr sind.
func _get_area_factor(
	target_id: String, candidates: Array[TargetCandidate], crowd_count: int
) -> float:
	if specialization == null or not specialization.area.is_active():
		return 1.0
	for candidate in candidates:
		if candidate.id == target_id:
			var distance := position.distance_to(candidate.position)
			return specialization.area.get_factor(distance, explosion_radius, crowd_count)
	return 1.0
