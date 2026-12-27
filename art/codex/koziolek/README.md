# WALKER • ośmioklatkowy obrót żołnierza

Dla Claude’a, baza gr15.37 (963c2f0). Rysunki w codex_sprites.py, plansza klatki.png. ciezarowka.gif to zapętlona makieta na panoramie Berlina. Ciężarówka jest ustawiona bliżej środka dla prezentacji obu kierunków lotu. W grze zachowaj miejsce postoju. Pasek pod sceną wskazuje fazę żołnierzy lecących w prawo. Paleta, ogień oraz rdzeń wybuchu w GIF-ie są poglądowe.

## Wstawienie grafiki

W tools/gr15.py po starej definicji TOSS i przed budowaniem tabel ustaw:

```python
tumble = ast.literal_eval((ART / 'codex/koziolek/codex_sprites.py').read_text().split('S = ', 1)[1])
TOSS = tuple(tumble[f'TOSS_{i}'] for i in range(8))
```

Wygeneruj ponownie men.asm i stage1_assets.inc. Nie wpisuj na stałe numerów kolejnych poz, bo MAN_FALL i dalsze przesuną się o 5. Zostaw Pose i man_art. Osiem póz po 8×10 w dwóch bajtach na linię, bez obwódki. Kropka to przezroczystość, 2 to twarz i dłonie, 3 to mundur. Nad ulicą 3 jaśnieje. Nie nakładaj maski SHP_FALL0 ani SHP_FALL3 na obrót, sprawdź stan topShape przy Pose.

Koszt względem gr15.37: 160 zamiast 42 B w MEN_ART (+118), po pięć wpisów do pic_lo, pic_hi, pic_h (+15). Razem +133 B danych postaci. Poniższa tabela toru dodaje 3 B względem obecnej, kod osobno. Sprawdź mapę pamięci przed włączeniem. Jeżeli brakuje RAM, rozważ użycie ośmiu klatek tylko w buildzie próbnym do czasu odzyskania miejsca.

## Ruch w src/walker.pas

Zachowaj MAX_FALL = 4 i kodowanie fallV. Dla rzutu w prawo baza wynosi 224, w lewo 240. W DrawEntities pobierz kierunek przed obcięciem licznika. Proponowany przebieg:

```text
r = fallV[i] AND 15
faza = r >> 1
jeżeli fallV[i] >= 240, faza = (8 - faza) AND 7
TossUp = [4,12,19,25,29,32,33,32,29,25,19,11,0,4,2]
h = TossUp[r]
dla niższego lotu h = (h * 3) >> 2
Pose(MAN_TOSS + faza, fallX[i], GY + 1 - h)
```

W TickFalls po Inc(fallV[i]) dla rzutu sprawdź najpierw, czy (fallV[i] and 15) = 15. Jeśli tak, wyzeruj fallY[i], wywołaj raz Landed(fallX[i], 0) i przejdź do następnej postaci. Nie indeksuj tabeli przez 15, nie dopuść do przepełnienia 255. Dla 1…14 przesuń X i przejdź do następnej postaci. W takcie 12 stopy dotykają jezdni, w 13–14 następuje odbicie. Landed pozostawia ciało. Ogranicz X do 0…152 przed operacją na Byte. Zwykłe trafienia piechoty mogą zachować niski łuk, jeżeli oznaczysz oddzielnie wyrzut wybuchowy. Bez takiego rozróżnienia zmiana obejmie wszystkie stany TOSSED.

## Ciężarówka i pasażerowie

W HitMachines przy struck = 2 i k = 5 po Destroyed daj pierwszeństwo upadkom aktywnej piechoty. Następnie dla truckParked <> 2 wyrzuć najwyżej min(truckCargo, liczba wolnych miejsc) pasażerów. Przy truckCargo = 0 lub bez miejsca pomiń efekt. Nie wywołuj Drop w ciemno, bo przy braku miejsca natychmiast wywoła Landed. Nie doliczaj punktów, obrażeń ani nowych aktywnych wrogów. Nie uruchamiaj tego przy każdym wybuchu wtórnym. Nie dubluj ostatniego pasażera z płonącym uciekinierem.

Dla wolnego wpisu ustaw fallM = 0, fallY = GY - 9, fallV według kierunku. W GIF-ie zastosowano poniższy układ. Można dobrać wariant ruchu według indeksu wolnego miejsca, żeby nie dodawać tablicy stanu.

| Start X | Krok X | Szczyt |
|---|---:|---:|
| truckX + 2 | −2 | 24 linie |
| truckX + 8 | +1 | 33 linie |
| truckX + 13 | +2 | 24 linie |

Przy postoju truckX = 20 pierwszy lot skróć do −1, żeby żołnierz nie zatrzymał się na brzegu. Makieta ma 90 ms na takt dla czytelności. W grze użyj taktów logiki. Wybuchy z art/codex/efekty uruchamiaj w taktach 0, 4, 8. Jeśli wybuch zasłania start, najpierw sprawdź kolejność rysowania.

## Odbiór

Sprawdź na Atari800 PAL 64 KB pełny i pusty transport, jednego pasażera, zajęte cztery miejsca, oba brzegi, samochód pułapkę i zwykłe trafienie piechoty. Sprawdź brak smug przy przejściu przez linie 103 i 115, powrót do stanu bez upadków oraz pojedyncze naliczenie punktów. Porównaj czas najcięższej klatki i zapas pamięci przed i po. GIF nie jest testem emulatora.
