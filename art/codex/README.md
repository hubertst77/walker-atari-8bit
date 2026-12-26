# WALKER • grafika do GR.15

## Pierwszy zestaw • gr15.21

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

Pierwsze dziewięć wierszy pozostaje bez zmian. Obie fazy mają wspólną maskę przezroczystości. Po spakowaniu przez `gr15.pack` różnica XOR między fazami jest identyczna z obecną tabelą `WHEEL_TURN`. Nowe kadłuby wymagają własnych masek obrysu. Oba pojazdy LA są w grze od gr15.25.

## Pojazdy stref • gr15.25 (5c36f1a)

Punkt 1 zamówienia dodaje 19 wpisów do słownika `S`. Numery oznaczają strefy. Dotychczasowe rysunki, w tym pojazdy lądowe LA, pozostały bez zmian.

| Strefa i podgląd | Pojazdy lądowe | Lotnictwo |
|---|---|---|
| [1 • Los Angeles](los_angeles.png) | Furgonetka i wóz szturmowy z gr15.25 | Śmigłowiec na płozach, bombowiec ze skośnym skrzydłem, myśliwiec |
| [2 • Bliski Wschód](bliski_wschod.png) | Pick-up z karabinem i stary czołg | Śmigłowiec na kołach, ciężki bombowiec, odrzutowiec |
| [3 • War 2420](war_2420.png) | Poduszkowiec i czołg na niskich gąsienicach | Dwuwirnikowiec i bombowiec. Gra używa istniejącego drona zamiast PLANE_3. |

Dla n = 2, 3 druga faza `TRUCK_WHEELS_n` (24 × 3) lub `TANK_TRACKS_n` (16 × 3) zastępuje trzy dolne wiersze `TRUCK_n` (24 × 12) lub `TANK_n` (16 × 12). Fazy `HELI_n` i `HELI_B_n` (16 × 12) różnią się wyłącznie wirnikiem. `BOMBER_n` ma 28 × 12, a `PLANE_n` 20 × 8.

Podglądy zawierają powiększenie, sekwencje 1:1 oraz kompozycję na tle strefy z symulacją obrysu i niebieskiej warstwy PMG. Kolory są orientacyjne. Sprawdzono wymiary, znaki, przezroczystość, obie fazy podwozi i pakowanie przez vehicles oraz zone_blob. Dane maszyn zajmują 710 bajtów na strefę. Nie uruchamiano ATR ani testów na sprzęcie.

## Strzał czołgu i ogień na wraku · gr15.28

[Arkusz PNG](tank_fire.png) · [Pętla GIF](tank_fire.gif). Podgląd ma piksele 2:1, orientacyjne kolory PAL i przykładowy czas fazy 120 ms.

- `TANK_FIRE`, `TANK_FIRE_1`, `TANK_FIRE_2`, `TANK_FIRE_3` zastępują górne 16 × 6 pól czołgu w kolejnych strefach. Wylot cofa się z kolumny 15 do 13, błysk zajmuje dwa ostatnie piksele na osi lufy. Po strzale wraca oryginalna góra. Dolna połowa i jej maska pozostają bez zmian.
- `FIRE_0 → FIRE_1 → FIRE_2 → FIRE_0` to trzy fazy 8 × 8 ze stałą podstawą. Na podglądzie ogień zaczyna się 4 piksele od lewej krawędzi obu wraków na Y=112, siedem linii nad początkiem wraku. Dzięki temu kolor 3 kończy się przed zmianą palety na Y=115. Kropki są przezroczyste.

Same dane obrazu zajmują 96 bajtów dla czterech strzałów i 48 bajtów dla ognia, bez masek i kodu. Sprawdzono rozmiary, znaki, pakowanie i maski czołgów. Integracja z grą pozostaje osobnym krokiem.

## Podmiany do gr15.29

[Podgląd PNG](gr15_29.png) pokazuje powiększenia, skład w skali 1:1, obie postacie i drona przed zmianą i po niej oraz próbki na tłach gry. Kolory PAL i warstwa PMG są przybliżone.

| Klucze w S | Rozmiar | Odpowiednik w tools/gr15.py | Obraz i maska łącznie |
|---|---|---|---|
| `SPECIAL_0`, `SPECIAL_1` | 8 × 10 | `SPECIAL` w kolejności granatnik, wyrzutnia | 2 × 40 B |
| `DRONE` | 16 × 7 | `DRONE` wraz z przeliczeniem PMG przez `air_shapes` | 56 B |
| `TRAIN_0`, `TRAIN_1`, `TRAIN_2` | 20 × 24 | `TRAIN` w kolejności działo, wagon, lokomotywa | 3 × 240 B |

Obaj strzelcy mają tę samą postawę i kolory nóg z biegu. Skład w Berlinie używa kolejności 0, 1, 0, 1, 2. Błysk działa przypada na kolumnę 18 i wiersz 3, licząc od zera. Dolne 14 wierszy każdego członu używa wyłącznie indeksów 0–2 i przezroczystości.

Podmiany sprawdzono w pamięci z funkcjami pakującymi gr15.29. Rozmiary danych i masek pozostają takie same. Paczka nie zmienia kodu ani gotowych plików gry.
