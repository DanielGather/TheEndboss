class_name DamageMeterInfoBuilder
extends RefCounted
## Die Seite „Schadensstatistik“ (PRD Damage-Meter A9, Regel 12) im Regeln-Fenster und in der
## Enzyklopädie: die Erklärung, was das Damage-Meter zählt, und die Begriffe (DPS seit Erhalt,
## effektiver Schaden, Overkill, Absorb) mit „i“-Tooltip wie auf der Seite „Begriffe“. Alle Texte
## aus der `DamageMeterInfoConfig` an der `DungeonInfoUiConfig`; reine Funktion (Regel 5).


## Die Abschnitte der Seite; ohne Texte keine.
static func build(texts: DungeonInfoUiConfig) -> Array[InfoSection]:
	var info := texts.damage_meter_info
	var sections: Array[InfoSection] = []
	if info == null:
		return sections
	var category := InfoSection.Category.DAMAGE_METER
	var intro := InfoSection.create(info.intro_heading, category)
	for line in info.intro_lines:
		intro.add(InfoLine.create(line))
	sections.append(intro)
	var terms := InfoSection.create(info.terms_heading, category)
	for term in info.terms:
		var tooltip_text := (
			texts
			. term_tooltip_format
			. format(
				{
					"explanation": term.explanation,
					"affected": term.affected_abilities,
					"boosted_by": term.boosted_by,
				}
			)
		)
		var line_text := texts.term_line_format.format(
			{"term": term.term, "explanation": term.explanation}
		)
		terms.add(InfoLine.create(line_text).with_tooltip(tooltip_text).with_swatch(term.color))
	sections.append(terms)
	return sections
