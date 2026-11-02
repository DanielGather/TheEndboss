class_name FirestormStep
extends RefCounted
## Was der Feuersturm in einem Schritt bewirkt (`FirestormAbility.advance`): die Treffer des Wirbels
## und des Pulses (getrennt, sie haben verschiedene Lebensraub-Koeffizienten), die Bewegung der
## gesaugten Gegner, der Faktor, mit dem der Wirbel jetzt gezeichnet wird, und ob der Puls seinen
## Höhepunkt erreicht hat (für Wackeln und Lichtblitz).

## Treffer des Wirbels in diesem Schritt.
var tick_hits: Array[AbilityHit] = []
## Treffer des Pulses am Höhepunkt (höchstens einmal je Puls).
var pulse_hits: Array[AbilityHit] = []
## Gegner-ID → Verschiebung in diesem Schritt (Richtung Figur).
var pulls: Dictionary[String, Vector2] = {}
## Der Faktor auf den Radius des Wirbels (1, beim Puls bis zu seiner Ausdehnung).
var scale: float = 1.0
## Hat der Puls in diesem Schritt seinen Höhepunkt erreicht?
var reached_peak: bool = false
