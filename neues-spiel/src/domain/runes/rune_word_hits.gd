class_name RuneWordHits
extends RefCounted
## Die Treffer der Runenwörter Kugelblitz und Gewitterzelle (PRD Zauber, Auslöser, Runenwörter 6.3,
## Etappe 13). Kugelblitz: Wo ein Zweig des Kettenblitzes endet (der letzte Sprung und das Ende
## jeder Gabel), explodiert er; die Explosion gehört zum Zauber und trägt sein Element, ist nie
## kritisch. Gewitterzelle: Der Blitz eines gestorbenen, geschockten Gegners springt zum nächsten
## Gegner; er trägt eine eigene Quelle (`AbilityHit.SOURCE_STORM_CELL`, Blitz), damit er nichts
## auslöst. Reine Funktionen (Regel 5).


## Kugelblitz im Dungeon: die Explosionen am Ende jedes Zweigs der Glieder `links` (Mitten der
## Gegner) an allen Gegnern im Umkreis, `ball_damage_percent` des letzten Treffers. Ohne das Wort
## keine.
static func ball_lightning_in_crowd(
	links: Array[SpellImpact], enemies: Array[TargetCandidate], words: RuneWordShape
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	if words.ball_radius_px <= 0.0:
		return hits
	for link in _branch_ends(links):
		var center := enemies[link.target_index].position
		var damage := link.damage_roll.damage * words.ball_damage_percent / 100.0
		for enemy_id in Targeting.find_enemies_in_radius(center, enemies, words.ball_radius_px):
			hits.append(AbilityHit.create(enemy_id, damage))
	return AbilityHit.claim_meter_all(
		hits,
		DamageMeterSource.create(
			DamageMeterSource.OWNER_CHAIN_LIGHTNING, DamageMeterSource.PART_BALL_LIGHTNING
		)
	)


## Kugelblitz im Boss-Kampf: wie im Dungeon an Boss und Dienern im Umkreis, als erneute Einschläge
## (`SpellImpact.is_repeat`: Effekt-Treffer, Boss-Mechaniken zählen sie nicht als Treffer).
static func ball_lightning_in_arena(
	links: Array[SpellImpact], targets: Array[CombatTarget], words: RuneWordShape
) -> Array[SpellImpact]:
	var blasts: Array[SpellImpact] = []
	if words.ball_radius_px <= 0.0:
		return blasts
	for link in _branch_ends(links):
		var center := targets[link.target_index].hitbox.center
		var damage := link.damage_roll.damage * words.ball_damage_percent / 100.0
		for index in targets.size():
			var target := targets[index]
			if target.kind != CombatTarget.Kind.BOSS and target.kind != CombatTarget.Kind.ADD:
				continue
			var reach := words.ball_radius_px + target.hitbox.radius
			if center.distance_to(target.hitbox.center) > reach:
				continue
			var roll := DamageRoll.create(damage, false)
			roll.meter_source = DamageMeterSource.create(
				DamageMeterSource.OWNER_CHAIN_LIGHTNING, DamageMeterSource.PART_BALL_LIGHTNING
			)
			var blast := SpellImpact.create(index, target.hitbox.center, roll, true)
			blast.blast_radius_px = words.ball_radius_px
			blast.blast_center = center
			blasts.append(blast)
	return blasts


## Kugelblitz im Dungeon für die Optik: je Zweig-Ende der Glieder `links` eine Marke mit Mitte und
## Umkreis der Explosion (die Treffer selbst macht `ball_lightning_in_crowd`). Ohne das Wort keine.
static func ball_lightning_marks(
	links: Array[SpellImpact], words: RuneWordShape
) -> Array[SpellImpact]:
	var marks: Array[SpellImpact] = []
	if words.ball_radius_px <= 0.0:
		return marks
	for link in _branch_ends(links):
		var mark := SpellImpact.create(link.target_index, link.position, link.damage_roll, true)
		mark.blast_radius_px = words.ball_radius_px
		mark.blast_center = link.position
		marks.append(mark)
	return marks


## Gewitterzelle im Dungeon: der Blitz eines Gegners, der an `origin` starb (sein letzter Treffer
## machte `last_hit_damage`), am nächsten Gegner, dessen Kreis höchstens `storm_radius_px`
## entfernt ist. Ohne solchen Gegner keiner.
static func storm_bolt_in_crowd(
	origin: Vector2, last_hit_damage: float, words: RuneWordShape, enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var nearest: TargetCandidate = null
	var nearest_gap := words.storm_radius_px
	for enemy in enemies:
		var gap := origin.distance_to(enemy.position) - enemy.radius
		if gap <= nearest_gap:
			nearest_gap = gap
			nearest = enemy
	if nearest == null:
		return hits
	var bolt := AbilityHit.create(nearest.id, last_hit_damage * words.storm_damage_percent / 100.0)
	bolt.element = Element.Kind.LIGHTNING
	bolt.source_ability_id = AbilityHit.SOURCE_STORM_CELL
	bolt.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_STORM_CELL, DamageMeterSource.PART_DIRECT
	)
	hits.append(bolt)
	return hits


## Die Glieder, an denen ein Zweig endet: das letzte vor jeder Gabel (`from_first`) und das letzte
## überhaupt.
static func _branch_ends(links: Array[SpellImpact]) -> Array[SpellImpact]:
	var ends: Array[SpellImpact] = []
	for index in links.size():
		if index == links.size() - 1 or links[index + 1].from_first:
			ends.append(links[index])
	return ends
