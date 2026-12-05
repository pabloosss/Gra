# Popielny Trakt
Prototyp gry 2.5D w Godot 4.7.2. Oddzielny serwer prowadzi wspólny świat, synchronizuje graczy i przeciwników oraz zapisuje postacie w katalogu danych użytkownika serwera.

## Gra na jednym komputerze

Otwórz `prototype/project.godot` i naciśnij **F5**. Wybierz **Zaloguj się**. Gra połączy się z lokalnym serwerem na porcie 9080 lub uruchomi go automatycznie. Lokalny serwer kończy pracę po 20 sekundach bez klientów.

## Wspólny serwer dla kilku komputerów
1. W katalogu zawierającym project.godot uruchom:
   ```sh
   godot --headless --editor --import
   godot --headless -- --server
   ```
2. Otwórz projekt w Godot i uruchom grę przez F5. Na komputerze serwera użyj adresu ws://localhost:9080. Pozostali gracze wpisują ws://ADRES_SERWERA:9080. Do testów używaj sieci lokalnej lub VPN. Przy udostępnianiu przez internet skonfiguruj WSS na reverse proxy.
3. Kliknij **Zaloguj się**. Przy pierwszym uruchomieniu klient przygotowuje osobisty klucz konta. Aby otworzyć te same postacie na drugim urządzeniu, pokaż klucz i wpisz go w drugim kliencie, po wylogowaniu z pierwszego. Zachowaj klucz w prywatnym miejscu.
4. Utwórz postać. Wybierz imię, sylwetkę, model, wariant i przysięgę. **Żelazo** dodaje 1 do obrażeń miecza, **Żar** dodaje 1 do obrażeń kuli ognia, a **Źródło** dodaje 2 do leczenia miksturą. Kliknij **Wejdź na Trakt**. Konto ma cztery miejsca. W grze **Esc → Zmień postać** wraca do listy. Postacie ze starszych zapisów zachowują wyposażenie i otrzymują przysięgę Źródła.

## Pierwsza wyprawa

Zaczynasz w osadzie z jedną miksturą. Przy palenisku naciśnij **E**, żeby odzyskać życie i manę. Za bramą idź do Spalonego Młyna. Za młynem możesz pójść przez cmentarz lub wypaloną wieś. Obie drogi prowadzą do Kaplicy Popiołu. **M** otwiera mapę z kierunkiem patrzenia i dziennik zadania *Milczący dzwon*.

| Przeciwnik | Życie | PD | Jak walczy |
| --- | ---: | ---: | --- |
| Szczur młynarza | 3 | 4 | Szybko doskakuje i gryzie z bliska. |
| Kościany wartownik | 7 | 7 | Sygnalizuje zamach mieczem. |
| Popielnik | 10 | 8 | Porusza się powoli i uderza mocniej po długim zamachu. |
| Dzwonnik z Pogorzeliska | 28 | 18 | Pomarańczowy krąg zapowiada uderzenie obszarowe. Poniżej połowy życia częściej ponawia atak. |

Zwykłe potwory odradzają się po 12 sekundach, Dzwonnik po 45. Żywi uczestnicy walki w pobliżu otrzymują doświadczenie. Na kolejnych poziomach zyskujesz po 1 życia i many. Po pokonaniu Dzwonnika podejdź pod dzwon przy kaplicy i naciśnij **E**. Nagrodę za zadanie, amulet **Głos Popiołu** i 15 złota, każda postać może odebrać raz. Zostaw na niego miejsce w plecaku.

### Rynek i powrót z wyprawy

Za bramą osady możesz bezpiecznie przygotować się do wyprawy. Potwory przerywają pościg, a postać chowa broń do czasu wyjścia w teren. Pod **M → Plan osady** znajdziesz położenie usług. Podejdź do wybranego miejsca i naciśnij **E**.

- Dobromir pod wiatą kupuje i sprzedaje sprzęt. Ruta przy ogniu bezpłatnie odnawia życie i manę.
- Warta przy bramie opowiada o drodze i reaguje na postęp zadania *Milczący dzwon*.
- Kufer przy zachodniej chacie przechowuje 16 sztuk sprzętu dla jednej postaci. Przedmioty możesz przenosić między kufrem i plecakiem. Mikstury zostają w plecaku.
- Przy pierwszej wizycie dotknij kamienia obok młyna. Od tej chwili możesz podróżować w obie strony między nim a kamieniem na rynku. Przed użyciem zgub pościg.

### Zlecenia mieszkańców

Podejdź do mieszkańca, naciśnij **E** i wybierz **Przyjmij zadanie**. W rozmowie zobaczysz cel i zapłatę. **J** otwiera dziennik. Wybierz **Śledź na mapie**, aby pokazać bieżący cel na HUD i oznaczyć go złotym kręgiem na mapie. Możesz prowadzić wszystkie trzy zlecenia jednocześnie, niezależnie od wyprawy do dzwonnicy.

