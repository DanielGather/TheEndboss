# Asset-Lizenzen

Übersicht über alle Grafik-Assets, die tatsächlich in `assets/` liegen, und ihre Lizenz- und Quellenlage. Assets werden pro Phase kopiert (siehe `docs/migration/PLAN.md`, Phasen 5, 7 und 8). Beim Kopieren kommt **pro Ordner eine Zeile** dazu.

- **Status** ist `ungeklärt`, solange Quelle oder Lizenz fehlt. Vor dem Export (Phase 10) muss jede Zeile geklärt sein. Die Quellen kennt nur Daniel.
- Die Momentaufnahme des Referenzprojekts steht in `docs/reference/asset-lizenzen.md` (dort überall „Quelle zu prüfen"). Sie ist nur Hintergrund: Maßgeblich ist diese Tabelle, und sie führt nur, was hier wirklich liegt.

| Ordner/Datei | Phase | Quelle | Lizenz | Status |
|---|---|---|---|---|
| `assets/items/` (`copper_ore.png`, `iron_ore.png`, `copper_ingot.png`, `iron_ingot.png`, je 24×24 px) | 5b | Aus `public/assets/items/` des Referenzprojekts TheIdle kopiert; die ursprüngliche Quelle ist dort nicht dokumentiert | ungeklärt | ungeklärt |
| `assets/items/spirit_essence.png`, `assets/items/glow_coal.png`, `assets/items/bone.png` (je 24×24 px, Symbole von Geisteressenz, Glutkohle und Knochen) | Inventar | Von Daniel aus seinem Paket `crafting_materials` gewählt (Dateien `items/jar_milk.png`, `items/coal.png` und `items/bone.png`); die ursprüngliche Quelle des Pakets kennt nur Daniel | ungeklärt | ungeklärt |
| `assets/charakter/wizard/` (`Wizard_Idle.png`, `Wizard_Walk.png`, `Wizard_Cast.png`, `Wizard_Death.png`, `Wizard_Fireball.png`, Bilder 100×100 px, siehe `docs/sprites.md`) | 7a | Von Daniel abgelegt; byte-identisch mit `public/assets/charakter/wizard/` des Referenzprojekts TheIdle, dort ist die ursprüngliche Quelle nicht dokumentiert (die Quelle kennt nur Daniel) | ungeklärt | ungeklärt |
| `assets/boss/` (`Warlock_Walk.png`, `Warlock_Attack02.png`, `Warlock_Attack02_Effect.png`, `Warlock_Hurt.png`, `Warlock_Death.png`, Bilder 100×100 px, siehe `docs/sprites.md`) | 7a | Von Daniel abgelegt; byte-identisch mit `public/assets/bosses/` des Referenzprojekts TheIdle, dort ist die ursprüngliche Quelle nicht dokumentiert (die Quelle kennt nur Daniel) | ungeklärt | ungeklärt |
| `assets/enemies/skeleton_melee/` (`Skeleton_Walk.png`, `Skeleton_Attack02.png`, `Skeleton_Death.png`, Bilder 100×100 px, siehe `docs/sprites.md`) | 8a | Aus `public/assets/enemies/skeleton_melee/` des Referenzprojekts TheIdle kopiert (byte-identisch); die ursprüngliche Quelle ist dort nicht dokumentiert | ungeklärt | ungeklärt |
| `assets/enemies/skeleton_archer/` (`Archer_Walk.png`, `Archer_Attack.png`, `Archer_Death.png`, `Archer_Arrow.png`, Bilder 100×100 px) | 8a | Aus `public/assets/enemies/skeleton_archer/` des Referenzprojekts TheIdle kopiert (byte-identisch); die ursprüngliche Quelle ist dort nicht dokumentiert | ungeklärt | ungeklärt |
| `assets/enemies/ghostfire_mage/` (`Ghostfire_Flying.png`, `Ghostfire_Cast.png`, `Ghostfire_Death.png`, `Ghostfire_Beam.png`, Bilder 100×100 px) | 8a | Aus `public/assets/enemies/ghostfire_mage/` des Referenzprojekts TheIdle kopiert (byte-identisch); die ursprüngliche Quelle ist dort nicht dokumentiert | ungeklärt | ungeklärt |
| `assets/sprites/Arrow01(32x32).png` (Einzelbild 32×32 px, Pfeil nach rechts, Inhalt x 7–25, y 13–19) | 8b | Aus `public/assets/sprites/` des Referenzprojekts TheIdle kopiert (byte-identisch); dort von Daniel abgelegt (Kommentar in `arrowProjectile.visuals.ts`), die ursprüngliche Quelle ist nicht dokumentiert | ungeklärt | ungeklärt |
| `assets/exp_orb/` (`glowing-green-experience-orb-icon-8e5f.png` 32×32 px, `mystic-fruit_32px.png` 36×36 px) | 8a | Aus `public/assets/exp_orb/` des Referenzprojekts TheIdle kopiert (byte-identisch); die Dateinamen deuten auf eine fremde Quelle, dokumentiert ist sie dort nicht | ungeklärt | ungeklärt |
| `assets/boss/soul_shepherd/` (`Demoness_A_Idle.png`, `_Walk.png`, `_Attack01.png`, `_Attack02.png`, `_Attack03.png`, `_Hurt.png`, `_Death.png`, Bilder 100×100 px, siehe `docs/sprites.md`) | Boss 3 | Von Daniel abgelegt; aus dem Pack „Tiny RPG Character Asset Pack 02 – Full 20 Characters“ (Charakter `Demoness_A`, Variante ohne Schatten), dasselbe Pack wie der Warlock | ungeklärt | ungeklärt |
| `assets/enemies/shield_bearer/` (`Black Knight_B_Idle.png`, `_Walk.png`, `_Block.png`, `_Hurt.png`, `_Death.png`, Bilder 100×100 px, siehe `docs/sprites.md`) | Boss 3 | Von Daniel abgelegt; aus dem Pack „Tiny RPG Character Asset Pack 02 – Full 20 Characters“ (Charakter `Black Knight_B`, Variante ohne Schatten) | ungeklärt | ungeklärt |
| `assets/items/magnet_24x24.png` (24×24 px, Magnet im Dungeon) | Magnet | Von Daniel mit ChatGPT (OpenAI) generiert (PRD_Magnet_Pickup 4) | KI-Bild; nach den Nutzungsbedingungen von OpenAI liegen die Rechte am Ergebnis beim Nutzer | geklärt |
| `assets/upgrade_cards/` (`flammen_welle.png` 1448×1086 px, `flammen_umhang.png` 1774×887 px, Hintergründe der Level-up-Karten Feuerwelle und Flammenmantel) | Kartenbilder (Test) | Von Daniel abgelegt (20.11.2026); die Quelle nennt nur Daniel | ungeklärt | ungeklärt |
| `assets/fonts/` (`Inter-Variable.ttf`, Variable Font; Lizenztext `Inter-OFL.txt`) | Inventar-Look | Google Fonts (`github.com/google/fonts`, `ofl/inter`), Inter von Rasmus Andersson | SIL Open Font License 1.1 (kommerzielle Nutzung erlaubt, Lizenztext liegt bei) | geklärt |

## Sounds

Dieselben Regeln wie oben: Pro Datei oder Ordner eine Zeile, Status `ungeklärt`, bis Daniel die Quelle nennt. Eine Sound-Datei kommt erst hier hinein, wenn sie in `assets/audio/` liegt (Anleitung: `docs/sound_hinzufuegen.md`). Der Ordner `SoundEffekte/` (Rohdateien) ist nicht Teil des Repositories.

| Ordner/Datei | Phase | Quelle | Lizenz | Status |
|---|---|---|---|---|
| `assets/audio/spells/level_up.wav` (Ereignis `LEVEL_UP`) | 9 | Von Daniel abgelegt; die Quelle nennt nur Daniel | ungeklärt | ungeklärt |
| `assets/audio/spells/soul_portal.wav` (`SOUL_PORTAL`), `soul_arrived.wav` (`SOUL_ARRIVED`), `anchor_destroyed.wav` (`ANCHOR_DESTROYED`), `cage_closed.wav` (`CAGE_CLOSED`), `cast_almost_full.wav` (`CAST_ALMOST_FULL`); `assets/audio/hits/cage_blast.wav` (`CAGE_BLAST`) | Boss 3 | Kopien aus Daniels Auswahl `SoundEffekte/_Auswahl_Spiel_Godot` (`blitz_arc`, `heilung_buff`, `eis_treffer_crack`, `eis_treffer_crush`, `strahl_aufladen`, `gegner_tod_explosion`), nach Dateinamen zugeordnet; Quelle nennt nur Daniel | ungeklärt | ungeklärt |
