# Manual & Emulator Test Plan — Walker Atari 8-bit (`.atr` / `.xex`)

Emulator webowy do szybkich testów: **https://a8.aygun.me/a8/emu**  
Emulator lokalny / referencyjny: **Altirra** (Windows/Wine) lub **atari800** (`-xl -pal`).

---

## SM — Smoke Tests (po każdym buildzie)
| ID | Scenariusz | Oczekiwany wynik |
| --- | --- | --- |
| SM-01 | Załaduj `walker.xex` w `a8.aygun.me/a8/emu` (XL/XE PAL, 64 KB) | Brak crasha/czarnego ekranu; pojawia się 4-kolorowy ekran Mode E i pasek HUD |
| SM-02 | Sprawdź celownik (Player 0) | Złoty celownik widoczny nad polem gry, czyste krawędzie |
| SM-03 | Poruszaj Joystickiem 1 (Góra/Dół/Lewo/Prawo) | Celownik przesuwa się płynnie i nie ucieka poza granice ekranu |
| SM-04 | Załaduj `walker.atr` (boot z D1:) | Dysk bootuje czysto (bez czerwonej ramki błędu `$34` z `bootloader.asm`) |

## GP — Gameplay & Regression (od Fazy 3 wzwyż)
| ID | Scenariusz | Oczekiwany wynik |
| --- | --- | --- |
| GP-01 | Ruch Walkera (`Z`/`X`) | Kamera przewija panoramę `berlin_a`, animacja chodu 8-klatkowa + bob głowy |
| GP-02 | Obrót działa (32 kierunki) | Lufa śledzi pozycję celownika w pełnych 360° |
| GP-03 | Strzał + `HEAT` | Smugacz leci dokładnie do pozycji celownika z chwili wystrzału; przegrzanie przy 100%, chłodzenie do 30% |
| GP-04 | Piechota & deptanie | Żołnierze giną od strzału i pod stopami Walkera; nalicza się wynik `PTS` i `combo` |
| GP-05 | Wspinacz (climber) | Naprzemienne `Z`/`X` (2 potrząśnięcia) zrzuca wspinacza przed wybuchem bomby |
| GP-06 | Pociąg pancerny (Berlin 1944) | 5 wagonów wjeżdża płynnie; po zniszczeniu wszystkich przejście do strefy 2 |
| GP-07 | Bossowie stref 2–4 | `SIEGE DOZER`, `ROCKET CARRIER`, `ASSAULT SHIP` — poprawne pozycje, salwy i przejście do `MISSION COMPLETE` |

## AU — Audio (POKEY)
| ID | Scenariusz | Oczekiwany wynik |
| --- | --- | --- |
| AU-01 | Krok Walkera + strzał | Wyraźny thump (`step`) i seria szumu (`gun`) bez zacięć kanałów |
| AU-02 | Eksplozja podczas ciągłego ognia | Wybuch (`blast`) ma wyższy priorytet i nie zanika |
| AU-03 | Ambience pojazdów | Silnik ciężarówki / helikoptera / pociągu wycisza się po opuszczeniu ekranu |

## HW — Real Hardware (Atari 800XL / 65XE / 130XE)
| ID | Scenariusz | Oczekiwany wynik |
| --- | --- | --- |
| HW-01 | Boot z SIO2SD / FujiNet / SDrive-MAX | Czysty boot obrazu Enhanced Density 130 KB |
| HW-02 | PAL 50 Hz vs NTSC 60 Hz | Poprawne kolory i tempo gry (akumulator / stałe prędkości) |
| HW-03 | Stabilność DLI/VBI przez 10 min | Zero drżenia obrazu, przekłamań palety czy zwisów |
