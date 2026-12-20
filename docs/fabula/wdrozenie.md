# Akt I • Plan prac nad grą

[Kanon](README.md) · [Scenariusz](akt-1.md) · [Kostek i wiedza gracza](kostek.md) · [Instrukcja uruchomienia gry](../../prototype/README.md)

**Stan początkowy planu** sprawdzono w [wersji 73410a2](https://github.com/pabloosss/Gra/commit/73410a28fee7c9665cc25b5117024226db73297c). Samo dodanie dokumentacji nie zmienia działania gry. Poniższe pola opisują zakres kolejnych zmian. Przed pracą porównaj je z najnowszym kodem i zaznaczaj tylko elementy rzeczywiście wdrożone oraz sprawdzone.

## Stan rozmów w prototypie

- [x] Kostek rozpoznaje cel z dziennika oraz etap „Chleba dla umarłych”. Obsługuje cztery pytania, rozmowę po polsku i angielsku, ceny, plecak, schowek, walkę, rozwój, orientację w terenie, reakcje na okolicę oraz kliknięcie w czoło. Gotowe odpowiedzi i szept działają bez modelu. Swobodna rozmowa korzysta z lokalnego Bielika.
- [x] [Wspomnienia Kostka](../../prototype/skull_memories.gd) i [test rozmowy](../../prototype/tests/skull_dialogue.gd) rozróżniają potwierdzone kroki nowego aktu od starych zapisów. Test podaje przykładowy stan postaci z polem `trakt_step`. Wymiana wiadomości, numer dawnego zlecenia ani wybór celu na mapie nie odblokowują wspomnień.
- [ ] Podłącz sceny nowego aktu do serwera i zweryfikuj rozmowy podczas przejścia całej kampanii. W „Chlebie dla umarłych” klawisz **5** pozostaje dostępny od początku. Bez sceny z Z03 nie można wymagać uwolnienia Kostka. Przy wdrażaniu nowego dziennika zachowaj oddzielny warunek dla starszych postaci.

## Najpierw ustal, nad czym pracujesz

| Obszar | Co działa w punkcie wyjścia | Co ma działać po zmianach |
| --- | --- | --- |
| Kampania | „Chleb dla umarłych”, pięć zadań przedstawianych jako pięć aktów. | „Zepsucie” to **jeden akt z ośmioma zadaniami**. Wyrobisko otwiera akt II. |
| Kostek | Czaszka dostępna od początku. W opisie dla modelu jest dawnym strażnikiem. | Doradca i badacz. Szept w Z02, dołączenie w Z03, ujawnienie przeszłości w Z06. |
| Przyczyna choroby | Starsze cele dotyczą czarnego bochna, gońca i rozkazu. | Nieumarli skazili mąkę pyłem z kryształu. Kwit, księga i piec prowadzą do tego odkrycia. |
| Zakończenie | Dzwonnik, uruchomienie dzwonu i odbiór nagrody u Warty sterują dostępem do wypraw. | Król ginie w Z08, gracz rozbija koronę i wraca do Warty. Po uczcie i odpoczynku pojawia się górnik. |
| Świat | Wspólna mapa i postęp przechowywany dla postaci. | Różne postacie mogą jednocześnie przeżywać różne sceny. Pomoc w walce nie odsłania sekretów innym. |

**Pierwszy zalecany zakres implementacji** obejmuje Z01–Z03 wraz z zapisem i ponownym wejściem do gry. Sprawdź najpierw, czy istnieje kompletna droga do „Zabierz Kostka”. Włączenie samej blokady klawisza w starej kampanii odebrałoby wszystkim dostęp do towarzysza.

## Kolejność prac

### 1. Postęp i dziennik

- [ ] Nadaj zadaniom odrębne, trwałe identyfikatory. Z01–Z08 to oznaczenia w scenariuszu, a nazwy NPC i tytuły mogą się zmieniać. Oddziel przyjęcie, wykonanie celu, rozmowę i odbiór nagrody. Uwzględnij rozpoczęcie Z04 przez Kostka bez powrotu do zleceniodawcy.
- [ ] Zapisuj postęp na serwerze dla konkretnej postaci. Sprawdzaj właściwy etap, miejsce i osobę przy interakcji. Zakończenie sceny, ponowienie żądania lub ponowne połączenie nie może drugi raz przyznać przedmiotu ani doświadczenia.
- [ ] Zachowaj stare zapisy. W sprawdzonej wersji `QUEST_SCHEMA = 2`. Stare klucze to `Kupiec`, `Zielarka`, `Strazniczka`, `CzerwonyRozkaz` i `Dzwonnica`. Nie przypisuj im automatycznie nowych znaczeń. Przy kolejnej wersji wydziel istniejącą migrację 1 → 2 od następnego przejścia i sprawdź oba źródła na kopiach.
- [ ] Zachowaj wyposażenie, waluty, statystyki, odebrane nagrody oraz dostęp do zdobytych wypraw. Ustal i opisz sposób wejścia starych bohaterów do nowej kampanii przed włączeniem migracji. Sama ukończona stara misja nr 3 nie jest dowodem uwolnienia czaszki. Nie kasuj zapisu, by rozwiązać konflikt.
- [ ] Dopasuj listę do ośmiu zadań w jednym akcie. Obecny układ zakłada sześć kart, w tym cztery cele terenowe. Liczniki szczurów i pieczęci traktuj jako części jednego celu. Sprawdź indeksy ilustracji, liczbę kart, blokady, podpisy, znaczniki NPC, mapę i szlak. Zablokowane miniatury, tytuły oraz dymki nie mogą zdradzać przyszłych odkryć.

### 2. Z01–Z03 i zdobycie towarzysza

- [ ] Dodaj ślady wozu, kwit, próbkę, liczenie pięciu szczurów w strefie młyna, kratę i hak od Ruty. Szept Z02 to pojedyncza scena z napisami. Wymaga oględzin kraty, a nie samego wejścia w strefę.
- [ ] Zbuduj piwnicę, Strażnika Młyna, dwie boczne pieczęcie i pieczęć postumentu. Zapisuj, które zostały zerwane. Po wyjściu z piwnicy i powrocie gracz kończy bieżący etap.
- [ ] W jednej zatwierdzonej interakcji „Zabierz Kostka” zakończ Z03 i przyznaj towarzysza. Źródłem uprawnienia jest stan tej postaci na serwerze. Użyj tego samego warunku przy wyjmowaniu, otwieraniu rozmowy, obsłudze skrótów i pokazywaniu podpowiedzi. Nie zapisuj go w globalnych preferencjach.
- [ ] Obsłuż pełny plecak. Kostek nie jest przedmiotem do sprzedania, upuszczenia, założenia w slocie broni ani przeniesienia do kufra. Zachowaj powrót do poprzedniego wyposażenia i możliwość rozmowy w osadzie.
- [ ] Przygotuj niezależną od czatu scenę wyjścia do Z04. Jeśli gracz opuścił piwnicę przez teleportację lub utracił połączenie, przy najbliższej bezpiecznej okazji pokaż pominiętą rozmowę dokładnie raz.

### 3. Z04–Z06 i wiedza Kostka

- [ ] Rozdziel wydarzenia „zobaczono kwit”, „odczytano cel dostawy”, „policzono jedenaście worków” i „poznano listę porcji”. Gracz po Z01 zna liczbę, a dopiero w Z04 wie, dokąd wysłano ładunek.
- [ ] Zapisz osobno wyznania kupca, zielarki i strażniczki, wspólne porównanie notatek oraz wspomnienie w kostnicy. Nie zdradzaj sekretów przez sam fakt rozpoczęcia zadania.
- [ ] Zastosuj [tabelę wiedzy](kostek.md) w rozmowach, szybkich pytaniach, dzienniku i podpowiedziach. Do modelu przekaż wyłącznie poznane fakty, właściwy cel i obecny kontekst postaci. Nie dawaj modelowi pełnej fabuły do samodzielnego filtrowania.
- [x] Oddziel stały charakter od przeszłości odkrywanej w grze. Usuń z opisu dla modelu dawną rolę strażnika. Nie dopisuj tam wprost prawdy o doradcy. Sprawdź, czy historia rozmowy oraz spóźniona odpowiedź nie przechodzą na inną postać.
- [ ] Wymagane sceny odtwarzaj z tekstu gry. Brak lokalnego modelu, przerwany proces lub zamknięcie czatu nie blokują zadania. Odpowiedź AI nie potwierdza interakcji, nie przyznaje nagród ani nie przesuwa etapu.

### 4. Z07–Z08, pokój i przejście dalej

- [ ] Powiąż próbę kraty z Z05 z obroną w Z07. Użyj świadomego rozpoczęcia oblężenia przy bramie. Chroń mieszkańców i graczy spoza tej sceny. Śmierć lub rozłączenie pozwalają wrócić do obrony.
- [ ] Rozdziel zabicie króla, rozbicie korony, powrót do Warty, ucztę i spotkanie z górnikiem. Po zabiciu króla i wyjściu z gry gracz wraca do korony, a po rozbiciu do Warty.
- [ ] Na wspólnej mapie odizoluj walkę i zmiany bramy od osób na innym etapie. Stan spokojnej osady i dialogi wynikają z historii danej postaci. Nie usuwaj wspólnych NPC ani przeciwników z całego serwera po zwycięstwie jednej osoby.
- [ ] Dodaj widoczne skutki pokoju, bezpieczny powrót do usług, odbudowę młyna, ucztę i odpoczynek. Udostępnij wyprawę z zachowaniem wcześniejszych osiągnięć w wyrobisku. Dzwonnik ani dzwon nie mogą pozostać ukrytym warunkiem ukończenia nowego aktu.
- [ ] Zaktualizuj polskie i angielskie teksty, sterowanie, poradnik, ekrany pomocy oraz obie instrukcje README po wdrożeniu danego zakresu. Nie przedstawiaj niegotowych scen jako grywalnych.

## Gdzie zajrzeć w Godot

Ścieżki dotyczą [projektu w katalogu prototype](../../prototype/). Przed edycją wyszukaj też odwołania do starych tytułów, kluczy i nazw celów w testach.

| Obszar | Pliki i punkty wejścia |
| --- | --- |
| Definicje i logika zadań | [quests.gd](../../prototype/quests.gd) — `CHAIN`, `JOBS`, `TARGETS`, `unlocked()`, `speak()`, `record_kill()`, `bell_stage()`. [journey.gd](../../prototype/journey.gd) opisuje regiony i dawną misję finałową. |
| Serwer, zapis, klient | [crypt.gd](../../prototype/crypt.gd) — `load_quests()`, `cache_gear()`, `save_gear()`, `reward_encounter()`, `draw_state()`. Sprawdź też warunki `chapel`, `story_accepted` i wersję stanu przy wejściu. |
| Cele, rozmowy i księga | [quest_guide.gd](../../prototype/quest_guide.gd), [quest_chronicle.gd](../../prototype/quest_chronicle.gd), [quest_folio.gd](../../prototype/quest_folio.gd), [town.gd](../../prototype/town.gd). |
| Ślady, szlak i przeciwnicy | [quest_relics.gd](../../prototype/quest_relics.gd), [quest_relics.tscn](../../prototype/quest_relics.tscn), [quest_path.gd](../../prototype/quest_path.gd), [trakt_chart.gd](../../prototype/trakt_chart.gd), [trakt_enemy.gd](../../prototype/trakt_enemy.gd). |
| Dostęp do czaszki | [crypt.gd](../../prototype/crypt.gd) — `equip()`, `open_skull_chat()`. [bindings.gd](../../prototype/bindings.gd) odpowiada za przypisania. [skull_chat.gd](../../prototype/skull_chat.gd) — otwarcie, szybkie pytania, `_send()`, `reset()`. |
| Wiedza, głos i języki | [skull_ai.gd](../../prototype/skull_ai.gd) — `PERSONA`. [skull_context.gd](../../prototype/skull_context.gd) — `describe()`, `_objective()`. [skull_voice.gd](../../prototype/skull_voice.gd), [language.gd](../../prototype/language.gd), [en_campaign.gd](../../prototype/en_campaign.gd). |
| Przejście do wyrobiska | [crypt.gd](../../prototype/crypt.gd) — `bell_task()`, `ring_chapel_bell()`, `cave_contract_action()`. Sprawdź też [expedition.gd](../../prototype/expedition.gd) i [cave.gd](../../prototype/cave.gd). |

## Próby odbiorowe

| Sprawdź na osobnej postaci testowej | Wynik po wdrożeniu |
| --- | --- |
| Nowa gra, Z02 z wyciszeniem, próba użycia czaszki przed czasem | Widać napis „???”. Do końca rozmowy w Z03 nie ma dostępu do czatu ani wyjmowania czaszki. |
| Pięć szczurów, powtórne użycie tej samej pieczęci, wyjście po dwóch pieczęciach | Jeden szczur spoza strefy nie liczy się. Pieczęć nie nalicza się dwa razy. Po powrocie zostaje ostatnia. |
| Pełny plecak, model wyłączony, ostatnia pieczęć i przerwanie rozmowy | Postument czeka. Po „Zabierz Kostka” następuje dokładnie jedno przyznanie i można przejść do Z04. |
| Zmiana klawisza, śmierć, ponowne logowanie, zmiana postaci | Widoczne są właściwe przypisania. Kostek pozostaje przy zdobywcy. Inna postać nie dziedziczy rozmów ani odblokowania. |
| To samo pytanie przed i po wyznaniu, również po polsku i angielsku | Wcześniejsza odpowiedź nie potwierdza podpowiedzianego sekretu. Późniejsza odnosi się do odkrycia. Brak ujawnień przez dymki, mapę i szybkie pytania. |
| Dwóch graczy w Z02 i Z07 na wspólnej mapie | Tylko właściwy gracz widzi swoją scenę. Drugi może skorzystać z usług i kontynuować własne zadanie. |
| Wyjście po śmierci króla, po koronie i po uczcie | Brak powtórnej walki, nagrody i oblężenia. Kostek działa. Można wrócić do pokojowej osady i udać się do wyrobiska. |
| Kopie zapisów sprzed i po dawnej migracji, postać z aktywną wyprawą | Zasoby pozostają, postęp nie przeskakuje po drugim uruchomieniu, odblokowane wyprawy są osiągalne. |

**Testy do dostosowania i uruchomienia przy zmianach w grze.** Obecne testy opisują starszą kampanię. Zachowaj ich sprawdzanie postępu, zapisu i interakcji, dodając przypadki z tabeli. Polecenia uruchom z katalogu głównego repozytorium po przygotowaniu Godot zgodnie z [instrukcją](../../README.md).

```bash
cd prototype
godot --headless --import || exit 1
for test in npc_quests quest_interface quest_path atlas skull_companion skull_context skull_dialogue skull_events skull_view skull_field skull_places skull_trade controls language language_notices cave_expedition
do
  godot --headless --script "res://tests/$test.gd" || exit 1
done
```

**Do ustalenia przy wdrażaniu** pozostają wartości nagród, statystyki przeciwników, dokładne współrzędne w świecie oraz sposób wprowadzenia istniejących bohaterów do nowego aktu. Scenariusz nie narzuca liczb dla balansu ani konwersji postępów gracza.
