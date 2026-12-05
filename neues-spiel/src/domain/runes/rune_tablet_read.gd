class_name RuneTabletRead
extends Outcome
## Eine Runentafel lesen (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Sie verrät ein
## zufälliges Wort, das der Spieler noch nicht kennt, und wird dabei verbraucht. Ohne Tafel
## RUNE_NOT_OWNED, ohne unbekanntes Wort RUNE_TABLET_NOTHING_TO_REVEAL (die Tafel bleibt). Erst
## `plan` (entscheidet), dann `apply` (Regel 5); der Zufall kommt als Parameter.

## Der Besitz danach (eine Tafel weniger).
var holdings_after: ItemHoldings
## Das verratene Wort.
var word: RuneWordDef


func _init() -> void:
	super(true, "", "")


## Entscheidet: Tafel im Besitz, ein unbekanntes Wort, gleichverteilt gewählt (ein Wurf).
static func plan(
	save_data: SaveData, game_content: GameContent, rng: RandomNumberGenerator
) -> Outcome:
	var catalog := game_content.runes.words if game_content.runes != null else null
	var tablet := catalog.tablet if catalog != null else null
	if tablet == null or save_data.holdings.count_of(tablet.item_id) <= 0:
		return Outcome.failure(ErrorCodes.RUNE_NOT_OWNED, "Keine Runentafel in Taschen oder Lager.")
	var unknown := RuneWordDiscovery.find_unknown(
		save_data.meta_progression.known_rune_word_ids, catalog
	)
	if unknown.is_empty():
		return Outcome.failure(
			ErrorCodes.RUNE_TABLET_NOTHING_TO_REVEAL, "Alle Runenwörter sind schon bekannt."
		)
	var read := RuneTabletRead.new()
	read.word = unknown[rng.randi_range(0, unknown.size() - 1)]
	read.holdings_after = save_data.holdings.with_taken(tablet.item_id, 1, game_content)
	return read


## Wendet an: Tafel weg, Wort bekannt.
func apply(save_data: SaveData) -> SaveData:
	var known := save_data.meta_progression.known_rune_word_ids.duplicate()
	known.append(String(word.id))
	return save_data.with_holdings(holdings_after).with_meta_progression(
		save_data.meta_progression.with_known_rune_words(known)
	)


## Der Hinweis für den Spieler: Name und Runenfolge des Worts.
func describe(game_content: GameContent) -> String:
	var tablet := game_content.runes.words.tablet
	return (
		tablet
		. revealed_format
		. format(
			{
				"name": word.display_name,
				"runes":
				RuneWordDiscovery.describe_runes(word, game_content.runes, tablet.rune_separator),
			}
		)
	)
