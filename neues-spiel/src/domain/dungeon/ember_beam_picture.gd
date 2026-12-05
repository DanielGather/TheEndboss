class_name EmberBeamPicture
extends RefCounted
## Was die Anzeige des Glutstrahls von seiner Form wissen muss (PRD Talentbäume der Zauber 8, Etappe
## 13a), je Bild vom `EmberBeamStartSpell` gefüllt: die Nebenstrahlen des Prismas mit ihrer eigenen
## Hitze und ihrem Element (Spektrum), die Nebenstrahlen der Rune Streulicht, der Kegel des
## Schweißbrenners mit den Gegnern darin und die kreisenden Strahlen des Leuchtfeuers. Nur Anzeige:
## Wen der Strahl trifft, steht schon fest. Leer, wenn der Strahl nicht brennt.

## Die Form des Strahls (Rang 4 seines Baums).
var form: EmberBeamTalents.Form = EmberBeamTalents.Form.NONE
## Prisma: wo seine Nebenstrahlen enden, wie heiß jeder ist (0 bis 1) und welches Element er hat
## (`NONE` = das des Strahls; Spektrum: die übrigen).
var prism_ends: PackedVector2Array = PackedVector2Array()
var prism_heat: PackedFloat32Array = PackedFloat32Array()
var prism_elements: Array[Element.Kind] = []
## Rune Streulicht: wo ihre Nebenstrahlen enden (ohne eigene Hitze).
var split_ends: PackedVector2Array = PackedVector2Array()
## Schweißbrenner: die ganze Öffnung des Kegels in Grad (0 = kein Kegel) und die Gegner darin.
var cone_deg: float = 0.0
var cone_ends: PackedVector2Array = PackedVector2Array()
## Reichweite des Strahls in diesem Bild (Kegel und Leuchtfeuer).
var range_px: float = 0.0
## Leuchtfeuer: von wo die Strahlen ausgehen (Mitte der Figur) und wohin sie zeigen (Bogenmaß).
var beacon_origin: Vector2 = Vector2.ZERO
var beacon_angles: PackedFloat32Array = PackedFloat32Array()
