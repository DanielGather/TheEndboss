@abstract class_name ArenaSpell
extends RefCounted
## Der Start-Zauber der Spielfigur im Boss-Kampf als Entscheidung (PRD Kettenblitz/Pulsschlag 4.2):
## was der `PlayerSpellcaster` von jedem Zauber wissen muss, nämlich ob er bereit ist, seine
## Abklingzeit und deren volle Dauer. Je Zauber eine Unterklasse; der Feuerball
## (`FireballArenaSpell`) ist die erste. Die Werte aus den Endwerten (`SpellCombatStats`, Regel 9)
## kommen als Parameter.

## Darf jetzt gewirkt werden?
@abstract func can_cast() -> bool

## Startet die Abklingzeit beim Wurfbefehl, mit der Verringerung aus den Endwerten.
@abstract func start_cooldown(cooldown_reduction: float) -> void

## Die Abklingzeit (die Anzeige liest Restzeit und Fortschritt, Krit-Glut verkürzt sie).
@abstract func get_cooldown() -> AbilityCooldown

## Die volle Abklingzeit eines Wurfs mit dieser Verringerung.
@abstract func get_cooldown_duration_ms(cooldown_reduction: float) -> float

## Die Basis-Abklingzeit in Sekunden, vor der Verringerung (Grundwerte und Profil der Figur).
@abstract func get_base_cooldown_s() -> float

## Die Features der Schlüsselknoten und Runen im Boss-Kampf; ihr Element ist das der Treffer.
@abstract func get_boost() -> BossFireballBoost

## Die Figur ist geblinkt (Blinkfeuer: die nächsten Würfe sind kritisch).
@abstract func on_blink() -> void

## Welcher Start-Zauber (Fähigkeitenleiste: Bild auf dem Platz `fire`).
@abstract func get_ability_id() -> DungeonAbility.Id


## Ein Frame: Abklingzeit und Stapel. Der Feuerball lässt beides in seiner Waffe laufen.
func advance(_delta_ms: float) -> void:
	pass
