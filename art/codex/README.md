# WALKER • grafika do GR.15.21

Komplet 17 rysunków do `gr15` z commitu `ef3601a`. Wartości słownika `S` to teksty wielowierszowe. Wiersze można pobrać przez `S[nazwa].splitlines()`. Kropka oznacza przezroczystość, a `0` czarny piksel.

| Grupa | Klatki | Wymiary |
|---|---|---|
| Wybuch | `EXPLOSION_0` do `EXPLOSION_5` | 12 × 12 |
| Bossowie | `BOSS_DOZER`, `BOSS_CARRIER`, `BOSS_SHIP` | 48 × 32, 40 × 36, 48 × 32 |
| Lotnictwo | `BOMBER`, `PLANE` | 28 × 12, 20 × 8 |
| Druga klatka podwozia | `TRUCK_WHEELS`, `TANK_TRACKS` | 24 × 3, 16 × 3 |
| Bieg w kolejności odtwarzania | `SOL_0`, `STEP_1`, `SOL_1`, `STEP_3` | 8 × 10 |

Podwozia zastępują tylko trzy ostatnie wiersze z `HAND`. W biegu zachowano siedem górnych wierszy. Co dwa piksele drogi zmienia się faza. Stopa podporowa przechodzi z kolumn 4–5 do 2–3, licząc od zera.

`podglad.png` pokazuje piksele 2:1, także w skali 1:1. Kolory są orientacyjne. Obrysy maszyn i barwienie sprzętowe dodaje gra. Sprawdzono skryptem format, wymiary, kontury ludzi, pas ulicy, położenie wylotów broni i dopasowanie podwozi. Obejrzano kolejne fazy w powtarzanych sekwencjach.

Paczka zawiera wyłącznie rysunki. Nie integrowano ich z grą, nie budowano ATR ani nie sprawdzano ruchu w emulatorze lub na fizycznym Atari.

## Los Angeles 2019 • gr15.24 (5442062)

[Podgląd PNG](los_angeles.png) pokazuje obie fazy w powiększeniu i w skali 1:1 oraz kompozycję na ulicy LA. Kolory PAL są przybliżone.

| Pojazd | Faza A | Trzy dolne wiersze fazy B |
|---|---|---|
| Opancerzona furgonetka | `TRUCK_1` 24 × 12 | `TRUCK_WHEELS_1` 24 × 3 |
| Wóz szturmowy | `TANK_1` 16 × 12 | `TANK_TRACKS_1` 16 × 3 |

Pierwsze dziewięć wierszy pozostaje bez zmian. Obie fazy mają wspólną maskę przezroczystości. Po spakowaniu przez `gr15.pack` różnica XOR między fazami jest identyczna z obecną tabelą `WHEEL_TURN`. Nowe kadłuby wymagają własnych masek obrysu. Grafiki czekają na integrację i test w grze.
