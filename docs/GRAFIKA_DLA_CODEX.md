# Zamówienie na grafikę i animacje (dla Codex)

Stan: 0.3.0-gr15.36. Ten plik zastępuje starsze opisy formatu. Z paczek Codex weszły już: wieża, skrzynka, śmierć żołnierza, trzy ciała, cztery fazy biegu i dwie wspinaczki (jako pomysł), ekran tytułowy i końcowy. Następne paczki proszę robić na źródłach z tego wydania. Paczki robione na 0.2.5-stage1 (Walker Plus, Walker Motion) nie pasują, bo zmieniły się kolory, tła i sposób rysowania.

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

## Nowe tła czterech stref (zrobione, w grze od gr15.37)

Autor gry chce, żeby tła w walce wyglądały jak plansze między etapami (`art/codex/screens`): dużo szczegółów, ale czyste, z równymi konturami i bez poszarpanych krawędzi. Obecne tła powstały przez zmniejszenie grafik z wersji HTML i stąd ich szum. Potrzebne są rysunki robione od razu w rozdzielczości gry.

### Pliki

W katalogu `art/codex/tla/` na gałęzi `codex-grafika`, dla każdej strefy (`berlin`, `los_angeles`, `bliski_wschod`, `war_2420`):

| Plik | Zawartość |
|---|---|
| `<strefa>.map` | panorama: 119 wierszy po 352 cyfry, bez spacji |
| `<strefa>_ulica.map` | ulica: 18 wierszy po 160 cyfr |
| `okna.txt` | miejsca snajperów, jeden wiersz na okno: `strefa kolumna wiersz` |
| `podglad.png` | wszystkie strefy z pikselem 2:1 |

Pierwsza niech powstanie jedna strefa, Bliski Wschód, z podglądem. Resztę robić po akceptacji autora.

### Układ panoramy

- Ekran pokazuje 160 z 352 kolumn. Widoki zaczynają się w kolumnach 0, 32, 64, 96, 128, 160, 176 i 192. Każdy ma wyglądać dobrze sam.
- Panorama się zapętla: kolumna 351 musi łączyć się z kolumną 0 bez śladu.
- Całe tło przesuwa się razem z ulicą. Nie rysować słońca, księżyca, reflektorów ani chmur, które powinny stać w miejscu. Dym nad budynkiem jest w porządku.
- Charakterystyczne budowle (np. Brama Brandenburska) najwyżej raz na całą panoramę.
- Wiersze 0-75: niebo i budynki, tu latają śmigłowce i samoloty. Wiersze 76-112: dolne piętra, gruz, wraki. Wiersze 113-118: ciemny pas, tylko `0` i `1`, bo na jego tle widać głowy żołnierzy.
- Ulica jest wspólna dla wszystkich widoków i zapętla się co 160 kolumn. Wiersze 0-11 tylko `0` i `1`, szerokie spokojne plamy, najwyżej jedna trzecia w `1`. Wiersze 12-17 mogą mieć `2` (krawężnik, tory, pas drogi).

### Kolory

- `0` czarny, `1` ciemny, `2` średni. **Koloru `3` nie używać wcale**: jest zarezerwowany dla przeciwników, robota i wybuchów. To on daje czytelność.
- `1` i `2` mogą mieć różne barwy, jak granat i ochra na planszy Berlina. Proszę podać propozycję w kodach Atari w `okna.txt`, w wierszu `strefa kolory $xx $yy`. Jasność: `1` najwyżej `$x4`, `2` najwyżej `$x8`.
- Tymi samymi kolorami są cieniowane bossowie i pojazdy, więc barwy nie mogą być jaskrawe.

### Rysunek

- Czyste, proste linie i duże, zamknięte płaszczyzny. Szczegóły jako okna, gzymsy, belki, dźwigary, kable, a nie jako rozsypane punkty.
- Bez ditheringu, bez pojedynczych pikseli i bez kresek krótszych niż 3 piksele. Samotne punkty wyglądają jak pociski.
- Pionowe krawędzie co najmniej 1 piksel szerokości na całej długości ściany, bez ząbków.
- Piksel jest dwa razy szerszy niż wyższy: okno 2 x 4 piksele jest na ekranie kwadratem.
- Trzy plany: ciemne sylwetki w tle (`1`), budynki bliżej (`2` z oknami `0` i `1`), gruz na dole.

### Okna snajperów

Snajper zajmuje 8 x 11 pikseli i potrzebuje ciemnego otworu (`0`) w ścianie. W każdym z ośmiu widoków potrzebne są dwa takie okna:

- kolumna podzielna przez 4, od 12 do 80 kolumn od lewej krawędzi widoku,
- górny wiersz okna od 18 do 34 albo od 54 do 66,
- odstęp między oknami w widoku co najmniej 20 kolumn; jedno okno może służyć kilku widokom.

### Klimat stref

- **Berlin 1944:** zrujnowane kamienice, gzymsy, puste okna, brama lub kolumny, gruz.
- **Los Angeles:** wieżowce, estakada, palmy, nieświecące neony, wraki samochodów.
- **Bliski Wschód:** niskie domy z płaskimi dachami, kopuły, minaret, łuki, markizy, dym nad miastem.
- **War 2420:** gładkie wieże, kładki, rury, anteny, zniszczone maszyny.

Pamięć nie ogranicza szczegółów: każda panorama zajmuje tyle samo. W kodzie gry nie ma już miejsca, więc nie planować nowych elementów ruchomych.

## Czego nie rysować

- Robota: autor chce zostawić obecny kształt.
- Luf robota pod kątem: gra rysuje lufę sama.

## Sprawdzenie przed oddaniem

- Podgląd na ciemnym tle z pikselami 2:1, w skali 1:1, a nie tylko w powiększeniu.
- Fazy ruchu obejrzane po kolei w pętli, bez podskakiwania głowy o więcej niż 1 linię.
- Kontury ludzi nie używają `0` ani `1`.
