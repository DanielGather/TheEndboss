@abstract class_name TalentPreviewSpell
extends RefCounted
## Ein Zauber in der Vorschau der Formen (`TalentFormPreview`), der nicht wie Kettenblitz und
## Pulsschlag über `StartSpellFx` wirft (PRD Talentbäume der Zauber 8, Etappe 13a): Frostlanze
## (`TalentPreviewLance`, fliegende Geschosse) und Glutstrahl (`TalentPreviewBeam`, brennt jedes
## Bild), seit Etappe 13b auch Glutgeister (`TalentPreviewSpirits`) und Runenmine
## (`TalentPreviewMine`). Die Vorschau gibt die Zeit vor; die Übungsziele nehmen keinen Schaden.

## Eigener Abstand zweier Würfe in Millisekunden; 0 = der der Vorschau.
var cast_interval_ms: float = 0.0
## So viele Millisekunden läuft der Zauber still, bevor das erste Bild zu sehen ist (die Form
## braucht Zeit, bis sie sichtbar wird: Ring, Schwarm, tickende Bomben); 0 = keine.
var warmup_ms: float = 0.0

## Ein Wurf von der Figur `figure` auf das erste Übungsziel.
@abstract func cast(figure: Vector2, targets: Array[TargetCandidate]) -> void

## Ein Bild von `delta_ms` Millisekunden.
@abstract func advance(delta_ms: float, figure: Vector2, targets: Array[TargetCandidate]) -> void

## Die Optik, die gerade läuft (ein Knoten auf der Bühne der Vorschau).
@abstract func get_view() -> Node2D
