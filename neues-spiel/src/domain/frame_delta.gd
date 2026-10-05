class_name FrameDelta
extends RefCounted
## Der Deckel für das Delta eines Frames in den Echtzeit-Läufen (Boss, später Dungeon; Beschluss
## 24). In der Referenz deckelt die Tick-Engine (`maxTickDeltaMs`); hier gibt es keinen Tick, und
## jeder Lauf deckelt selbst auf `max_frame_delta_ms` aus der `GameConfig`.


## Das Delta in Millisekunden, höchstens `max_frame_delta_ms`. Größere Lücken (Ruckler, gezogenes
## Fenster) werden verworfen, nicht nachgeholt; ein negatives Delta zählt als keine Zeit.
static func cap_ms(raw_delta_ms: float, max_frame_delta_ms: int) -> float:
	return clampf(raw_delta_ms, 0.0, float(max_frame_delta_ms))
