# Zamówienie na grafikę i animacje (dla Codex)

Stan: 0.3.0-gr15.28. Ten plik zastępuje starsze opisy formatu. Z paczek Codex weszły już: wieża, skrzynka, śmierć żołnierza, trzy ciała, cztery fazy biegu i dwie wspinaczki (jako pomysł), ekran tytułowy i końcowy. Następne paczki proszę robić na źródłach z tego wydania. Paczki robione na 0.2.5-stage1 (Walker Plus, Walker Motion) nie pasują, bo zmieniły się kolory, tła i sposób rysowania.

## Co oddać

Najlepiej jeden plik `codex_sprites.py` ze słownikiem `S`, tak jak w Walker Plus: nazwa, a pod nią wiersze tekstu. Bez zmian w `src/`, `tools/`, `tests/` i `src/generated/`. Wstawienie do gry, pamięć i testy robi Claude, żeby dwie osoby nie zmieniały tych samych plików.

Znaki: `.` przezroczysty, `0` czarny, `1` cień, `2` metal, `3` kolor wojska albo biel. Każdy wiersz musi mieć pełną szerokość.

## Kolory

| Znak | Na ulicy (dolne 14 linii obrazka stojącego na ziemi) | Wyżej |
|---|---|---|
| 0 | czarny | czarny |
| 1 | ciemny odcień strefy, taki sam jak plamy na ulicy, więc słabo widoczny | ciemny odcień |
| 2 | jasny odcień strefy (szary, fioletowy, piaskowy, turkusowy) | średni odcień |
| 3 | kolor wojska: zielony, błękitny, szary, czerwony, zależnie od strefy | najjaśniejszy odcień |

Wnioski:

- Na ulicy `3` to mundur i pancerz, nie światło. Jasne krawędzie i detale rysować `2`.
- Wieża, pociąg i bossowie nie używają `3` w dolnych 14 liniach.
- Ludzie bez czarnej ani ciemnej obwódki. Autor gry wyraźnie jej nie chce. Maszyny dostają czarną obwódkę automatycznie, nie rysować jej.
- Samoloty i śmigłowiec: `2` to kadłub, część jego powierzchni gra barwi na niebiesko.
- Spadochroniarz: górne 6 linii to czasza (`3`), dolne 6 to człowiek (`2`, gra nadaje mu kolor munduru).

Piksel jest dwa razy szerszy niż wyższy. Postać 8 x 10 ma na ekranie proporcje 16 x 10, dlatego tułów ma mieć 2-3 piksele szerokości, a nie 5.

## Obecne rozmiary (szerokość x wysokość, liczba klatek)

| Nazwa | Rozmiar | Klatki | Uwagi |
|---|---|---|---|
| SOL_0, STEP_1, SOL_1, STEP_3 | 8 x 10 | 4 | cykl biegu w prawo, faza co 2 piksele drogi; ostatnia kolumna musi być pusta |
| SOL_FLIP, SOL_FLIP2 | 8 x 10 | 2 | wspina się na robota |
| SPECIAL | 8 x 10 | 2 osobne postacie | granatnik, strzelec z wyrzutnią |
| STAND | 8 x 10 | 2 | stoi i celuje, druga klatka z błyskiem |
| PRONE | 12 x 5 | 1 | leżący, strzela w prawo |
| FALLS | 8 x 10 | 4 | śmierć; każda następna poza zaczyna się o 2 linie niżej |
| BODIES | 12 x 6 | 3 | ciała; górne 4 linie: `3` to mundur, niżej `3` to krew |
| PARA_0, PARA_1 | 8 x 12 | 2 | |
| HELI_0, HELI_1 | 16 x 12 | 2 | różnią się tylko wirnikiem |
| PLANE | 20 x 8 | 1 | leci w prawo |
| BOMBER | 28 x 12 | 1 | leci w prawo |
| DRONE | 16 x 7 | 1 | |
| TRUCK, TANK | 24 x 12, 16 x 12 | 1 | jadą w prawo, koła w ostatniej linii |
| WRECK, TANK_WRECK | 24 x 11, 16 x 11 | 1 | bez `3` |
| MINE, CRATE, TOWER | 8 x 5, 8 x 12, 16 x 28 | 1 | |
| EXPLOSION | 12 x 12 | 6 | |

Kierunek jazdy zawsze w prawo. Stopy i koła muszą dotykać ostatniej linii, bez pustych wierszy pod spodem.

## Zamówienie (gr15.28)

Obrazki przed strefami i poprawiony HELI_3 są w grze od gr15.27. Rysunki bez zmian, inne są tylko kolory: Berlin $82 $16, Bliski Wschód $22 $18, War 2420 $94 $9A. W emulatorze $3x wychodzi czerwone, a $Ax zielone, dlatego piaskowy to $1x, a turkus $9x.

Pamięć w grze: wolne 296 bajtów. Na dyskietce wolne ok. 4,5 KB, więc kolejnych pełnych ekranów już nie będzie.

Kolejność:

1. **Błysk z lufy czołgu**: `TANK_FIRE`, `TANK_FIRE_1`, `TANK_FIRE_2`, `TANK_FIRE_3`, druga klatka 6 górnych wierszy TANK (16 x 6): lufa cofnięta o 1-2 piksele, błysk u wylotu.
2. **Ogień na wraku**: `FIRE_0`, `FIRE_1`, `FIRE_2`, 8 x 8, pętla, kolory `2` i `3`.
3. **Poprawki bez kosztu**, te same rozmiary: `SPECIAL_0` (granatnik), `SPECIAL_1` (wyrzutnia) z nogami jak w nowym biegu, `DRONE`, oraz trzy wagony pociągu `TRAIN_0`, `TRAIN_1`, `TRAIN_2`, 20 x 24 (działo, wagon, lokomotywa; dolne 14 linii bez `3`).

## Czego nie rysować

- Robota: autor chce zostawić obecny kształt.
- Teł stref.
- Luf robota pod kątem: gra rysuje lufę sama.

## Sprawdzenie przed oddaniem

- Podgląd na ciemnym tle z pikselami 2:1, w skali 1:1, a nie tylko w powiększeniu.
- Fazy ruchu obejrzane po kolei w pętli, bez podskakiwania głowy o więcej niż 1 linię.
- Kontury ludzi nie używają `0` ani `1`.
