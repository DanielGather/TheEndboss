class_name EncyclopediaSubject
extends RefCounted
## Worüber ein Kapitel der Enzyklopädie erzählt: ein Dungeon oder ein Boss mit seinen freien Stufen.
## Gebaut von der `EncyclopediaSource`; nach `create` nie verändert.

## Eindeutig über Dungeons und Bosse hinweg.
var id: String
## Der Name.
var title: String
## Akzentfarbe (Regel 14).
var accent_color: Color
## Gesperrtes erscheint als "???".
var is_unlocked: bool
## Die kleinste und die höchste freie Stufe (gleich = keine Wahl).
var min_tier: int
var max_tier: int
## Die Stufe, mit der die Seite beginnt.
var start_tier: int

## Eigene Beschriftung je Stufe ab `min_tier` (Bosse: die Zahl der Bedingungen); leer = „Stufe 3“.
var _tier_labels: PackedStringArray = PackedStringArray()
## Baut den Inhalt einer Stufe: `func(tier: int) -> DungeonInfoData`.
var _build: Callable


static func create(
	subject_id: String,
	subject_title: String,
	color: Color,
	unlocked: bool,
	tiers: Vector2i,
	first_tier: int,
	build: Callable
) -> EncyclopediaSubject:
	var subject := EncyclopediaSubject.new()
	subject.id = subject_id
	subject.title = subject_title
	subject.accent_color = color
	subject.is_unlocked = unlocked
	subject.min_tier = tiers.x
	subject.max_tier = maxi(tiers.x, tiers.y)
	subject.start_tier = subject.clamp_tier(first_tier)
	subject._build = build
	return subject


## Beschriftet die Stufen mit eigenen Texten; gibt das Thema zurück.
func with_tier_labels(labels: PackedStringArray) -> EncyclopediaSubject:
	_tier_labels = labels
	return self


## Die Beschriftung dieser Stufe; `tier_format` (Platzhalter `{tier}`) gilt ohne eigene Texte.
func describe_tier(tier: int, tier_format: String) -> String:
	if _tier_labels.is_empty():
		return tier_format.format({"tier": str(tier)})
	return _tier_labels[tier - min_tier]


## Nur freie Stufen: Was später kommt, bleibt ein Geheimnis.
func clamp_tier(tier: int) -> int:
	return clampi(tier, min_tier, max_tier)


func build_info(tier: int) -> DungeonInfoData:
	return _build.call(tier) as DungeonInfoData
