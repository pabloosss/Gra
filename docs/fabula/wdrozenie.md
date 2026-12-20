# Akt I • Plan prac nad grą

[Kanon](README.md) · [Scenariusz](akt-1.md) · [Kostek i wiedza gracza](kostek.md) · [Instrukcja uruchomienia gry](../../prototype/README.md)

## Co działa w prototypie

**Zepsucie** obejmuje osiem zadań i epilog. Pierwszą rozmowę zaczyna Dobromir. Klient odtwarza kwestie PL lub EN, a serwer sprawdza następny krok, odległość, właściwego rozmówcę i pieczęć. [Starsza kampania](https://github.com/pabloosss/Gra/tree/73410a28fee7c9665cc25b5117024226db73297c/prototype) pozostaje punktem odniesienia dla zapisów i treningu.

### Zapis i zgodność

Uruchamiaj klienta i serwer z tej samej wersji. Aktywny bohater na Trakcie otrzymuje osobne pole `zepsucie` w sekcji postaci. Brak tego pola oznacza start w Z01. `trakt_step` wskazuje następną wymaganą czynność, `count` w walce przechowuje liczbę pokonanych przeciwników, a `seals` zapamiętuje dwie boczne pieczęcie i postument jako bity 1, 2 i 4. Zachowuj numery etapów przy rozbudowie scenariusza.

Wyjątkiem jest etap 41. W `count` zapisujemy zebrane rośliny jako maskę bitową. Wartość 0 oznacza dwie dostępne rośliny, 1 oznacza zebranie pierwszej, a 2 drugiej. Po zebraniu obu etap przechodzi do 42 i zeruje licznik. Dziennik wyświetla liczbę zebranych gałązek. Mapa, szlak i Kostek wskazują najbliższą niezebraną roślinę.

Dawne zapisy `quests` nadal korzystają z migracji 1 → 2. Żadna dawna misja nie zastępuje nowego odkrycia. Ekwipunek, talenty, waluty, statystyki, skrzynie i zdobyty dostęp do wyrobiska zostają u bohatera. Stanu treningowego `practice_skull` nie zapisujemy na Trakcie.

### Dziennik, teren i powrót do osady

- Dolina ma 268 × 640 m. Mapa wskazuje 620 m od miejsca odrodzenia do wrót krypty oraz 168 m z kostnicy do lazaretu drogą pogrzebową. Granice terenu i próg oddzielający oba podziemia od doliny opisuje `valley_layout.gd`. Kamienie przy wozie i we wsi zwiększają liczbę węzłów podróży do sześciu. Położenie sadu, cmentarza i lazaretu uwzględnij także w odpowiedziach Kostka.
- Na powierzchni chodzi 59 przeciwników w 45 grupach, w tym 33 samotnych. W Z06 liczą się szkielety z rejonu cmentarza, także te patrolujące zachodni szlak. Podczas zwykłego marszu serwer sprawdza cały odcinek. Po zejściu z trasy i powrocie sprawdza pozostałą część ponownie.
- [Plan doliny](../../reference/maps/dolina-traktu.svg) pokazuje 32 zabudowania i 9 pulpitów. Pozycje i nazwy definiuje [valley_yards.gd](../../prototype/valley_yards.gd). [valley_buildings.gd](../../prototype/valley_buildings.gd) dodaje jednakowe bryły kolizji na serwerze i kliencie. Tylko klient buduje wygląd z [trakt_architecture.gd](../../prototype/trakt_architecture.gd).
- Wpisy z [valley_records.gd](../../prototype/valley_records.gd) są opcjonalne. Pierwszą stronę można przeczytać od razu. Druga zależy od odkrycia w kampanii. Trzecia pojawia się po rozbiciu korony (74). Zamknięcie lektury nie wysyła żądania postępu. Dopiski nie zmieniają wiedzy Kostka, nagród ani zapisu. W lazarecie przy 52 widać łóżka i konika, a od 74 czystą pościel oraz bandaże.
- Oględziny wozu (2), składu (32) i tłoka w lazarecie (52) działają w oknie rozmowy. Gracz wybiera obiekty myszą lub klawiszami **1–3**. Przycisk następnego kroku prowadzi przez scenę. Wybory podczas samych oględzin są lokalne. Zamknięcie okna przed potwierdzeniem nie przesuwa śledztwa. Serwer sprawdza aktualny etap i położenie gracza.
- Pieczęcie ukończonych zadań i etapów wynikają z postępu bohatera. Po wczytaniu zapisu dziennik odtwarza oznaczenia bez ponownego odgrywania nagrody. Szlak pod **K** gaśnie po sześciu sekundach.
- W Z02 i Z06 serwer wskazuje do polowania tych samych przeciwników, których pokonanie zalicza. Decyduje miejsce pojawienia się przeciwnika. W Z03 piwnica ma 18 × 20 m. Położenia maszyn, obu bocznych pieczęci, kolizji i ścian na mapie wynikają z `mill_layout.gd`.
- Po rozbiciu korony znikają łańcuchy przy kaplicy. Widać naprawy młyna, dostawę ziarna i przygotowania do uczty. Widok zależy od postępu konkretnej postaci.
- Pole `scrolls` przechowuje liczbę zwojów. Nowy bohater otrzymuje jeden zwój, a przy braku pola w starszym zapisie stan wynosi zero. Serwer przechowuje jednorazowe przejście tylko w bieżącej sesji przez 90 sekund. Powrót do wyrobiska wymaga zgodności identyfikatora wyprawy. Plan osady i mapa pokazują prywatny licznik gracza.

### Trofea Traktu

Serwer zapisuje osobisty licznik, ostatni rodzaj wroga i numer wymiany w polu `trophies`. Starszy zapis zaczyna od zera. Każdy z ośmiu potwierdzonych etapów z `corruption_rewards.gd` daje jedno trofeum w tym samym zapisie co PD i złoto. Pozostałe źródła to udział w walce nagradzanej PD, skrzynie oraz pierwsze przebudzenie kamienia. Prywatne fale oblężenia i trening nie pozwalają wielokrotnie odbierać nagród za zadanie.

Przy ogniu pierwszeństwo mają sceny Z05 i epilogu. Wymiana nie przesuwa śledztwa ani nie otwiera wyrobiska. Próg 3, 6 lub 10 wybiera gracz. Serwer sprawdza odległość, postać, numer wymiany, ofertę i pojemność plecaka. [Instrukcja dla gracza](../../prototype/README.md#trofea-traktu) opisuje zasady.

### Punkty kontrolne dla dialogów

| Zatwierdzony stan | Co wolno pokazać |
| --- | --- |
| 13 → 14 | Anonimowy szept po zbadaniu kraty. |
| 23 → 24 | Uwolniona czaszka czeka na decyzję przy postumencie. |
| 24 → 30 | Kostek jest przy postaci. Można go wyjąć nawet z pełnym plecakiem. |
| 30 → 31 | Rozmowa przy schodach lub po powrocie do gry odkrywa adres dostawy. |
| 33, 40, 41, 43, 44, 50 | Kolejno brak worka, lista porcji, trzy wyznania i wspólny wniosek. |
| 51 → 52 | Gracz znajduje pękniętą pieczęć w kostnicy i przenosi ją do lazaretu we wsi. |
| 53 | Kostek pamięta, kim był i co zrobił. |
| 60 → 61 → 62 | Gracz zgłasza gotowość, zamyka kratę i odpiera dwóch napastników, a potem trzech. Śmierć lub rozłączenie przed zwycięstwem cofa próbę do 60. |
| 73, 74, 75, 76, 80 | Śmierć króla, rozbicie korony, nagroda, uczta i spotkanie z górnikiem po odpoczynku. |

### Granice tej wersji

Oblężenie i finał rozgrywają się na istniejącej mapie przed bramą i przy kaplicy. Postęp bramy, prywatne fale i dekoracje pokoju zależą od bohatera. Krypta korzysta z terenu kaplicy. Młyn ma osobne wnętrze. Postacie mogą wspólnie polować na szczury i szkielety z mapy. Starcia fabularne wymagają pokonania własnych przeciwników. Wyprawy do wyrobiska są wejściem w akt II.

Kwestie są tekstowe z krótkimi szeptami. Podstawowe odpowiedzi działają bez pobierania modelu. Swobodną rozmowę obsługuje lokalny [Qwen 3.5 9B](../../prototype/README.md#swobodna-rozmowa-i-wersja-do-dystrybucji). Model może się mylić. Odkryte fakty wybiera kod przed wysłaniem kontekstu. Gracz nie może potwierdzić zadania ani przyznać sobie nagrody przez czat.

## Zakres wdrożenia

### 1. Postęp i dziennik

- [x] Nadaj zadaniom odrębne, trwałe identyfikatory. Z01–Z08 to oznaczenia w scenariuszu, a nazwy NPC i tytuły mogą się zmieniać. Oddziel przyjęcie, wykonanie celu, rozmowę i odbiór nagrody. Uwzględnij rozpoczęcie Z04 przez Kostka bez powrotu do zleceniodawcy.
- [x] Zapisuj postęp na serwerze dla konkretnej postaci. Sprawdzaj właściwy etap, miejsce i osobę przy interakcji. Zakończenie sceny, ponowienie żądania lub ponowne połączenie nie może drugi raz przyznać przedmiotu ani doświadczenia.
- [x] Zachowaj stare zapisy. W sprawdzonej wersji `QUEST_SCHEMA = 2`. Stare klucze to `Kupiec`, `Zielarka`, `Strazniczka`, `CzerwonyRozkaz` i `Dzwonnica`. Nie przypisuj im automatycznie nowych znaczeń. Przy kolejnej wersji wydziel istniejącą migrację 1 → 2 od następnego przejścia i sprawdź oba źródła na kopiach.
- [x] Zachowaj wyposażenie, waluty, statystyki, odebrane nagrody oraz dostęp do zdobytych wypraw. Ustal i opisz sposób wejścia starych bohaterów do nowej kampanii przed włączeniem migracji. Sama ukończona stara misja nr 3 nie jest dowodem uwolnienia czaszki. Nie kasuj zapisu, by rozwiązać konflikt.
- [x] Dopasuj listę do ośmiu zadań w jednym akcie. Obecny układ zakłada sześć kart, w tym cztery cele terenowe. Liczniki szczurów i pieczęci traktuj jako części jednego celu. Sprawdź indeksy ilustracji, liczbę kart, blokady, podpisy, znaczniki NPC, mapę i szlak. Zablokowane miniatury, tytuły oraz dymki nie mogą zdradzać przyszłych odkryć.

### 2. Z01–Z03 i zdobycie towarzysza

- [x] Dodaj ślady wozu, kwit, próbkę, liczenie pięciu szczurów w strefie młyna, kratę i hak od Ruty. Szept Z02 to pojedyncza scena z napisami. Wymaga oględzin kraty, a nie samego wejścia w strefę.
- [x] Zbuduj piwnicę, Strażnika Młyna, dwie boczne pieczęcie i pieczęć postumentu. Zapisuj, które zostały zerwane. Po wyjściu z piwnicy i powrocie gracz kończy bieżący etap.
- [x] W jednej zatwierdzonej interakcji „Zabierz Kostka” zakończ Z03 i przyznaj towarzysza. Źródłem uprawnienia jest stan tej postaci na serwerze. Użyj tego samego warunku przy wyjmowaniu, otwieraniu rozmowy, obsłudze skrótów i pokazywaniu podpowiedzi. Nie zapisuj go w globalnych preferencjach.
- [x] Obsłuż pełny plecak. Kostek nie jest przedmiotem do sprzedania, upuszczenia, założenia w slocie broni ani przeniesienia do kufra. Zachowaj powrót do poprzedniego wyposażenia i możliwość rozmowy w osadzie.
- [x] Przygotuj niezależną od czatu scenę wyjścia do Z04. Jeśli gracz opuścił piwnicę przez teleportację lub utracił połączenie, przy najbliższej bezpiecznej okazji pokaż pominiętą rozmowę dokładnie raz.

### 3. Z04–Z06 i wiedza Kostka

- [x] Rozdziel wydarzenia „zobaczono kwit”, „odczytano cel dostawy”, „policzono jedenaście worków” i „poznano listę porcji”. Gracz po Z01 zna liczbę, a dopiero w Z04 wie, dokąd wysłano ładunek.
- [x] Zapisz osobno wyznania kupca, zielarki i strażniczki, wspólne porównanie notatek oraz wspomnienie po odtworzeniu pieczęci w lazarecie. Nie zdradzaj sekretów przez sam fakt rozpoczęcia zadania.
- [x] Zastosuj [tabelę wiedzy](kostek.md) w rozmowach, szybkich pytaniach, dzienniku i podpowiedziach. Odpowiedzi fabularne dobieraj w grze na podstawie potwierdzonych odkryć. Przy swobodnej rozmowie ogranicz kontekst modelu do otoczenia, tonu i krótkiego ciągu zaakceptowanych wypowiedzi.
- [x] Uruchamiaj Qwen 3.5 9B Q4_K_M z wyłączonym trybem rozumowania. Użyj osobnego katalogu modelu i zachowaj dotychczasowe pliki pamięci postaci.
- [x] Oddziel stały charakter od przeszłości odkrywanej w grze. Usuń z opisu dla modelu dawną rolę strażnika. Nie dopisuj tam wprost prawdy o doradcy. Sprawdź, czy historia rozmowy oraz spóźniona odpowiedź nie przechodzą na inną postać.
- [x] Prowadź na komputerze gracza osobną historię i notatki każdej postaci. Daj graczowi podgląd, możliwość wyłączenia i wyczyszczenia pamięci. Oddziel wypowiedzi gracza od odkryć.
- [x] Uzależnij podpowiedzi od miejsca i postępu. Po pytaniu „Gdzie dokładnie?” dodaj szczegół. Połącz ton rozmowy z mimiką, ruchem dłoni i reakcjami w drodze.
- [x] Powiąż krótkie dopytania z ostatnim tematem. Oddziel opinie od podpowiedzi. Przywracaj pamięć niedawnych kwestii po powrocie do postaci. Zachowaj możliwość celowego powtórzenia.
- [x] Wymagane sceny odtwarzaj z tekstu gry. Brak lokalnego modelu, przerwany proces lub zamknięcie czatu nie blokują zadania. Odpowiedź AI nie potwierdza interakcji, nie przyznaje nagród ani nie przesuwa etapu.

### 4. Z07–Z08, pokój i przejście dalej

- [x] Powiąż próbę kraty z Z05 z obroną w Z07. Użyj świadomego rozpoczęcia oblężenia przy bramie. Chroń mieszkańców i graczy spoza tej sceny. Śmierć lub rozłączenie pozwalają wrócić do obrony.
- [x] Rozdziel zabicie króla, rozbicie korony, powrót do Warty, ucztę i spotkanie z górnikiem. Po zabiciu króla i wyjściu z gry gracz wraca do korony, a po rozbiciu do Warty.
- [x] Na wspólnej mapie odizoluj walkę i zmiany bramy od osób na innym etapie. Stan spokojnej osady i dialogi wynikają z historii danej postaci. Nie usuwaj wspólnych NPC ani przeciwników z całego serwera po zwycięstwie jednej osoby.
- [x] Dodaj widoczne skutki pokoju, bezpieczny powrót do usług, odbudowę młyna, ucztę i odpoczynek. Udostępnij wyprawę z zachowaniem wcześniejszych osiągnięć w wyrobisku. Dzwonnik ani dzwon nie mogą pozostać ukrytym warunkiem ukończenia nowego aktu.
- [x] Zaktualizuj polskie i angielskie teksty, sterowanie, poradnik, ekrany pomocy oraz obie instrukcje README po wdrożeniu danego zakresu. Nie przedstawiaj niegotowych scen jako grywalnych.

## Gdzie zajrzeć w Godot

Ścieżki dotyczą [projektu w katalogu prototype](../../prototype/). Przed edycją wyszukaj też odwołania do starych tytułów, kluczy i nazw celów w testach.

| Obszar | Pliki i punkty wejścia |
| --- | --- |
| Serwer i zapis | [corruption.gd](../../prototype/corruption.gd) prowadzi zadania i osobiste walki. [crypt.gd](../../prototype/crypt.gd) obsługuje wejście, zapis, sieć, sterowanie i interakcje. |
| Treść i nagrody | [corruption_script.gd](../../prototype/corruption_script.gd), [corruption_scene.gd](../../prototype/corruption_scene.gd), [evidence_board.gd](../../prototype/evidence_board.gd) i [corruption_rewards.gd](../../prototype/corruption_rewards.gd). |
| Księga i mapa | [corruption_journal.gd](../../prototype/corruption_journal.gd), [crypt_menu.gd](../../prototype/crypt_menu.gd), [quest_chronicle.gd](../../prototype/quest_chronicle.gd), [trakt_chart.gd](../../prototype/trakt_chart.gd) i [quest_path.gd](../../prototype/quest_path.gd). |
| Dolina | [valley_layout.gd](../../prototype/valley_layout.gd), [backroads.gd](../../prototype/backroads.gd), [old_orchard.gd](../../prototype/old_orchard.gd) i [pilgrim_trail.gd](../../prototype/pilgrim_trail.gd). |
| Świat i przeciwnicy | [mill_cellar.gd](../../prototype/mill_cellar.gd), [corruption_sites.gd](../../prototype/corruption_sites.gd), [trakt_enemy.gd](../../prototype/trakt_enemy.gd) i [royal_effects.gd](../../prototype/royal_effects.gd). |
| Kontekst i opinie | [skull_thread.gd](../../prototype/skull_thread.gd) i [skull_opinion.gd](../../prototype/skull_opinion.gd). |
| Pamięć lokalna | [skull_memory.gd](../../prototype/skull_memory.gd), [skull_recall.gd](../../prototype/skull_recall.gd) i [skull_memory_panel.gd](../../prototype/skull_memory_panel.gd). |
| Osobowość i fabuła | [skull_banter.gd](../../prototype/skull_banter.gd), [skull_lore.gd](../../prototype/skull_lore.gd), [skull_dialogue.gd](../../prototype/skull_dialogue.gd), [skull_events.gd](../../prototype/skull_events.gd), [skull_story.gd](../../prototype/skull_story.gd) i [skull_context.gd](../../prototype/skull_context.gd). |
| Odpowiedzi z gry | [skull_trade.gd](../../prototype/skull_trade.gd), [skull_field.gd](../../prototype/skull_field.gd) i [skull_places.gd](../../prototype/skull_places.gd). |
| Głos i swobodny czat | [skull_view.gd](../../prototype/skull_view.gd), [skull_voice.gd](../../prototype/skull_voice.gd), [skull_chat.gd](../../prototype/skull_chat.gd) i [skull_ai.gd](../../prototype/skull_ai.gd). |

## Próby odbiorowe

| Sprawdź na osobnej postaci testowej | Wynik po wdrożeniu |
| --- | --- |
| Nowa gra, Z02 z wyciszeniem, próba użycia czaszki przed czasem | Widać napis „???”. Do końca rozmowy w Z03 nie ma dostępu do czatu ani wyjmowania czaszki. |
| Oględziny przerwane w Z01, porównanie worków w Z04, zły wybór w Z06 | Powrót do wozu umożliwia nowe oględziny. Stosy liczą się tylko raz, łącznie dają jedenaście. Błędna kolejność przy wosku daje wskazówkę i nie kasuje wykonanych czynności. |
| Srebrnik w Z05 w obydwu kolejnościach i powrót po pierwszej gałązce | Pierwsze miejsce przestaje być aktywne. Mapa i Kostek wskazują drugie. Rozmowa z Rutą jest dostępna po zebraniu obu. |
| Pięć szczurów, powtórne użycie tej samej pieczęci, wyjście po dwóch pieczęciach | Jeden szczur spoza strefy nie liczy się. Pieczęć nie nalicza się dwa razy. Po powrocie zostaje ostatnia. |
| Pełny plecak, model wyłączony, ostatnia pieczęć i przerwanie rozmowy | Postument czeka. Po „Zabierz Kostka” następuje dokładnie jedno przyznanie i można przejść do Z04. |
| Powrót do rozmowy, zmiana konta i wyczyszczenie | `skull_memory.gd` i `skull_memory_panel.gd` w katalogu testów sprawdzają zapis, izolację postaci, powrót do starszego etapu, usuwanie i wyłączenie. |
| Zmiana klawisza, śmierć, ponowne logowanie, zmiana postaci | Widoczne są właściwe przypisania. Kostek pozostaje przy zdobywcy. Inna postać nie dziedziczy rozmów ani odblokowania. |
| To samo pytanie przed i po wyznaniu, również po polsku i angielsku | Wcześniejsza odpowiedź nie potwierdza podpowiedzianego sekretu. Późniejsza odnosi się do odkrycia. Brak ujawnień przez dymki, mapę i szybkie pytania. |
| Dwóch graczy w Z02 i Z07 na wspólnej mapie | Tylko właściwy gracz widzi swoją scenę. Drugi może skorzystać z usług i kontynuować własne zadanie. |
| Wyjście po śmierci króla, po koronie i po uczcie | Brak powtórnej walki, nagrody i oblężenia. Kostek działa. Można wrócić do pokojowej osady i udać się do wyrobiska. |
| Kopie zapisów sprzed i po dawnej migracji, postać z aktywną wyprawą | Zasoby pozostają, postęp nie przeskakuje po drugim uruchomieniu, odblokowane wyprawy są osiągalne. |

### Testy automatyczne

Na mapie 268 × 640 m w Godocie 4.8 na Linuksie przeszło 105 skryptów po imporcie w czystym katalogu. Test patroli przeszedł również w trybie serwera. Obejmuje pełne obchody, pościg, powrót na drogę i dojścia do dziewięciu pulpitów. Test klienta sprawdza czytanie w PL i EN po zmianie klawisza interakcji. Testy lokacji sprawdzają oba stany lazaretu.

We wcześniejszej wersji próba przez WebSocket obejmowała odrzucenie nieprawidłowego przydziału, stworzenie bohatera z czterema punktami, przyjęcie Z01, pokazanie i wygaszenie szlaku oraz powrót do postaci. Oględziny wozu, składu i pieczęci sprawdzono również w trybie graficznym. W teście pełnej kampanii postacie są przenoszone do celów.

We wcześniejszej wersji w Godocie 4.7.2 na Linuksie sprawdzono przejście kampanii na serwerze testowym z dwiema postaciami, stan po wczytaniu, błędy zapisu, sterowanie, dialogi PL/EN i działanie lokalnego Bielika. Test kampanii przenosi graczy do punktów interakcji. Osobna próba po WebSocket objęła utworzenie postaci, dojście do kupca, przyjęcie Z01, odrzucenie próby pominięcia etapów i ponowne połączenie.

```bash
cd prototype
godot --headless --import || exit 1
for test in starting_stats character_camp trophies patrols surface_encounters woodland backroad_surface trail_scenery corruption_campaign corruption_client corruption_script corruption_journal corruption_sites mill_cellar royal_effects skull_companion skull_context skull_dialogue skull_events skull_lore skull_field skull_places skull_trade skull_view npc_quests quest_interface quest_completion quest_path portal_travel loadout_view atlas controls language language_notices cave_expedition
do
  godot --headless --script "res://tests/$test.gd" || exit 1
done
```

W Godocie 4.7.2 na Linuksie sprawdzono generowanie odpowiedzi Qwen 3.5 9B na CPU, ruch żuchwy, przerwanie rozmowy i zachowanie pamięci postaci. W osobnej próbie lokalny serwer HTTPS przesłał pełny plik modelu oraz archiwum llama.cpp dla Windows. Instalator odrzucił niepełny plik, zweryfikował sumy obu pełnych plików i rozpakował silnik.

Po instalacji Qwen 3.5 9B uruchom dodatkowo z katalogu `prototype` test rozmowy z lokalnym modelem i anulowania pytania.

```bash
godot --headless --script res://tests/skull_companion.gd -- --test-qwen
```

### Dalsze próby ręczne

- [ ] Sprawdź instalację z okna rozmowy na Windows x64, także na komputerze ze starszym modelem. Po ponownym uruchomieniu sprawdź pamięć bohatera i czas oczekiwania na pierwszą oraz kolejne odpowiedzi.
- [ ] Przejdź Trakt bez przenoszenia postaci, na świeżym zapisie w Windows. Oceń czas przejścia, ekonomię i trudność walk. Wartości nagród i wytrzymałości bossów są pierwszym balansem.
- [ ] Rozegraj równocześnie oblężenie i finał na dwóch urządzeniach, z różnymi językami. Sprawdź odczytywanie dialogów przy dużej skali interfejsu oraz na wolnym połączeniu.
