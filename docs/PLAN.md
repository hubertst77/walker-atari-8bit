# Plan do wersji 1.0

Stan: 0.3.0-gr15.28. Gra ma komplet: cztery strefy, własne pojazdy i bossów, tytuł, obrazki stref, ekran wygranej, dźwięk, zapis wyniku. Wolne 296 bajtów pamięci i 4,5 KB na dyskietce.

## 1. Ostatnia paczka grafiki

- Codex: błysk z lufy czołgu, ogień na wraku, poprawki SPECIAL, DRONE i wagonów (zamówienie w GRAFIKA_DLA_CODEX.md).
- Claude: wstawienie, ok. 145 bajtów. Mieści się w wolnej pamięci.

## 2. Granie i strojenie

To jedyny etap, którego nie da się zrobić testami. Potrzebna ocena człowieka:

- Czy każda strefa jest wyraźnie trudniejsza od poprzedniej i czy da się przejść całość bez trenera.
- Czy bossowie nie padają za szybko albo za wolno.
- Czy przegrzewanie karabinu przeszkadza w sam raz.
- Dźwięk: głośność karabinu przy dłuższym strzelaniu, wybuchy, silniki.

Claude po uwagach zmienia liczby: życie wrogów, przerwy między strzałami, skład fal. To prawie nie kosztuje pamięci.

## 3. Stabilność

- Długi przebieg na emulatorze: cztery strefy z rzędu kilka razy bez przerwy, na 800XL i 130XE.
- Dalsze odzyskiwanie pamięci z ANALIZA_ASM.md tylko wtedy, gdy będzie na coś potrzebna.

## 4. Prawdziwy sprzęt

- Dyskietka w stacji 1050 lub w emulatorze stacji (SIO2SD, FujiNet, SDrive): start, wczytywanie stref, zapis wyniku.
- Oryginalny ROM i telewizor: kolory, krawędzie obrazu, joystick.

Bez tego nie wolno pisać, że gra działa na Atari.

## 5. Wydanie 1.0

- Wyłączyć TRAINER (klawisze E i 1-4).
- Instrukcja: sterowanie, wymagania (64 KB, PAL), opis wczytywania.
- Czysta paczka: ATR, instrukcja, zrzuty.
- Decyzja autora, czy i gdzie publikować. Grafika tła pochodzi z wersji HTML, trzeba potwierdzić prawa do niej.

## Odłożone, na życzenie autora

- Muzyka na ekranie tytułowym.
- Tryb wysokiej rozdzielczości (gałąź gr15-hires).
- Wersja 128 KB z większą liczbą klatek animacji.
