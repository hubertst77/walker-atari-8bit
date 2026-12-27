# Plan do wersji 1.0

Stan: 0.3.0-gr15.38. Gra ma komplet: cztery strefy, własne pojazdy i bossów, tytuł, obrazki stref, ekran wygranej, dźwięk, zapis wyniku. Wolne 66 bajtów pamięci i 1,7 KB na dyskietce.

## 1. Ostatnia paczka grafiki

- Codex: zamówienie zrealizowane w całości (gr15.30).

- Nowe klatki żołnierzy, uszkodzenia robota i pauza: gr15.31.

## 2. Granie i strojenie

To jedyny etap, którego nie da się zrobić testami. Potrzebna ocena człowieka:

- Czy każda strefa jest wyraźnie trudniejsza od poprzedniej i czy da się przejść całość bez trenera.
- Czy bossowie nie padają za szybko albo za wolno.
- Czy przegrzewanie karabinu przeszkadza w sam raz.
- Dźwięk: głośność karabinu przy dłuższym strzelaniu, wybuchy, silniki.

Claude po uwagach zmienia liczby: życie wrogów, przerwy między strzałami, skład fal. To prawie nie kosztuje pamięci.

## 3. Stabilność

- Zrobione na gr15.30: trzy pełne kampanie z rzędu (tests/a8web/campaign.mjs, 12 stref, 23 930 kroków, 800XL) oraz losowa gra po 16 000 kroków na 800XL i 130XE w Atari800. Bez zawieszenia, tablice ekranu i wektory przerwań nienaruszone.
- Obrażenia automatu na strefę, średnio: Berlin 533, Los Angeles 584, Bliski Wschód 779, War 2420 878. Automat celuje bez pudła i nie unika strzałów, więc to porównanie stref, a nie ocena trudności.
- Dalsze odzyskiwanie pamięci z ANALIZA_ASM.md tylko wtedy, gdy będzie na coś potrzebna.

## 4. Prawdziwy sprzęt

- Dyskietka w stacji 1050 lub w emulatorze stacji (SIO2SD, FujiNet, SDrive): start, wczytywanie stref, zapis wyniku.
- Oryginalny ROM i telewizor: kolory, krawędzie obrazu, joystick.

Bez tego nie wolno pisać, że gra działa na Atari.

## 5. Wydanie 1.0

- Wyłączyć TRAINER (klawisze E i 1-4).
- Instrukcja: sterowanie (także P, pauza), wymagania (64 KB, PAL), opis wczytywania.
- Czysta paczka: ATR, instrukcja, zrzuty.
- Decyzja autora, czy i gdzie publikować. Tła są już własne (Codex), z wersji HTML pochodzi jeszcze robot i część pojazdów, trzeba potwierdzić prawa do nich.

## Odłożone, na życzenie autora

- Muzyka na ekranie tytułowym.
- Tryb wysokiej rozdzielczości (gałąź gr15-hires).
- Wersja 128 KB z większą liczbą klatek animacji.
