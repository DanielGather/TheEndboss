class_name CompanionShape
extends RefCounted
## Was die Begleiter-Runen an den Glutgeistern ändern (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe
## 3), im Dungeon und im Boss-Kampf gleich: mehr Geister (Rudel) und frühes Erlöschen mit Explosion
## (Opferglut). Dazu der Seelenrufer (PRD 4.8, Etappe 6): schnellerer Angriff, mehr Reichweite,
## schnellere Neubildung (`CompanionBoostEffect`), Wiederkehr (`CompanionReturnEffect`) und Erbe:
## Geschoss-Runen, die über `StaffRuneRules.inherited_rune_ids` zu den Geistern passen, wirken so
## (`inherit_from`): Durchbohren lässt einen Stoß weitere Gegner treffen, Glutbersten lässt jeden
## Stoß explodieren, Schnelle Geschosse beschleunigen den Angriffstakt, je 2 zusätzliche Geschosse
## (Mehrfachprojektile, Feuerring) geben einen Geist. Die Summe der Effekte (`AbilityEffectTally`)
## füllt das Objekt; danach wird es nur gelesen. Ohne Rune ändert es nichts.

## So viele zusätzliche Geschosse geben einen weiteren Geist (Erbe; kein Spielwert, PRD 4.8).
const PROJECTILES_PER_SPIRIT: int = 2

## Rudel und Seelenrufer: So viele Geister mehr, additiv.
var extra_spirits: int = 0
## Verstärkung (Mechanik-Karte, PRD Karten 7): so viele Geister mehr, auch über die Höchstzahl.
var card_extra_spirits: int = 0
## Glutzerfall (Mechanik-Karte): Die Geister explodieren beim Erlöschen, ohne kürzer zu leben.
var burns_out_by_card: bool = false
## Opferglut: Lebensdauer eines Geists in Millisekunden; 0 = ohne Opferglut.
var burnout_lifetime_ms: float = 0.0
## Opferglut: Schaden der Explosion in Prozent eines Stoßes.
var burnout_percent: float = 0.0
## Opferglut: Umkreis der Explosion.
var burnout_radius_px: float = 0.0
## Seelenrufer: Prozent schnellerer Angriffstakt, Prozent mehr Reichweite (Umkreis der Suche) und
## so viele Millisekunden schnellere Neubildung, je additiv.
var attack_speed_percent: float = 0.0
var range_percent: float = 0.0
var reform_faster_ms: float = 0.0
## Wiederkehr: Explosion eines erlöschenden Geists in Prozent eines Stoßes und ihr Umkreis;
## 0 = ohne.
var return_percent: float = 0.0
var return_radius_px: float = 0.0
## Erbe: weitere Gegner je Stoß (Durchbohren), Explosion je Stoß (Glutbersten: Umkreis, Anteil),
## Prozent schnellerer Sturz (Schnelle Geschosse) und Geister aus zusätzlichen Geschossen.
var strike_pierce: int = 0
var strike_burst_radius_px: float = 0.0
var strike_burst_multiplier: float = 0.0
var dive_speed_percent: float = 0.0
var projectile_spirits: int = 0
## Ist Erbe vergeben (`CompanionInheritEffect`)? Nur dann übernimmt `inherit_from` etwas.
var inherits: bool = false


## Übernimmt, was Geschoss-Runen in `tally` eingetragen haben (Erbe). Ohne Erbe bleibt alles
## bei 0.
func inherit_from(tally: AbilityEffectTally) -> void:
	if not inherits:
		return
	strike_pierce = tally.pierce_hit_limit
	strike_burst_radius_px = tally.explosion_radius_px
	strike_burst_multiplier = (
		tally.explosion_damage_multiplier if strike_burst_radius_px > 0.0 else 0.0
	)
	dive_speed_percent = tally.projectile_speed_bonus_percent
	projectile_spirits = (
		(AbilityStats.build_projectile_plans(tally).size() - 1) / PROJECTILES_PER_SPIRIT
	)


## Explodieren die Geister beim Erlöschen (Opferglut)?
func has_burnout() -> bool:
	return burnout_lifetime_ms > 0.0 or burns_out_by_card


## Explodieren erlöschende Geister und kehren sofort zurück (Wiederkehr)?
func has_return() -> bool:
	return return_percent > 0.0


## Die Lebensdauer eines Geists: die der Config, mit Opferglut höchstens deren.
func get_lifetime_ms(config_lifetime_ms: float) -> float:
	if burnout_lifetime_ms <= 0.0:
		return config_lifetime_ms
	return minf(config_lifetime_ms, burnout_lifetime_ms)


## Die Neubildung: die der Config, schneller mit dem Seelenrufer, mit Wiederkehr sofort.
func get_reform_ms(config_reform_ms: float) -> float:
	if has_return():
		return 0.0
	return maxf(0.0, config_reform_ms - reform_faster_ms)


## Der Angriffstakt: der aus den Werten, schneller mit Seelenrufer und Schnellen Geschossen (Erbe).
func get_attack_interval_ms(interval_ms: float) -> float:
	return interval_ms / (1.0 + (attack_speed_percent + dive_speed_percent) / 100.0)


## Der Umkreis der Suche: der aus den Werten, mit dem Seelenrufer größer.
func get_range_px(range_px: float) -> float:
	return range_px * (1.0 + range_percent / 100.0)


## Wie viele Geister: die der Config plus Rudel, Seelenrufer und Erbe, höchstens `max_spirits` und
## mindestens einer (Engführung zieht ab); dazu die der Karte Verstärkung.
func get_spirit_count(config_count: int, max_spirits: int) -> int:
	var count := mini(config_count + extra_spirits + projectile_spirits, max_spirits)
	return maxi(1, count) + card_extra_spirits


## Faktor auf einen Stoß für die Explosion.
func get_burnout_factor() -> float:
	return burnout_percent / 100.0


## Die Explosionen eines erlöschenden Geists (Opferglut, Wiederkehr; beide, wenn beide da sind): je
## Explosion Faktor auf einen Stoß (x) und Umkreis vor dem Flächen-Faktor (y).
func get_burnout_bursts() -> Array[Vector2]:
	var bursts: Array[Vector2] = []
	if has_burnout():
		bursts.append(Vector2(get_burnout_factor(), burnout_radius_px))
	if has_return():
		bursts.append(Vector2(return_percent / 100.0, return_radius_px))
	return bursts