| Mieszkaniec | Zadanie | Nagroda po powrocie |
| --- | --- | --- |
| Dobromir | **Ziarno na zimę**. Pokonaj dwa szczury przy Spalonym Młynie. | 8 złota i 4 PD |
| Ruta | **Ziele z pogorzeliska**. Zerwij srebrnik przed ruiną w wypalonej wsi. | 5 złota, 5 PD i na stałe +2 maksymalnej many |
| Warta | **Ostatni meldunek**. Pokonaj wartownika na cmentarzu i zabierz księgę z pulpitu przy nagrobkach. | 12 złota i 8 PD |

Srebrnik i księgę zbierasz klawiszem **E**. Trafiają do dziennika danej postaci. Wspólna walka zalicza cel żywym uczestnikom w pobliżu, którzy przyjęli odpowiednie zlecenie. Przywołania treningowe nie dają postępu. Po wykonaniu celu wróć do zleceniodawcy i wybierz **Oddaj zadanie i odbierz nagrodę**. Postęp i odbiór zapłaty zapisują się oddzielnie dla każdej postaci.

### Łup i zakupy

Monety i sprzęt leżą na ziemi do podniesienia. Podejdź na odległość jednego metra. Brązowa moneta daje 1, srebrna 5, a złota 10 złota. Pierwsze zabicie dzikiego potwora przez postać bez PD gwarantuje przedmiot z rytem. Późniejsze szanse zależą od gatunku. Dzwonnik zawsze upuszcza przedmiot z dwoma rytami. Identyczny łup, który już posiadasz, daje złoto o wartości sprzedaży.

W plecaku **I** najedź na przedmiot, żeby zobaczyć jego działanie, i przeciągnij go na sylwetkę lub odpowiednie pole. Ostrze zwiększa obrażenia miecza, Iskra obrażenia kuli ognia, a Bylica leczenie miksturą. Przy ladzie kupca naciśnij **E** i wybierz **Pokaż towary**, żeby kupić wyposażenie lub sprzedać rzeczy z plecaka. W panelu **C** za 10 złota kupujesz +1 siły lub mocy zaklęć albo +2 zdrowia lub many.

### Polana treningowa

Na ekranie logowania wybierz **Serwer i klucz konta → Trening lokalny**. Ta sama mapa uruchamia się na porcie 9081 z osobną listą postaci i zapisem. Na polanie po lewej stronie osady znajdziesz skrzynię z wyposażeniem i przyciski **E** do przywoływania przeciwników. Skrzynia zawiera też relikwię i wszystkie warianty sprzętu spotykane w łupie. Serwer treningowy dla kilku osób można uruchomić poleceniem `godot --headless -- --server --training`.

## Punkty odrodzenia w edytorze

W scenie `popielny_trakt.tscn` rozwiń `PunktyStartowe/Potwory`. Każdy znacznik wyznacza miejsce jednego przeciwnika na płaszczyźnie XZ. Aby dodać kolejnego, zduplikuj znacznik, przesuń go na otwarty teren i wybierz gatunek w polu **Species** w Inspektorze. Zapisz scenę i uruchom ponownie serwer. Znacznik **Gracz** wskazuje podłoże w osadzie, a **Trening** polanę dla przywołań.

## Sterowanie

| Klawisz | Działanie |
| --- | --- |
| WASD, mysz, Shift | Ruch, rozglądanie się i sprint |
| 1, 2, LPM | Wybór miecza lub kuli ognia i atak |
| E, Q | Interakcja ze światem i wypicie mikstury |
| I, C, M | Plecak, rozwój postaci, mapa i dziennik |
| Esc, N | Menu lub powrót do gry, odrodzenie po śmierci |

Sprint i zamachy mieczem zużywają kondycję. Kula ognia kosztuje 2 many. Bazowa regeneracja wynosi 1 manę co 3 sekundy. Serwer prowadzi grę również przy otwartym menu. Ustawienia głośności, czułości myszy, pola widzenia, pełnego ekranu, licznika FPS i widoczności kręgów wykrycia zapisują się na urządzeniu.

## Test plecaka i rozwoju

Po zaimportowaniu projektu uruchom w katalogu `prototype` polecenie `godot --headless --script res://tests/loot_progression.gd`. Sprawdza wczytanie starszego ekwipunku, przenoszenie rytowanego przedmiotu, naliczanie premii i awanse. Reguły osady, schowka oraz podróży sprawdza polecenie `godot --headless --script res://tests/town_services.gd`.

Sprite grella pochodzi z arkusza Pawła „Nmn” Zarzyńskiego, Monster for 3d shooter – Sprite (CC0), OpenGameArt. Zastosowano wyciętą klatkę z przezroczystym tłem.
