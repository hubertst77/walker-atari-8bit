# WALKER • Ekrany GR.15

[Start](title.png) i [zwycięstwo po War 2420](victory.png). Podglądy mają piksele 2:1 i przybliżone kolory PAL. Gra wyświetla sterowanie i wynik oddzielnie.

Do integracji służą title.map i victory.map w formacie art/*.map. Każda mapa ma 160 × 144 pola. Od wiersza 129 liczonego od zera występują tylko 0–2. Po skopiowaniu map do art/ należy użyć tools/pictures.py. Uruchomienie tools/posters.js przywróci starsze rysunki w art/.

Sprawdzono pakowanie obu map i odczyt każdego piksela z wyniku (łącznie 46 sektorów). Bez uruchamiania na emulatorze i sprzęcie.

## Przed strefami · gr15.26

[Podgląd 1:1](podglad.png) zawiera też obie fazy śmigłowca na jasnych oknach War 2420 z symulacją PMG. W osobnych PNG powiększenie jest trzykrotne. Kolory RGB są orientacyjne. Tabela podaje wartości Atari używane w grze od gr15.27 według `tools/pictures.py`.

| Mapa | PNG | 0 · COLBK | 1 · COLPF0 | 2 · COLPF1 | 3 · COLPF2 |
|---|---|---|---|---|---|
| [berlin.map](berlin.map) | [Berlin](berlin.png) | $00 | $82 | $16 | $0E |
| [los_angeles.map](los_angeles.map) | [Los Angeles](los_angeles.png) | $00 | $64 | $58 | $0E |
| [bliski_wschod.map](bliski_wschod.map) | [Bliski Wschód](bliski_wschod.png) | $00 | $22 | $18 | $0E |
| [war_2420.map](war_2420.map) | [War 2420](war_2420.png) | $00 | $94 | $9A | $0E |

Mapy bez napisów, 160 × 144, piksele 2:1. Od wiersza 129 tylko 0–2. Każda zajmuje 5760 bajtów po spakowaniu, czyli 23 sektory z wyrównaniem jak w tools/pictures.py. Razem 92 sektory. Gra dodaje tekst osobno.
