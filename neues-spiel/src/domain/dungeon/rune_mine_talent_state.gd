class_name RuneMineTalentState
extends RefCounted
## Was die Talente der Runenmine an einer liegenden Mine merken (PRD Talentbäume der Zauber 7.4, nur
## im Dungeon, `RuneMine.talent_state`). Was einmal je Mine geschieht (Doppelsprung, Teilung des
## Bombardements, Zweitzündung), löst sich an einer Folge-Mine nie noch einmal aus.

## Die Gruppe der kleinen Minen des Glyphenkreises (`RuneMine.group`, eigene Höchstzahl).
const GROUP_RING: int = 1
## Die Gruppe der Minen ohne Höchstzahl (Hälfte des Bombardements, neue Bombe der Zweitzündung).
const GROUP_FREE: int = 2
## Die „Höchstzahl“ der Gruppe ohne Grenze.
const UNLIMITED: int = 1 << 30

## Nachbeben: der beim Legen gewürfelte Schaden des Bebens (mit eigenem Krit); `null` = ohne.
var aftershock_roll: DamageRoll = null
## Springmine: der Gegner, den sie anspringt (leer = noch keiner).
var leap_target_id: String = ""
## Bombardement: Hat sie sich schon geteilt (oder ungeteilt angesprungen)?
var has_split: bool = false
## Ist sie selbst eine Folge (Hälfte, neue Bombe)? Dann löst sie nichts Weiteres aus.
var is_follow_up: bool = false
## Glyphenkreis: die Nummer ihres Rings (0 = keiner).
var ring_id: int = 0
## Leichenrune (Entwicklung, PRD Karten 9.4): Liegt sie, weil ein Gegner durch eine Mine starb?
var is_corpse: bool = false
