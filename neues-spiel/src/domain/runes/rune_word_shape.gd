class_name RuneWordShape
extends RefCounted
## Was die Zusatzregeln der Runenwörter am Hauptzauber ändern (PRD Zauber, Auslöser, Runenwörter 6,
## Etappe 13), im Dungeon (`EffectiveAbilityStats`) und im Boss-Kampf (`BossFireballBoost`)
## gleich. Die Effekte der Wörter (`RuneWordEffect`) füllen es beim Aufsummieren
## (`AbilityEffectTally`); danach wird es nur gelesen. Zwei gleiche Wörter zählen nicht doppelt:
## Es gelten die stärksten Werte. Ohne Wort ändert es nichts.

## Sperrfeuer: jeder wievielte Wurf (0 = kein Sperrfeuer), wie viel-mal so viele Geschosse und um
## wie viel Grad jedes zusätzliche gedreht ist.
var barrage_every: int = 0
var barrage_factor: int = 1
var barrage_spread_deg: float = 0.0
## Sonnenrad: Winkel der Spirale in Grad (0 = kein Sonnenrad) und zusätzlicher Durchschlag der
## Geschosse des Rings.
var spiral_angle_deg: float = 0.0
var spiral_extra_pierce: int = 0
## Jägerinstinkt: Prozent mehr Schaden je Durchschlag (0 = kein Jägerinstinkt).
var hunt_damage_percent: float = 0.0
## Querschläger: zusätzliche Teile beim ersten Abprallen (0 = keiner) und ihr Winkel zueinander.
var split_copies: int = 0
var split_spread_deg: float = 0.0
## Wintergrab: Kälte der Explosion je Getroffenem im Dungeon und Füllung der Frostleiste im
## Boss-Kampf (0 = kein Wintergrab).
var winter_chill_points: float = 0.0
var winter_boss_frost_points: float = 0.0
## Gewitterzelle: Anteil des letzten Treffers in Prozent (0 = keine), Blitze je Sekunde und
## Sprungweite.
var storm_damage_percent: float = 0.0
var storm_per_second: int = 0
var storm_radius_px: float = 0.0
## Kugelblitz: Umkreis der Explosion am Ende jedes Zweigs (0 = keiner) und ihr Anteil in Prozent.
var ball_radius_px: float = 0.0
var ball_damage_percent: float = 0.0
## Herzfeuer: ab diesem Anteil des Lebens (0 bis 1) so viel Prozent mehr Schaden (0 = kein
## Herzfeuer). Die Kosten je Wurf trägt `CorruptionShape.cast_life_cost_share`.
var heart_life_threshold: float = 0.0
var heart_damage_bonus_percent: float = 0.0
## Mahlstrom: innerer Anteil des Radius und Prozent mehr Schaden dort (0 = kein Mahlstrom).
var maelstrom_inner_share: float = 0.0
var maelstrom_damage_bonus_percent: float = 0.0
## Weltenherz: so viel Prozent ihres Radius beim Legen wächst eine liegende Fläche je Sekunde.
var ground_growth_percent_per_s: float = 0.0


func set_barrage(every_nth_cast: int, projectile_factor: int, spread_deg: float) -> void:
	var is_first := barrage_every == 0
	barrage_every = every_nth_cast if is_first else mini(barrage_every, every_nth_cast)
	barrage_factor = maxi(barrage_factor, projectile_factor)
	barrage_spread_deg = maxf(barrage_spread_deg, spread_deg)


func set_sun_wheel(angle_deg: float, extra_pierce: int) -> void:
	spiral_angle_deg = maxf(spiral_angle_deg, angle_deg)
	spiral_extra_pierce = maxi(spiral_extra_pierce, extra_pierce)


func set_hunt(damage_percent: float) -> void:
	hunt_damage_percent = maxf(hunt_damage_percent, damage_percent)


func set_split_bounce(copies: int, spread_deg: float) -> void:
	split_copies = maxi(split_copies, copies)
	split_spread_deg = maxf(split_spread_deg, spread_deg)


func set_winter_grave(chill_points: float, boss_frost_points: float) -> void:
	winter_chill_points = maxf(winter_chill_points, chill_points)
	winter_boss_frost_points = maxf(winter_boss_frost_points, boss_frost_points)


func set_storm_cell(damage_percent: float, per_second: int, radius_px: float) -> void:
	storm_damage_percent = maxf(storm_damage_percent, damage_percent)
	storm_per_second = maxi(storm_per_second, per_second)
	storm_radius_px = maxf(storm_radius_px, radius_px)


func set_ball_lightning(radius_px: float, damage_percent: float) -> void:
	ball_radius_px = maxf(ball_radius_px, radius_px)
	ball_damage_percent = maxf(ball_damage_percent, damage_percent)


func set_heart_fire(life_threshold: float, damage_bonus_percent: float) -> void:
	var is_first := heart_damage_bonus_percent <= 0.0
	heart_life_threshold = (
		life_threshold if is_first else minf(heart_life_threshold, life_threshold)
	)
	heart_damage_bonus_percent = maxf(heart_damage_bonus_percent, damage_bonus_percent)


func set_maelstrom(inner_share: float, damage_bonus_percent: float) -> void:
	maelstrom_inner_share = maxf(maelstrom_inner_share, inner_share)
	maelstrom_damage_bonus_percent = maxf(maelstrom_damage_bonus_percent, damage_bonus_percent)


func set_ground_growth(percent_per_s: float) -> void:
	ground_growth_percent_per_s = maxf(ground_growth_percent_per_s, percent_per_s)


## Sonnenrad: Fliegen die Geschosse des Rings in einer Spirale?
func has_spiral() -> bool:
	return spiral_angle_deg > 0.0


## Herzfeuer: Faktor auf den Schaden eines Wurfs bei diesem Anteil des Lebens (0 bis 1).
func get_heart_factor(life_fraction: float) -> float:
	if heart_damage_bonus_percent <= 0.0 or life_fraction < heart_life_threshold:
		return 1.0
	return 1.0 + heart_damage_bonus_percent / 100.0


## Mahlstrom: Faktor auf den Treffer einer Fläche mit Radius `radius_px` an einem Ziel, dessen
## nächster Punkt `gap_px` von der Mitte entfernt ist.
func get_maelstrom_factor(gap_px: float, radius_px: float) -> float:
	if maelstrom_damage_bonus_percent <= 0.0 or gap_px > radius_px * maelstrom_inner_share:
		return 1.0
	return 1.0 + maelstrom_damage_bonus_percent / 100.0
