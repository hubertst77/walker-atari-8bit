# Co jeszcze warto przepisać na asm

Pomiar na 0.3.0-gr15.24 (Atari800 z licznikiem cykli, 60 kroków gry na scenę). Celem jest 25 kroków gry na sekundę, czyli 71 100 cykli na krok razem z pracą ANTIC-a.

| Scena z ciągłym ogniem | Klatek/s | Cykli na krok |
|---|---|---|
| fala 4, 6 przeciwników | ok. 21 | ok. 84 000 |
| zagęszczona | ok. 22,4 | ok. 79 000 |
| pociąg | ok. 22,4 | ok. 79 000 |

Bez strzelania jest 23,3-25 klatek/s.

## Gdzie idzie czas (fala 4)

| Część | Udział | Język |
|---|---|---|
| BlitMasked, rysowanie obrazków | 21-22% | asm |
| BlitWalker, robot | 20% | asm |
| RestoreRect, odtwarzanie tła | 19-20% | asm |
| Sprite, przesuwanie maszyn o piksele | 8-9% | asm |
| DrawEntities | ok. 4% | Pascal |
| UpdateGame, cała logika | ok. 3,5% | Pascal |
| AddDirty, SetRow | po ok. 3% | prawie całe asm |

Wniosek: ok. 70% czasu to pętle, które już są w asm. Przepisanie całej logiki z Pascala, nawet gdyby przyspieszyła dwa razy, da najwyżej 4%, poniżej 1 klatki/s. Asm opłaca się tu z innego powodu: **zwalnia pamięć**, a jej brak blokuje nowe animacje.

## Zrobione w gr15.24

HitMachines: trafienia w 10 maszyn i min z jednej tablicy zamiast dziewięciu osobnych wywołań. Zysk 254 bajty, granice trafień bez zmian (test_emu_combat, test_emu_multihit). Wersja z szybszym szukaniem nie dała mierzalnej różnicy, a kosztowała 42 bajty, więc jej nie ma.

## Zrobione w gr15.28

Rysowanie maszyn jedną pętlą z tablic HitMachines. Zysk 107 bajtów, prędkość bez zmian.

## Zrobione w gr15.30

SpawnWave z tablicy, wspólne wywołania rysowania. Zysk 104 bajty, mniej niż szacowano.

## Kolejka: pamięć

Zysk to szacunek z rozmiaru dzisiejszego kodu, nie pomiar.

| Co | Dziś | Zysk ok. | Ryzyko |
|---|---|---|---|
| Rysowanie bossów i pociągu: dwa podobne wywołania z obcinaniem w jedno | 543 B | 150-200 B | średnie, obcinanie na lewej krawędzi |
| Trafienia w ludzi z tablicy | ok. 250 B | 80-120 B | małe |
| Ruch pocisków wroga w asm | 293 B | 100 B | małe |
| Lina i bomba wspinacza, bomby: wspólne rysowanie punktów | ok. 390 B | 100-150 B | małe |
| Klawiatura i joystick | 405 B | 100 B | średnie, sterowanie |

Razem ok. 530-670 bajtów, czyli 13-16 klatek człowieka (40 B każda).

## Kolejka: szybkość

Tu nie pomaga zmiana języka, tylko mniej rysowania:

1. Robot: kabina i tułów są składane od nowa w każdym kroku. Gdy stoi i nie rusza lufą, można odświeżać tylko wiersze, których dotknęło coś innego. Kabina to ok. połowa BlitWalker, więc granica zysku to ok. 10%, w praktyce mniej, bo podczas ognia lufa się rusza.
2. RestoreRect: nakładające się prostokąty (wybuch na wybuchu, żołnierz przy żołnierzu) są odtwarzane kilka razy. Zysk nieznany, trzeba najpierw policzyć nakładanie.
3. Maszyny przesuwane o piksele: gotowe przesunięte obrazki byłyby szybsze, ale kosztują za dużo pamięci. Odradzam.

Kolejność: najpierw pamięć, wiersze o małym ryzyku; szybkość dopiero, gdy będzie przeszkadzać w graniu.
