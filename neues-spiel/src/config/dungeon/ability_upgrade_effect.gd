@abstract class_name AbilityUpgradeEffect
extends Resource
## Basis aller Level-up-Effekte (`AbilityUpgradeEffect` in abilityUpgradeTypes.ts in TheIdle, dort
## eine Union aus 12 Varianten mit `type`-Text). Jede Art ist eine eigene Klasse mit ihren
## Pflichtfeldern (Regel 4); eine Instanz der Basis gibt es nie. Statt eines `if effect.type === …`
## je Effekt trägt jeder Effekt sich selbst in eine `AbilityEffectTally` ein: Die Berechnungen
## (`AbilityStats`, `FlameCloakStats`, `MeteorShowerStats`) lesen nur die Summe.

## Kein Fähigkeits-Id (`get_granted_ability_id`).
const NO_ABILITY: int = -1

## Trägt den Effekt eines Picks in die Summe ein (`computeEffectiveAbilityStats` und die
## `compute*Stats` der Referenz). Die Summe wird nur hier verändert.
@abstract func accumulate_into(tally: AbilityEffectTally) -> void

## Die Stärke dieses Picks als Text für das Level-up-Overlay ("+5 % Schaden"): Die Zahlen kommen
## aus diesem Effekt, die Vorlage aus den `UpgradeStrengthTexts` (eine Funktion je Art dort).
@abstract func describe_strength(texts: UpgradeStrengthTexts) -> String

## Prüft sich selbst (Regel 8). Leere Liste = gültig.
@abstract func validate() -> Array[String]


## Schaltet dieser Effekt die Fähigkeit frei? Nur `UnlockAbilityEffect` antwortet mit Ja (der
## Dev-Filter `LevelUpChoices.filter_disabled_ability_options` fragt danach).
func unlocks(_ability_id: DungeonAbility.Id) -> bool:
	return false


## Die Fähigkeit, die dieser Effekt aktiv macht (`DungeonAbility.Id`), oder `NO_ABILITY`. Der
## Pool braucht es für die Obergrenze gleichzeitig aktiver Fähigkeiten.
func get_granted_ability_id() -> int:
	return NO_ABILITY


## Wie viel des fehlenden Lebens die Wahl sofort heilt (0 bis 1), 0 = nichts. Die Welt führt es
## über `PlayerVitals.heal` aus (`InstantUpgradeEffects`).
func get_instant_heal_missing_fraction() -> float:
	return 0.0


## Aus welcher Quelle diese Heilung kommt (`PlayerVitals.SOURCE_*`). Eine Belohnung
## (`SOURCE_REWARD`) wird nicht von Geisterbrand gemindert.
func get_heal_source() -> StringName:
	return PlayerVitals.SOURCE_UPGRADE


## Wie viel EXP die Wahl sofort gibt, 0 = nichts.
func get_instant_xp() -> int:
	return 0


## Wirkt der Effekt auf eine Fähigkeit mit diesen Tags (`AbilityTag`-Bitfeld)? Die meisten gelten
## für jede Fähigkeit; `AreaBonusEffect` nur für Flächen und Auren.
func applies_to_tags(_ability_tags: int) -> bool:
	return true


## Nur für die Anzeige „wirkt nicht mit …“ (`SpellFit`): die Tags, ohne die der Effekt nichts
## bewirkt, obwohl `applies_to_tags` ihn zulässt (Geschoss-Eigenschaften brauchen Projektil). 0 =
## keine.
func get_needed_tags() -> int:
	return 0


## Nur für die Anzeige `SpellFit`: Ist der Effekt ein Preis (ein Abzug) statt eines Bonus?
func is_price() -> bool:
	return false


## Dieser Effekt ohne seine Abzüge an Schaden, Abklingzeit, Radius und Tempo (Zusatzbonus
## Entfesselt einer verderbten Rune). Die Basis hat keine und gibt sich selbst zurück; ein Effekt
## mit Abzug gibt eine Kopie zurück, nie sich selbst verändert (er stammt aus einer `.tres`).
func without_price() -> AbilityUpgradeEffect:
	return self


## Zählt dieser Effekt mehrfach, wenn er mehrfach wirkt (Zusatzboni Glaskern und Gefräßig)? Die
## Basis ja; Effekte, bei denen „mehrere nicht doppelt zählen“, sagen nein – dann zahlt die Rune
## ihren Preis auch nur einmal.
func stacks_with_copies() -> bool:
	return true


## Das Element, das die Fähigkeit haben muss, damit der Effekt wirkt (PRD Elemente und Zustände
## 6.2: Brand und Lauffeuer verstärken nur Feuer); `NONE` = wirkt bei jedem Element.
func get_required_element() -> Element.Kind:
	return Element.Kind.NONE


## Nur für einen Start-Zauber dieses Elements ziehbar (Wandelkarten, PRD Karten 8.3); `NONE` = für
## jeden.
func get_required_start_element() -> Element.Kind:
	return Element.Kind.NONE


## Die Art des Effekts für die Auswahl: Verbesserung, außer ein Effekt sagt etwas anderes.
func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.IMPROVEMENT


## Meldungen, wenn `percent` nicht in (0, 100] liegt (die Referenz: "0-100"); sonst leer.
func _find_percent_problems(percent: float) -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(percent) or percent <= 0.0 or percent > 100.0:
		problems.append("percent muss größer als 0 und höchstens 100 sein (ist %s)." % percent)
	return problems
