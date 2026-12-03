class_name Element
extends RefCounted
## Die Art eines Schadens (PRD Elemente und Zustände 4.1). Das Element einer Fähigkeit ergibt sich
## aus ihren Tags (`AbilityTag.Tag` Feuer, Frost, Blitz; höchstens eins je Fähigkeit), das eines
## Treffers setzt seine Quelle (`AbilityHit.element`). NONE ist Schaden ohne Art, z. B. ein
## Aufprall.

enum Kind {
	NONE,
	FIRE,
	FROST,
	LIGHTNING,
}


## Das Element zu diesen Tags (Bitfeld); NONE ohne Element-Tag. Bei mehreren gewinnt das erste in
## der Reihenfolge von `Kind` (`AbilityTraits.validate` lehnt mehrere ab).
static func from_tags(tags: int) -> Kind:
	for kind: Kind in [Kind.FIRE, Kind.FROST, Kind.LIGHTNING]:
		if (tags & get_tag(kind)) != 0:
			return kind
	return Kind.NONE


## Wie viele Element-Tags dieses Bitfeld trägt.
static func count_tags(tags: int) -> int:
	var count := 0
	for kind: Kind in [Kind.FIRE, Kind.FROST, Kind.LIGHTNING]:
		if (tags & get_tag(kind)) != 0:
			count += 1
	return count


## Die Tags mit genau diesem Element: Alle Element-Tags fallen weg, das von `kind` kommt dazu
## (NONE = ohne Element).
static func replace_tag(tags: int, kind: Kind) -> int:
	var without := tags
	for each_kind: Kind in [Kind.FIRE, Kind.FROST, Kind.LIGHTNING]:
		without &= ~get_tag(each_kind)
	return without | get_tag(kind)


## Das Tag dieses Elements; 0 für NONE.
static func get_tag(kind: Kind) -> int:
	match kind:
		Kind.FIRE:
			return AbilityTag.Tag.FIRE
		Kind.FROST:
			return AbilityTag.Tag.FROST
		Kind.LIGHTNING:
			return AbilityTag.Tag.LIGHTNING
	return 0
