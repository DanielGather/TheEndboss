@abstract class_name TalentPreviewSpell
extends RefCounted
## Ein Zauber in der Vorschau der Formen (`TalentFormPreview`), der nicht wie Kettenblitz und
## Pulsschlag über `StartSpellFx` wirft (PRD Talentbäume der Zauber 8, Etappe 13a): Frostlanze
## (`TalentPreviewLance`, fliegende Geschosse) und Glutstrahl (`TalentPreviewBeam`, brennt jedes
## Bild). Die Vorschau gibt die Zeit vor; die Übungsziele nehmen keinen Schaden.

## Ein Wurf von der Figur `figure` auf das erste Übungsziel.
@abstract func cast(figure: Vector2, targets: Array[TargetCandidate]) -> void

## Ein Bild von `delta_ms` Millisekunden.
@abstract func advance(delta_ms: float, figure: Vector2, targets: Array[TargetCandidate]) -> void

## Die Optik, die gerade läuft (ein Knoten auf der Bühne der Vorschau).
@abstract func get_view() -> Node2D
