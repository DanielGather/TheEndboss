# Sprites

Inventur der Sprite-Sheets in `assets/charakter/wizard/` (Spielfigur und Feuerball) und `assets/boss/` (Warlock). Jedes PNG wurde geöffnet und in Einzelbilder zerlegt (Inhaltsbox je Bild, vergrößerter Kontaktbogen); die Bildzuordnung unten ist daran geprüft, nicht aus den Configs abgeschrieben.

**Gemeinsame Form aller zehn Sheets:** eine Zeile, Bilder 100×100 px nebeneinander, Bild *n* (1-basiert) liegt bei x = (*n* − 1) · 100, y = 0. Alle Figuren schauen nach **rechts**; nach links wird gespiegelt. Die Breite jedes Sheets ist ein ganzes Vielfaches von 100, kein Rest.

**Vergleich mit der Referenz:** Alle zehn Dateien sind **byte-identisch** (SHA-256) mit denen aus `TheIdle/public/assets/charakter/wizard/` und `TheIdle/public/assets/bosses/`. Damit gelten die Werte aus `wizard.config.ts`, `wizardFireball.config.ts` und `warlock.config.ts` unverändert (Anker, Skalierung, Fußversatz, Mündungspunkt, Hitbox-Radius, fps). Die Gameplay-Werte (Geschwindigkeit, Schaden, Abklingzeit) stammen nie aus den Bildern, sondern aus den Charakterwerten und den Gameplay-Configs. Hinweis: `wizard.config.ts` nennt als Ordner noch `assets/player/wizard/`, die Dateien liegen in der Referenz aber unter `public/assets/charakter/wizard/`.

## Bildzuordnung

| Datei | Bild (px) | Bilder | Inhalt der Bilder (1-basiert) | Config |
|---|---|---|---|---|
| `charakter/wizard/Wizard_Idle.png` | 600×100 | 6 | 1–6 Stehen, Atmen (Stab in der rechten Hand); Bild 3 und 4 sind ein Pixel höher | `idle`: Bilder 1–6, 6 fps, Schleife |
| `charakter/wizard/Wizard_Walk.png` | 800×100 | 8 | 1–8 Laufzyklus, Kopf wippt (Bild 4 und 8 am tiefsten) | `walk`: Bilder 1–8, 10 fps, Schleife |
| `charakter/wizard/Wizard_Cast.png` | 900×100 | 9 | 1–3 Stab hoch (Ruhe), 4 Stab zum Ausholen über dem Kopf, **5–9 Schussphase**: Stab nach vorn gestreckt (5), Funken (6, 7, 8, orange glühend), zurück (9) | `cast`: nur Bilder 5–9, 16 fps, einmal (7b) |
| `charakter/wizard/Wizard_Death.png` | 400×100 | 4 | 1–2 Stehen, 3 sinkt nach vorn, 4 liegt am Boden (Stab rechts neben dem Kopf) | `death`: Bilder 1–4, 8 fps, einmal, bleibt auf Bild 4 (7d) |
| `charakter/wizard/Wizard_Fireball.png` | 700×100 | 7 | **1–4 Flug** (Kopf rechts, Schweif links, Flackern), **5–7 Einschlag** (roter, oranger, heller Kreis wächst) | Feuerball (7b): Flug 1–4, 12 fps, Schleife; Einschlag 5–7, 14 fps, einmal |
| `boss/Warlock_Walk.png` | 800×100 | 8 | 1–8 Laufzyklus | `walk`: 8 Bilder, 10 fps (7c) |
| `boss/Warlock_Attack02.png` | 600×100 | 6 | 1–2 Ruhe, 3–5 Stabkugel glüht auf (Bild 4 mit den meisten Funken, „Freisetzung“), 6 zurück | `cast`: 6 Bilder, 12 fps; `release_frame` 4 (7c) |
| `boss/Warlock_Attack02_Effect.png` | 900×100 | 9 | 1 dünne Linie (1 px breit), **2 Wellenlinie** (3 px breit, Inhalt x 48–51, y 8–58), **3 Feuersäule Warnring**, **4–7 Feuersäule im Schaden**, **8–9 Ausklingen** | Welle: Bild 2 mit Rechteck (48, 8, 3, 50); Säule: Warnung `[3]`, Schaden `[4, 5, 6, 7]`, Ausklingen `[8, 9]` (7c) |
| `boss/Warlock_Hurt.png` | 400×100 | 4 | 1–4 gleiche Silhouette (317 Pixel), Bild 2 rot übermalt (Treffer-Blitz) | `hurt`: 4 Bilder, 14 fps, 600 ms Mindestabstand (7c) |
| `boss/Warlock_Death.png` | 1100×100 | 11 | 1–7 Zusammenbruch (5 dunkel, 6 zerfasert, 7 Fetzen), **8 Stern**, **9 senkrechte Nadel** (= Geschoss), 10 Funken, 11 leer | Nur Bild 9 als Geschoss, Drehpunkt (49,5; 48), Drehung +90° (7c); die Zusammenbruch-Bilder 1–7 benutzt die Referenz nicht (`files.death`: „nur ein Frame daraus wird genutzt“) |

## Startwerte aus der Referenz (Quell-px, vor Skalierung)

Nachjustiert wird später mit dem Debug-Overlay (Taste H im Debug-Build); die Werte stehen in den `.tres` unter `src/config/`, nie im Code.

| Wert | Spielfigur | Warlock (7c) | Feuerball (7b) |
|---|---|---|---|
| Frame-Größe | 100 | 100 | 100 |
| Skalierung | 3 | 5 | Flug 3, Einschlag 3 |
| Anker (Körpermitte; dort sitzt die Position der Logik) | (50, 48) | (50, 46) | Drehpunkt des Flugkopfs (55, 51) |
| Inhaltsbox der Bilder (Probe) | x 43–60, y 38–59 | x 40–61, y 33–59 | Flug x 38–62, y 44–59 |
| Fußversatz (Anker → Füße) | 9 | – | – |
| Mündungspunkt (Stabspitze relativ zum Anker, wird mitgespiegelt) | (24, 3) | – | – |
| Hitbox (Kreis) | Radius 6, Versatz (0, 0) | Radius 11, Versatz (0, 0) | `null` (aus der Feuerball-Config) |
| Blickrichtungs-Totzone beim Schuss | 4 | – | – |
| Laufschwelle (px/s) | 5 | – | – |

Probe: Der Anker (50, 48) liegt in der Mitte der Inhaltsbox des Wizards (x 51,5; y 48,5), der Fußversatz 9 trifft die Unterkante (y 57 bis 58), und der Mündungspunkt (24, 3) liegt bei Cast-Bild 5 an der Stabspitze (Inhaltsbox bis x 72, Stab bei y 51). Beim Warlock liegt der Anker (50, 46) in der Mitte der Inhaltsbox (x 50,5; y 46); Hitbox-Radius 11 passt zur Figur (rund 21×24 Pixel). Das Geschoss-Bild 9 hat seine Inhaltsmitte genau bei (49,5; 48).

## Cast-Animation

Der Plan der Referenz nutzt vom Cast-Sheet nur die Schussphase (Bilder 5–9). Für das volle Ausholen (Bilder 1–9) würden `cast.frames` und `release_frame` in der Config angepasst (Referenz: `releaseFrame` 6, `syncProjectileToReleaseFrame` true); das ist ein Wert, kein Code.
