# Zamówienie na grafikę i animacje (dla Codex)

Stan: 0.3.0-gr15.21. Ten plik zastępuje starsze opisy formatu. Z paczek Codex weszły już: wieża, skrzynka, śmierć żołnierza, trzy ciała, cztery fazy biegu i dwie wspinaczki (jako pomysł), ekran tytułowy i końcowy. Następne paczki proszę robić na źródłach z tego wydania. Paczki robione na 0.2.5-stage1 (Walker Plus, Walker Motion) nie pasują, bo zmieniły się kolory, tła i sposób rysowania.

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
| wybuch | 12 x 12 | 6 | dziś liczony wzorem, nierysowany |

Kierunek jazdy zawsze w prawo. Stopy i koła muszą dotykać ostatniej linii, bez pustych wierszy pod spodem.

## Zamówienie, od najważniejszego

### A. Te same klatki, lepszy rysunek (nie kosztuje pamięci)

1. **Wybuch, 6 klatek 12 x 12.** Najbardziej potrzebny. Błysk, kula ognia, pierścień, rozpad, odłamki, dym. `3` najjaśniejszy, `2` średni, `1` ciemny.
2. **Cztery fazy biegu.** Dopracować nogi: stopa na ziemi ma cofać się o 2 piksele na fazę. Punktem wyjścia są obecne rysunki w `tools/gr15.py` (`MEN` i `MEN_STEPS`): hełm, szara twarz, karabin. Zachować tę czytelność; głowa i karabin takie same w każdej fazie.
3. **Śmierć i ciała (FALLS, BODIES).** Dopracować płynność przejścia między ostatnią pozą a leżącym ciałem.
4. **BOMBER i PLANE.** Kształt z Walker Plus (ogon, skrzydło, okna) jest lepszy od obecnego, ale w Berlinie ginie na tle. Potrzebna pełniejsza sylwetka i jasna górna krawędź.
5. **SOL_FLIP i SOL_FLIP2.** Człowiek trzymający się nogi robota, na zmianę lewa i prawa ręka.

### B. Dodatkowe klatki (wymagają zwolnienia pamięci, rysować w tej kolejności)

W programie jest wolne ok. 140 bajtów, a jedna klatka człowieka to 40 bajtów, czyli mieszczą się najwyżej trzy takie klatki. Dlatego mniej klatek, ale dobrych.

1. **Koła i gąsienice:** druga klatka tylko dla 3 dolnych linii ciężarówki (24 x 3) i czołgu (16 x 3).
2. **Strzał z postawy stojącej:** 1 klatka 8 x 10, nogi w rozkroku, karabin z błyskiem na końcu.

### C. Osobno

- **Bossowie** są zmniejszani z grafiki HTML automatycznie i tracą szczegóły. Ręczne wersje pomogą najbardziej: SIEGE DOZER 48 x 32, ROCKET CARRIER 40 x 36, ASSAULT SHIP 48 x 32. Po jednej klatce. Pierwszy i drugi stoją na ulicy, trzeci leci.

## Czego nie rysować

- Robota: autor chce zostawić obecny kształt.
- Teł stref.
- Luf robota pod kątem: gra rysuje lufę sama.

## Sprawdzenie przed oddaniem

- Podgląd na ciemnym tle z pikselami 2:1, w skali 1:1, a nie tylko w powiększeniu.
- Fazy ruchu obejrzane po kolei w pętli, bez podskakiwania głowy o więcej niż 1 linię.
- Kontury ludzi nie używają `0` ani `1`.
