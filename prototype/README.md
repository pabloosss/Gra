# Popielny Trakt
Prototyp gry 2.5D w Godot 4.7.2. Oddzielny serwer prowadzi wspólny świat, synchronizuje graczy i przeciwników oraz zapisuje postacie w katalogu danych użytkownika serwera.

Po aktualizacji uruchom ponownie klienta i serwer z tej samej wersji gry.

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
4. W obozie wybierz **Stwórz pierwszą postać**. Przy kolejnych bohaterach użyj przycisku **Nowa postać**.

Po aktualizacji gry uruchom ponownie serwer z tej samej wersji projektu co klienci.

### Tworzenie postaci przy ognisku

Przy ognisku zobaczysz [sześć klas w strojach pokazowych](../reference/screenshots/kreator.webp). Kliknij sylwetkę lub podpis. Bohater zrobi krok do przodu, kiwnie głową i zyska złotą poświatę. Przeciągnij myszą, żeby go obrócić. Klasy możesz też przełączać strzałkami **←** i **→**.

Kliknij **Wybierz klasę**. Teraz widzisz swoją postać w lnianej tunice, z pustymi polami wyposażenia. **Zmień klasę** lub **Esc** wraca do wyboru klasy i zachowuje imię oraz rozdzielone punkty.

Wpisz imię (2–20 znaków) i rozdaj **4 punkty startowe** przyciskami **+** i **−**. Możesz wzmocnić jedną cechę albo podzielić punkty między kilka. Każdy punkt zwiększa Siłę, Zręczność lub Moc zaklęć o 1 albo maksymalne życie, manę lub kondycję o 2. Przykładowo Tropiciel może zyskać 2 pkt Zręczności do strzałów z łuku i 4 pkt kondycji do sprintu.

Kiedy zobaczysz **Rozdano 4 punkty**, wybierz **Stwórz postać**. Z ekranu wyboru klasy możesz wrócić do obozu bez zapisywania. Punkty startowe są darmowe i nie podnoszą ceny późniejszych treningów.

![Mag w tunice po rozdaniu czterech punktów](../reference/screenshots/zepsucie-kreator.webp)

### Obóz wędrowców

Przed namiotami stoją twoi zapisani bohaterowie, maksymalnie czterej. Kliknij model lub imię albo użyj strzałek **←** i **→**. Na dole zobaczysz poziom, życie, złoto i specjalność bohatera. Przy starszych postaciach w tym miejscu może się pojawić dawna przysięga. Kliknij **Wejdź na Trakt** lub naciśnij **Enter**. W grze **Esc → Zmień postać** przenosi z powrotem do obozu.

![Wybór zapisanej postaci w obozie](../reference/screenshots/oboz.webp)

### Klasa i wygląd bohatera

Na start dostajesz do plecaka przedmiot klasowy, miksturę zdrowia i zwój teleportacji. Wciśnij **I**, wybierz broń lub tarczę i kliknij **Załóż**. Gdy pole broni jest puste, podczas walki możesz używać Miecza traktu. Każda klasa może korzystać ze wszystkich typów broni i kuli ognia. Kliknij nazwę klasy w tabeli, żeby zobaczyć jej drzewko.

| Klasa | W plecaku | Gałęzie | Przykład działania |
| --- | --- | --- | --- |
| [Barbarzyńca](../reference/screenshots/talenty_barbarian.webp) | Topór drwala | Szał berserkera, Łamacz szyków, Krwawy wir | Tornado powtarza wir po 0,6 s. W tym czasie możesz wbiec między kolejnych wrogów. |
| [Rycerz](../reference/screenshots/talenty_knight.webp) | Puklerz nowicjusza | Mur tarcz, Straż przysięgi, Święta tarcza | Braterstwo chroni też innych graczy do 5 m od rycerza. Sąd uderza ponownie po wygaśnięciu tarczy. |
| [Mag](../reference/screenshots/talenty_mage.webp) | Jesionowy kostur | Splot płomieni, Lód i rozproszenie, Władca burzy | Błyskawica może dosięgnąć siedmiu wrogów. Jeśli znajdzie tylko jednego, Przeciążenie zwiększa obrażenia. |
| [Tropiciel](../reference/screenshots/talenty_ranger.webp) | Łuk myśliwski | Sokole oko, Trop krwi, Grad strzał | Ciemne niebo pozwala oddać sześć salw. Dobitka wzmacnia ostatnią przeciwko rannym wrogom. |
| [Łotrzyk](../reference/screenshots/talenty_rogue.webp) | Sztylet zwiadowcy | Ostrza z zaułka, Taniec cieni, Skok cienia | Miazmat zatruwa grupę wokół lądowania. Sobowtór po chwili powtarza cięcie. |
| [Nekromanta](../reference/screenshots/talenty.webp) | Różdżka iskier | Klątwy i rozkład, Straż grobowca, Legion umarłych | Przejmij dowodzenie nad pięcioma szkieletami. Rozkaz śmierci wzmacnia ich ciosy przeciwko wskazanemu wrogowi. |

[Mag](art/characters/adventurers/Mage.glb) i [Nekromanta](art/characters/adventurers/Necromancer.glb) korzystają ze szkieletu Maga z KayKit Adventurers 2.0 (Kay Lousberg, CC0). Model widzisz w wyborze postaci i kreatorze, a pozostali gracze widzą go na wspólnej mapie. Na wspólnej mapie bohater obraca się w kierunku, w którym patrzy gracz. Bezczynność, chód, bieg i gest rzucenia kuli korzystają z klipów KayKit. Do walki mieczem dodaliśmy osobny krótki zamach z ostrzem w prawej dłoni.

Starsze sylwetki Low Poly People korzystają z animacji ruchu i walki Quaterniusa. U innych graczy możesz też zobaczyć postawę z tarczą oraz ruch podczas rzucania zaklęcia kosturem.

Kaptur Nekromanty, kapelusz Maga, czapa Barbarzyńcy i przyłbica Rycerza należą do strojów pokazowych. W obozie i podczas wyprawy widać założone przedmioty. Po zdjęciu hełmu lub maski znów widać twarz i włosy bohatera.

W obozie wybierz zapisanego bohatera i **Zmień wygląd**. Obejrzyj model i zatwierdź zmianę przed wejściem na Trakt. Klasa i drzewko pozostają takie same. W tym oknie możesz później przywrócić pierwotną sylwetkę. Złoto, statystyki, ekwipunek i stan zadań są przypisane do postaci.

Aby zwolnić miejsce na koncie, zaznacz bohatera w obozie i wybierz **Usuń postać**. Sprawdź imię i wybierz **Usuń na stałe**. Razem z postacią znikają jej złoto, przedmioty w plecaku i schowku oraz postęp zadań. **Anuluj** lub **Esc** wraca do obozu.

**Starsze zapisy** zachowują wyposażenie i postępy. Klasa wynika z pierwotnego modelu. Dawny Łotrzyk w kapturze staje się Łotrzykiem, a bohaterowie z najstarszej serii Low Poly People dostają drzewko Rycerza. Zręczność przejmuje na początek poziom dawnej Siły, aby zachować obrażenia łuków i sztyletów. Dalsze treningi są niezależne. Gra zachowuje talenty zgodne z nowym drzewkiem i kolejnością zakupu. Pozostałe punkty są dostępne do ponownego rozdania.

**Dawne przysięgi** działają tylko u postaci, które już je mają. Żelazo dodaje 1 pkt obrażeń broni białej i łuków, Żar dodaje 1 pkt obrażeń kuli ognia i broni magicznej, a Źródło zwiększa leczenie miksturą o 2. Cztery punkty rozdajesz tylko przy tworzeniu nowej postaci.

Zaktualizuj klienta i serwer razem. Jeśli własny serwer już działa, uruchom go ponownie z nową wersją projektu.

## Pierwsza wyprawa

Zaczynasz w obozie pod Dzwonnicą z miksturą i zwojem teleportacji, bez przyjętych zadań. Otwórz dziennik klawiszem **J** i poszukaj Dobromira przy stojaku z bronią. Złoty **!** nad mieszkańcem oznacza dostępne zadanie. Podejdź do niego i naciśnij **E**. Przy ognisku możesz odzyskać życie i manę. Za bramą zatrzymaj się na pierwszym rozwidleniu i zbadaj kawałek obręczy w błocie. Jeśli zgubisz trop, naciśnij **K**.

| Przeciwnik | Życie | PD | Jak walczy |
| --- | ---: | ---: | --- |
| [Szczur młynarza](../reference/screenshots/szczur.webp) | 3 | 4 | Przysiada na łapach i po 0,35 s rzuca się do gardła. Celuj w tułów. |
| Kościany wartownik | 7 | 7 | Sygnalizuje zamach mieczem. |
| Popielnik | 10 | 8 | Porusza się powoli i uderza mocniej po długim zamachu. |
| Ork wojownik | 14 | 11 | Unosi topór na 0,7 s. Odsuń się lub wejdź mu za plecy. |
| Ork łucznik | 9 | 9 | Naciąga cięciwę przez 1 s. Gdy grot rozbłyśnie na bursztynowo, zrób krok w bok. |
| Ork mag | 8 | 10 | Przez 1,2 s ładuje kryształ kostura, po czym wypuszcza wolniejszą fioletową kulę. |
| Strażnik Młyna | 18 | za zadanie | Przygotowuje uderzenie obszarowe. Odsuń się i wróć po zamachu. |
| Martwy Król | 48 | za zadanie | Gdy rozświetli się korona, traf króla bezpośrednio, żeby przerwać wskrzeszanie. |

### Drogi przez dolinę

Dolina ma **268 × 640 m**. Główne drogi liczą łącznie 945 m, a czternaście bocznych szlaków kolejne 975 m. Z miejsca odrodzenia w osadzie do [wrót krypty](../reference/screenshots/zepsucie-dolina.webp) jest 620 m. Dokładna trasa pod **M** zależy od miejsca, z którego wyruszysz. Za bramą osady skręć na zachód do rozbitego wozu i dalej nad strumień albo na wschód do Starego sadu. Brukowana droga na północ prowadzi przez [most nad strumieniem](../reference/screenshots/zepsucie-most.webp) do Spalonego Młyna. Obie boczne ścieżki wracają na tę drogę.

Za młynem dojdziesz do rozstajów przy wyrobisku. Zachodnia droga prowadzi na cmentarz i do kostnicy, wschodnia do Wypalonej wsi i obozu orków. Od szuflady w kostnicy do stołu w lazarecie jest [168 m drogą pogrzebową](../reference/screenshots/latarnie-traktu.webp). Przejdziesz ją prosto na wschód bez wracania na rozstaje. Oba szlaki na północ łączą się przed Kaplicą Popiołu.

Na mapie pod **M** przerywane linie oznaczają boczne ścieżki. Symbole drzew odpowiadają ich położeniu w terenie. Na drogach wypatruj kapliczek z lampionami. W dolinie jest siedem takich [miejsc postoju](../reference/screenshots/zepsucie-postoj.webp).

### Zapiski przy latarniach

Wśród 32 zabudowań i ruin jest **9 miejsc z zapiskami**. Poznasz je po świetle nad kartką z czerwoną pieczęcią. Powiększ mapę doliny do co najmniej 150% i najedź kursorem na latarnię, żeby poznać nazwę miejsca.

Podejdź do pulpitu i użyj **E**. Jeśli trzymasz Kostka, najpierw schowaj go klawiszem **5**. Kolejne naciśnięcie **E** przewraca stronę, **Esc** zamyka wpis. Możesz pominąć lekturę i wrócić później. Odkrycia w kampanii odsłaniają kolejną stronę, a po rozbiciu korony mieszkańcy dopisują zakończenia.

| Gdzie szukać | Co zostawili mieszkańcy |
| --- | --- |
| Strażnica przy gościńcu, po prawej za bramą | Polecenie Warty dla drugiej zmiany |
| Stajnia po drodze do rozbitego wozu | Kartka woźnicy do Dobromira |
| Suszarnia w sadzie | Zielnik Ruty |
| Spichlerz za młynem | Tabliczka nocnej zmiany |
| Wyciąg górników | Liczba zjazdów i powrotów |
| Dom grabarza przy cmentarzu | Rachunek za deski i gwoździe |
| Dom czuwania na drodze pogrzebowej | Księga czuwania |
| Izba opatrunkowa przy lazarecie | Historia drewnianego konika |
| Dom pielgrzymów pod kaplicą | Modlitwa dzwonnika |

![Plan doliny i dziewięć miejsc z zapiskami](../reference/maps/dolina-traktu.svg)

### Patrole i boczne drogi

Po powierzchni wędruje **59 przeciwników**. 33 chodzi samotnie, a pozostali trzymają się w 12 parach i trójkach. Zatrzymują się na krańcach tras, zawracają i ruszają w pościg, kiedy cię zauważą. Obserwuj ich przed walką. Czasem wystarczy poczekać, aż się rozdzielą.

| Teren | Patrol | Gdzie uważać |
| --- | --- | --- |
| Spalony Młyn | 6 szczurów | Jeden przy drodze, dwa za młynem przy ziarnie i trzy na zachodnim skraju młyna. |
| Rozstaje, cmentarz i podejście pod kaplicę | 21 szkieletów | Samotny wartownik przecina gościniec przy drogowskazie. Na cmentarzu wypatruj par strażników i pojedynczych pielgrzymów. |
| Szlak za wozem, bród i Wypalona wieś | 18 popielników | Wędrują od zakola za wozem aż po pola na skraju wsi. Pary spotkasz przy ruinie, pogorzelisku i na drodze pogrzebowej. |
| Obóz orków i przełęcz | 14 orków | Wśród skał wypatruj łuczników. Za wąwozem krąży szaman. Pozostali pilnują totemu, namiotów i przejścia pod kaplicę. |

Jeżeli ktoś cię zauważy, może wezwać pobliskich towarzyszy ze swojej grupy. Po zgubieniu celu przeciwnicy obchodzą przeszkody w drodze powrotnej i wznawiają przerwany patrol.

Kościany wartownik nosi miecz i tarczę. Podczas pościgu obraca się w stronę gracza. Kiedy unosi broń, masz około **0,45 sekundy**, żeby wyjść z zasięgu. Strażnik Młyna przygotowuje uderzenie przez **1 sekundę**. Na polanie treningowej możesz przywołać wartownika i przećwiczyć unik.

![Kościany wartownik i zamach widziane przez gracza](../reference/screenshots/kosciany-wartownik.webp)

Na powierzchni szczur może odrodzić się po 24 sekundach, szkielet po 32, popielnik po 40, a ork po 45. Odrodzenie czeka, aż żywi gracze oddalą się od miejsca powrotu przeciwnika. Żywi uczestnicy walki w pobliżu otrzymują doświadczenie. Każdy awans dodaje po 1 do maksymalnego życia i many. Poziom 10 osiągasz przy 600 PD.

W walkach fabularnych każdy gracz spotyka dodatkowych przeciwników. Straż w piwnicy, napastnicy pod bramą i orszak króla są przypisani do twojego zadania. Szczury przy młynie i szkielety na cmentarzu należą do wspólnego świata. Współudział w ich pokonaniu może zaliczyć cel kilku osobom.

### Obóz orków

Na mapie **M** poszukaj czerwonego namiotu na północny wschód od Wypalonej wsi. Za ruiną wypatruj sztandaru z dwoma kłami. Dwóch wojowników patroluje ścieżkę przy totemie. Kolejny chodzi przy ognisku. Łucznik obchodzi namioty od zachodu, a mag od wschodu. Podejdź do maga od wschodu, żeby nie znaleźć się od razu na linii strzału łucznika.

Łucznik i mag wykrywają gracza z 7 m. Od chwili rozpoczęcia ataku celują w to samo miejsce. Możesz zejść z linii strzału lub schować się za namiotem. W drużynie pocisk trafia pierwszą postać na swojej drodze.

![Wojownik na podejściu do obozu orków od strony Wypalonej wsi](../reference/screenshots/oboz-orkow.webp)

### Obóz pod Dzwonnicą i powrót z wyprawy

Trzymaj się kolein na błotnistym trakcie. Po lewej stronie znajdziesz szałas Ruty, kufer i ognisko z kotłem pod ruinami kaplicy. Po prawej Dobromir handluje bronią przed czerwonym namiotem. Zachodnie wyjście prowadzi na polanę treningową, a [brama z proporcami](../reference/screenshots/brama-osady.webp) na szlak do młyna.

![Obóz widziany z miejsca startu](../reference/screenshots/rynek.webp)

Za bramą osady możesz bezpiecznie przygotować się do wyprawy. Potwory przerywają pościg, a postać chowa broń do czasu wyjścia w teren. Pod **M → Plan osady** znajdziesz położenie usług. Podejdź do wybranego miejsca i naciśnij **E**.

- Dobromira poznasz po czerwonym berecie, siwej brodzie i złotej zapince. Kiedy podejdziesz do lady z tarczami, kupiec skinie głową i uniesie dłoń. Naciśnij **E** i wybierz **Pokaż towary**, żeby kupić lub sprzedać sprzęt.
- [Ruta przy szałasie](../reference/screenshots/powitanie-ruty.webp) nosi zielony kaptur z rumiankiem i fiolkę przy pasie. Na powitanie kłania się i wyciąga dłonie. Wybierz **Poproś o leczenie**, żeby bezpłatnie odnowić życie i manę.
- [Warta przy bramie](../reference/screenshots/powitanie-warty.webp) ma stalowy hełm, jasny warkocz i granatowy płaszcz z dzwonem. Czuwa ze skrzyżowanymi rękami, a na powitanie przykłada pięść do serca. W trakcie śledztwa opowie ci, co dzieje się z załogą bramy.
- Kufer obok szałasu Ruty przechowuje 16 sztuk sprzętu dla jednej postaci. Przedmioty możesz przenosić między kufrem i plecakiem. Mikstury i zwoje zostają w plecaku.

![Dobromir wita gracza przy swoim stoisku](../reference/screenshots/dobromir.webp)

![Warta i Ruta w scenie pokazowej](../reference/screenshots/warta-ruta.webp)

Modele [Warty](art/characters/adventurers/Warta.glb), [Ruty](art/characters/adventurers/Ruta.glb) i [Dobromira](art/characters/adventurers/Dobromir.glb) powstały na bazie zestawu KayKit Adventurers 2.0 (Kay Lousberg, CC0). Warta korzysta ze szkieletu Rycerza, a Ruta i Dobromir ze szkieletu Łotrzyka. Każda z tych postaci ma własny strój i gest powitania. Wyglądy w kreatorze pozostają bez zmian.

### Trofea Traktu

Przy rozbitym wozie przebudź kamień podróży i otwórz Zapasy karawany. Po oddaniu pierwszego zadania u Dobromira masz już co najmniej trzy trofea. Możesz wymienić je przy ognisku albo ruszyć do młyna i zbierać na lepszy sprzęt.

Za pokonanie wroga, za którego dostajesz PD, zyskujesz **1 trofeum**. Jeśli poprzednim przeciwnikiem był inny rodzaj potwora, zdobywasz **2 zamiast 1**. W drużynie liczy się udział w walce na takich samych zasadach jak przy PD. Każda nowa skrzynia ze skarbem, przebudzony kamień i zakończone zadanie aktu I dają po jednym trofeum. Na arenie treningowej trofea się nie naliczają.

Pod nazwą lokacji zobaczysz postęp, a po walce także zdobyte PD i złoto. **Esc → Trofea** pozwala podejrzeć nagrody w terenie. Przy ognisku w osadzie naciśnij **E** i wybierz próg oraz jedną nagrodę. Jeśli przy ogniu czeka scena fabularna, najpierw ją dokończ.

| Koszt | Wybierz jedną nagrodę |
| --- | --- |
| 3 trofea | 2 mikstury zdrowia, zwój teleportacji albo 4 złota |
| 6 trofeów | Rzadki element stroju lub biżuteria z jednym rytem albo 8 złota |
| 10 trofeów | Epicki element stroju lub biżuteria z dwoma rytami albo 14 złota |

Sprzęt zależy od klasy. Gra najpierw szuka brakującej części noszonego zestawu, potem przedmiotu na wolne miejsce. Pomija identyczne przedmioty z wyposażenia, plecaka i schowka. Najedź na ofertę, aby porównać statystyki. Przy pełnym plecaku nadal możesz odebrać złoto lub uzupełnić istniejący stos.

**Limit wynosi 10 trofeów na postać.** Płacisz tylko wybrany koszt. Przy stanie 8/10 po odebraniu rzadkiego przedmiotu zostają 2 trofea. Po wymianie oferta się odnawia. Zamknięcie okna, śmierć i wylogowanie zachowują trofea.

### Kamienie podróży

Kamień osady znasz od początku. Pozostałe pięć znajdziesz przy rozbitym wozie, przy Spalonym Młynie, na rozstajach obok wyrobiska, w Wypalonej wsi i przy Kaplicy Popiołu. Każda postać odkrywa je osobno.

Podejdź do uśpionego kamienia i naciśnij **E**, żeby go przebudzić. Przy aktywnym kamieniu **E** otwiera mapę podróży. Wybierasz cel także wtedy, gdy masz tylko jedną dostępną trasę. Jeśli ścigają cię przeciwnicy, najpierw zgub pościg.

- **Złota strzałka** wskazuje kamień, przy którym stoisz.
- **Turkusowa runa** oznacza dostępny cel. Najedź na nią, żeby zobaczyć połączenie. Kliknij runę lub nazwę miejsca, żeby się przenieść.
- **Kłódka** oznacza kamień, który trzeba odwiedzić i przebudzić.

**Esc** zamyka okno bez podróży. Zwykła mapa pod **M** nadal służy do sprawdzania drogi do celu.

![Mapa podróży z osady do Wypalonej wsi](../reference/screenshots/kamienie-podrozy.webp)

### Zlecenia mieszkańców

**Akt I · Zepsucie** zaczyna się przy stoisku Dobromira. Podejdź do kupca, naciśnij **E** i wybierz **Ostatnie zapasy**. Kolejne kwestie przewijasz przyciskiem, klawiszem interakcji, spacją lub Enterem. Przy wyborze możesz odejść przez **Esc**. Usługi kupca i zielarki są dostępne także podczas śledztwa.

Pod **J** zobaczysz postęp, wskazówkę i rozmowy, które masz już za sobą. Wszystkie osiem zadań należy do pierwszego aktu. Następne odkrycia zapisują się na serwerze osobno dla każdego bohatera.

Po ukończeniu zadania zobaczysz animowaną pieczęć, nazwę zadania i nagrodę. Jeśli trwa rozmowa, komunikat poczeka na jej zakończenie. W dzienniku znaki przy numerach zadań i ikonach etapów zostają po ponownym zalogowaniu.

![Ukończone zadania i etapy w dzienniku](../reference/screenshots/zepsucie-dziennik.webp)

**Powrót ze starszej wersji.** Uruchom serwer i klienta z tego samego wydania. Bohater z „Chleba dla umarłych” zaczyna nową historię u Dobromira. Zachowuje poziom, statystyki, złoto, przedmioty i już otwarte wyprawy. Kostka trzeba zdobyć w nowym trzecim zadaniu. Na arenie treningowej jest dostępny od razu.

**Szlak pod stopami** prowadzi do aktualnego celu. W dzienniku **J** wybierz zadanie do śledzenia. Wróć do gry i naciśnij **K**. Na ziemi na **6 sekund** pojawią się złote strzałki. W ostatniej sekundzie powoli gasną. Możesz ukryć je wcześniej tym samym klawiszem albo wywołać ponownie po zgaśnięciu. Skrót zmienisz w **Ustawienia → Sterowanie → Szlak do celu**.

![Szlak z osady do Spalonego Młyna](../reference/screenshots/szlak.webp)

Naciśnij **M** lub wybierz **Mapa** w dzienniku. Złota linia prowadzi do celu, a obok nazwy miejsca zobaczysz, ile metrów zostało. Na powierzchni trasa jest orientacyjna. Uwzględnia drogi, drzewa i główne mury, ale drobne przeszkody trzeba czasem obejść. Przy śledzeniu wyprawy [plan wyrobiska](../reference/screenshots/atlas_wyrobiska.webp) poprowadzi korytarzami do najbliższego wroga, a po oczyszczeniu sal do wyjścia.

Najedź na kamień podróży, żeby sprawdzić nazwę miejsca i stan kamienia. Czerwone plamy wskazują obszary patroli. Od powiększenia 150% pojawiają się też ślady pazurów. Gdy tropisz konkretnego przeciwnika, złoty romb przesuwa się za nim. Przy młynie i na cmentarzu wskazuje najbliższego żywego przeciwnika, który liczy się do zadania. Nawet jeśli podczas pościgu opuści teren patrolu, jego pokonanie wciąż się liczy.

Rolką myszy powiększysz widok pod kursorem do 6× na mapie doliny i do 4× na pozostałych planach. Przytrzymaj lewy przycisk i przeciągnij, żeby przesunąć mapę. Jeśli cel znajdzie się poza widokiem, szukaj strzałki przy krawędzi mapy. Prawy przycisk przywraca pełny widok.

#### Od pierwszego tropu do Martwego Króla

Przy wozie, w składzie i w lazarecie zobaczysz trzy karty. Kliknij kartę albo naciśnij **1**, **2** lub **3**. Klawisz **E** wybiera kolejny krok. Po zbadaniu wszystkich kart naciśnij **E** i dokończ rozmowę, żeby zapisać postęp.

| Zadanie | Co zrobić | Nagroda |
| --- | --- | --- |
| Z01 · Ostatnie zapasy | Zbadaj obręcz na rozwidleniu. Skręć na zachód do wozu z czerwonym daszkiem. Obejrzyj dno, koleiny i postronki. Idź na północny zachód nad strumień, przeszukaj ciało woźnicy i pokaż kwit Dobromirowi. | 8 złota, 4 PD |
| Z02 · Głosy spod młyna | Weź fiolkę od Ruty. Pokonaj pięć szczurów i nabierz mąki spod żaren pod lewym oknem młyna. Zajrzyj pod świecącą kratę przy drzwiach. Zanieś próbkę Rucie i opowiedz jej o szepcie. | 5 złota, 5 PD i hak do włazu |
| Z03 · Głowa do interesów | Podważ hakiem klapę. Pokonaj dwa szkielety i Strażnika Młyna. Zerwij pieczęcie przy żarnach i spuście wody w dowolnej kolejności, a na końcu przy postumencie. Porozmawiaj z czaszką i wybierz **Zabierz Kostka**. | Kostek i 8 PD |
| Z04 · Zatruty chleb | Przy schodach pokaż Kostkowi kwit. Zanieś kwit i próbkę Dobromirowi. Policz worki w trzech stosach za jego stoiskiem i porównaj wynik z kwitem. Sprawdź piec na wschód od ogniska i wróć do kupca. | 10 złota, 6 PD |
| Z05 · Sekrety ocalałych | Opatrz dłoń Dobromira i weź księgę. W Starym sadzie zerwij po gałązce srebrnika z każdej z dwóch kęp o białych kwiatach. Pomóż Rucie rozlać napar. Odbierz klucz od Warty, sprawdź przeciwwagę przy lewym słupie bramy i porównaj zapiski przy ogniu. | 12 złota, 8 PD |
| Z06 · Głos umarłych | Pokonaj królewskiego wartownika na cmentarzu. Otwórz szufladę z mosiężną dłonią w kostnicy. Idź na wschód do lazaretu w Wypalonej wsi. Odtwórz pieczęć na stole medyka. Poznasz go po złotym listku na zielonym płótnie. Ostrzeż Wartę. | 14 złota, 12 PD |
| Z07 · Oblężenie | U Warty wybierz **Jestem gotów**. Opuść kratę przy lewym słupie i wyjdź obok niej. Odeprzyj dwie fale nieumarłych. Najpierw zaatakuje dwóch sług korony, potem chorąży z dwuosobową eskortą. Złam drzewce sztandaru przed bramą i wróć do Warty. | 16 złota, 15 PD |
| Z08 · Martwy Król | Włóż odłamek w pieczęć wrót krypty przed kaplicą. Przełam straż. Na rozkaz „Powstać” uderz w kryształ korony, żeby przerwać wskrzeszanie. Po walce rozbij koronę pod dzwonem i wróć do Warty z wolnym miejscem na amulet. | 15 złota, 18 PD i Głos Popiołu |

<details>
<summary>Podpowiedzi do liczenia worków i naprawy pieczęci</summary>

W składzie są cztery worki pod ścianą, cztery po prawej i trzy pod oknem. Razem jedenaście. Na kwicie widnieje dwanaście kresek.

W lazarecie najpierw dopasuj **Połówki**, potem ogrzej wosk nad **Płomieniem** i na końcu przyłóż **Tłok**. Kolejność klawiszy to **2 → 3 → 1**. Jeśli się pomylisz, przeczytaj wskazówkę i spróbuj ponownie.

</details>

![Odtwarzanie woskowej pieczęci w lazarecie](../reference/screenshots/zepsucie-pieczec.webp)

W piwnicy żarna znajdziesz na lewo od schodów, a spust wody na prawo. Mapa pod **M** pokazuje obie maszyny, stan pieczęci, postument i drogę do wyjścia.

Kostek nie zajmuje miejsca w plecaku. Możesz odejść od postumentu i wrócić po niego później. Zerwanych pieczęci nie trzeba niszczyć ponownie. Jeśli zginiesz lub rozłączysz się w trakcie obrony, wróć do Warty i ponownie zgłoś gotowość.

Przy kaplicy wypatruj łańcuchów i czerwonej pieczęci. Podczas walki z królewską strażą obserwuj tarcze. Zajdź strażników od tyłu lub zaczekaj, aż opuszczą gardę. Po zwycięstwie wróć przez młyn i zajrzyj na plac w osadzie.

![Krużganki i pieczęć przy kaplicy](../reference/screenshots/zepsucie-kaplica.webp)

### Zwój teleportacji i statystyki

Każda nowa postać dostaje jeden zwój. Dobromir sprzedaje kolejne za **5 złota** od sztuki. U niego kupisz też pierwszy zwój dla starszej postaci. Poza osadą otwórz **I** i użyj zwoju prawym przyciskiem albo wybierz **Do osady**. Postać wraca na plac. Niebieski portal przy miejscu startu widzi tylko jego właściciel. Masz **90 sekund** na zakupy i powrót. Niebieski znacznik pod **M** pokazuje, gdzie jest portal i ile zostało czasu. Podejdź do wiru i naciśnij **E**. Portal działa raz i znika po wylogowaniu. Nie przeniesie cię do innej wyprawy, jeśli drużyna rozpoczęła kolejną.

![Portal w osadzie z licznikiem czasu](../reference/screenshots/zepsucie-portal.webp)

Pod **I** przy postaci widać życie, manę, kondycję, obrażenia, obronę i moc kuli ognia. Rozwiń statystyki, by zobaczyć, ile do ataku wnoszą broń, pozostały sprzęt i atrybut postaci. Sprawdzisz też zasięg, koszt ciosu i działanie talentów.

![Rozwinięte statystyki w plecaku](../reference/screenshots/zepsucie-plecak.webp)

### Wyrobisko Głuchych Żył

![Wyciąg, latarnia i kwarc w ostatniej komorze](../reference/screenshots/wyciag.webp)

Po odebraniu amuletu wróć do ogniska na ucztę. Prześpij się do rana i wysłuchaj górnika. Otworzy się droga do wyrobiska. Przy bramie porozmawiaj z Wartą. Wybierz **Wyrobisko Głuchych Żył → Przyjmij wyprawę**. Za młynem skręć na rozstajach na wschód i wypatruj skalnego wejścia. Klawisz **E** przenosi pod ziemię. Wrócisz tą samą drogą.

Siedmiu przeciwników patroluje komory wyrobiska. Pod **M** zobaczysz chodniki, wyjście i położenie żywych wrogów. Licznik na ekranie pokazuje, ilu jeszcze zostało. W trakcie jednej wyprawy zabici pozostają martwi. Gracze obecni w wyrobisku dzielą postęp. Po powrocie wybierz u Warty **Wyrobisko Głuchych Żył → Odbierz zapłatę**. Pierwsza wyprawa daje każdej uprawnionej postaci 12 złota i 10 PD.

Po oczyszczeniu wyrobiska możesz zabrać **Rudę z wyrobiska**. Podejdź do żyły żelaza w ostatniej komorze (oznaczenie **Żyła** na mapie) i naciśnij **E**. Próbka zajmuje jedno miejsce w plecaku. Dobromir odkupi ją za **4 złota**. Każdy uczestnik z ukończonym zleceniem może zabrać własną próbkę, raz na wyprawę, przed rozliczeniem u Warty.

Po odebraniu pierwszej zapłaty za wyrobisko Warta otwiera kolejno **głębie 1–5**. Każda próba wymaga ponownego oczyszczenia komór. Przeciwnicy mają więcej życia i zadają większe obrażenia. Od głębi 3 przy błękitnej żyle czeka **Nadzorca Żyły**. Kiedy wokół niego zapłonie krąg, masz 1,2 sekundy, żeby z niego wybiec. Każda postać, która pozostanie w zasięgu ciosu, może oberwać. Za pierwszą głębię dostajesz 15 złota, 13 PD i przedmiot z dwoma rytami. Na piątej jest to 24 złota, 25 PD i przedmiot. Jeśli plecak jest pełny, Warta zaczeka z wydaniem nowego przedmiotu. Głębię 5 możesz powtarzać. Co drugą udaną próbę Warta wydaje [legendarną broń](#legendarne-bronie), dopóki nie zbierzesz wszystkich sześciu.

### Skrzynie ze skarbami

Szukaj połyskujących zamków. Podejdź do skrzyni na odległość dwóch kroków i naciśnij **E**. Już podczas poszukiwań woźnicy możesz otworzyć **Zapasy karawany** obok rozbitego wozu. Każda postać może otworzyć każdą skrzynię raz. Pozostali gracze nadal widzą własne skarby.

| Miejsce | Zawartość poza złotem |
| --- | --- |
| Spalony Młyn | Dwie mikstury zdrowia |
| Rozbity wóz na zachodzie | Hełm, skórzane rękawice albo zbroja |
| Kostnica | Rzadki przedmiot z Bylicą |
| Wypalona wieś | Sprzęt z Bylicą i dwie mikstury |
| Obóz orków | Rzadka broń dla twojej klasy |
| Zachodnia odnoga wyrobiska | Rzadki element stroju i mikstura |
| Ostatnia komora wyrobiska | Epicka broń dla twojej klasy po oczyszczeniu obu odnóg |
| Kaplica Popiołu | Epicki pierścień po rozbiciu korony |

Złoto od razu trafia do sakiewki, a sprzęt i mikstury do plecaka. Za identyczny przedmiot z tymi samymi rytami dostaniesz jego wartość w złocie. Jeśli zabraknie miejsca, skrzynia zaczeka z całą zawartością. Zajrzyj do plecaka pod **I**, żeby porównać zdobycz z założonym sprzętem.

![Skarb grabarza przy kostnicy](../reference/screenshots/skrzynie.webp)

### Łup i zakupy

Skieruj celownik na ikonę lub nazwę łupu na ziemi. W plecaku, schowku, sklepie, skrzyni treningowej i przy nagrodach za zadania najedź kursorem na przedmiot. Karta pokazuje rzadkość, działanie, cenę sprzedaży i zmiany po założeniu sprzętu. Zielone liczby oznaczają poprawę, czerwone pogorszenie. W przypadku broni dwuręcznej porównanie uwzględnia też zdjęcie tarczy i utratę jej premii.

| Rzadkość | Kolor | Przykład |
| --- | --- | --- |
| Zwykłe | Biały | Żelazny hełm |
| Rzadkie | Niebieski | Maska jasnowidza |
| Epickie | Fioletowy | Łuk wojenny |
| Legendarne | Pomarańczowy | Gniew Kuźni, Głos Popiołu, Węzeł Głębi |

Przedmiot z jednym rytem jest co najmniej rzadki, a z dwoma co najmniej epicki. Rzadkość pomaga rozpoznać sprzęt. O cenie skupu decydują rodzaj przedmiotu i liczba rytów. Głos Popiołu to osobista nagroda, której nie można sprzedać.

U Dobromira wybierz **Pokaż towary**. W zakładce **Kup** zobaczysz całą ofertę, a w **Mistrzowskie** tylko specjalne zamówienia. Możesz przełączać siatkę i listę, sortować towary oraz łączyć filtry typu, stylu walki i rzadkości z wyszukiwaniem. Wybierz **Magię**, żeby zobaczyć sprzęt dla rzucających zaklęcia. Przedmioty uniwersalne pasują do każdego stylu. Wpisz np. `luk`, żeby znaleźć łuki. **Tylko dostępne** ukrywa rzeczy, których nie da się teraz kupić, sprzedać lub odebrać. Przy zmianie zakładki gra pamięta filtry i pozycję przewijania do powrotu do gry.

- Kliknij nazwę lub ikonę, żeby przypiąć porównanie. Najechanie na inny przedmiot pozwala chwilowo podejrzeć jego statystyki.
- **Kup** wkłada przedmiot do plecaka. **Kup i załóż** od razu wyposaża postać i odkłada poprzedni sprzęt do plecaka. Jeśli brakuje miejsca na zdejmowane rzeczy, zakup z założeniem jest zablokowany.
- W zakładce **Sprzedaj** mikstury sprzedajesz pojedynczo. Sprzedaż sprzętu epickiego, legendarnego lub z rytem wymaga potwierdzenia. Cena obok monety dotyczy jednej sztuki.

![Kram Dobromira z filtrem Magia i kartą Szaty zaklinacza](../reference/screenshots/kram_dobromira.webp)

![Potwierdzenie sprzedaży sygnetu z dwoma rytami](../reference/screenshots/sprzedaz.webp)

Żeby podnieść łup, podejdź na odległość jednego metra. Brązowa moneta daje 1, srebrna 5, a złota 10 złota. Pierwsze zabicie dzikiego potwora przez postać bez PD gwarantuje przedmiot z rytem lub legendarną broń. Późniejsze szanse zależą od gatunku. Identyczny łup, który już posiadasz, daje złoto o wartości sprzedaży.

### Legendarne bronie

Leżącą na ziemi legendę rozpoznasz po złotym słupie światła. Na karcie przedmiotu i w rozwijanych statystykach plecaka znajdziesz opis jej efektu. **Każda klasa może używać wszystkich sześciu broni.** W skrzyni na polanie treningowej możesz je od razu wypróbować. Dobromir odkupuje każdą za 25 złota, ale nie wystawia ich na sprzedaż.

| Klasa | Broń | Co daje w walce |
| --- | --- | --- |
| Barbarzyńca | Gniew Kuźni | Zwykły cios toporem zadaje 40% obrażeń także najbliższemu wrogowi w promieniu 2 m od celu. |
| Rycerz | Przysięga Warty | Trafiona riposta przywraca 1 pkt życia i 3 pkt kondycji. |
| Mag | Gwiazda Popiołu | Trafienie naładowanym pociskiem z kostura zwraca 2 pkt many. |
| Tropiciel | Cierń Kniei | Zwykła strzała przebija cel i zadaje 60% obrażeń drugiemu wrogowi do 7 m za nim. |
| Łotrzyk | Ostatni Szept | Sztylet zadaje 2 dodatkowe obrażenia, gdy przeciwnikowi została najwyżej połowa życia. |
| Nekromanta | Dłoń Grabarza | Zabicie głównym pociskiem różdżki przywraca 1 pkt życia i 2 pkt many. Darmowa Iskra nie uruchamia efektu. |

**Nagroda od Warty.** Po pierwszym oczyszczeniu wyrobiska zaczniesz próby głębi. Ukończ głębię 2, potem 4, a następnie co drugą próbę licząc także powtórki głębi 5. Pierwszeństwo ma broń twojej klasy. Jeśli już ją masz, dostaniesz losową brakującą broń. Liczy się założony sprzęt, plecak i schowek. Po skompletowaniu szóstki dostaniesz przedmiot z dwoma rytami. Gra ustala nagrodę osobno dla każdego uczestnika przy ukończeniu zlecenia. Możesz spokojnie zwolnić miejsce w plecaku i wrócić po odbiór.

**Polowanie.** Od głębi 3 Nadzorca Żyły zawsze zostawia przedmiot. Masz 12% szans na jedną z sześciu broni, a w pozostałych przypadkach dostaniesz przedmiot z dwoma rytami. W dolinie 2% przedmiotów upuszczanych przez orków to legendy. Wojownik może zostawić topór lub miecz, łucznik łuk lub sztylet, a mag kostur lub różdżkę.

![Karty sześciu legendarnych broni z efektami, skalowaniem i kosztem ataku](../reference/screenshots/legendarne.webp)

**Legendarne amulety.** Gdy wypijesz miksturę zdrowia, Głos Popiołu przywróci dodatkowo 3 pkt many, a Węzeł Głębi 4 pkt kondycji. Przy pełnym zdrowiu mikstura pozostaje w plecaku.

### Ekwipunek

Otwórz ekwipunek klawiszem **I**. Kliknij przedmiot, żeby przypiąć jego opis. Prawy przycisk myszy, dwuklik lub **Enter** zakłada sprzęt, zdejmuje go, wypija miksturę lub aktywuje zwój. Możesz też przeciągać przedmioty między polami lub na model postaci. Pasujące miejsca podświetlają się na zielono. Przeciągnij sylwetkę, żeby ją obrócić. Kółko myszy przybliża i oddala postać, a dwuklik na modelu przywraca początkowy widok. Tak samo obejrzysz wyposażenie na karcie postaci oraz podczas zmiany wyglądu.

Każda klasa może mieszać elementy wyposażenia. Gdy założysz oba przedmioty z jednego wiersza, dostajesz dodatkową premię. Na karcie przedmiotu zobaczysz, czego brakuje do pary, a w panelu **Statystyki i modyfikatory** sprawdzisz aktywny zestaw.

| Styl walki | Para przedmiotów | Premia za komplet |
| --- | --- | --- |
| Walka wręcz | Żelazny napierśnik i Żelazny hełm | Atak bronią skalującą się z Siłą kosztuje o 1 pkt kondycji mniej. Koszt nie spada poniżej 1. |
| Magia | Szata zaklinacza i Nogawice splotu | +1 do obrażeń magicznych |
| Zręczność | Skórzana zbroja i Nogawice gońca | +1 do obrażeń łuków i sztyletów |

![Ten sam Mag w stroju bazowym oraz w trzech zestawach](../reference/screenshots/zbroje.webp)

U Dobromira wybierz **Zbroje**, **Nogawice** lub **Rękawice**. Wersje z rytami wypadają z przeciwników. Sprzęt magiczny może mieć Iskrę, fizyczny Ostrze, a oba rodzaje Bylicę. Starsze przedmioty zachowują swoje ryty. W skrzyni treningowej nadal znajdziesz też mieszane warianty.

| Przedmiot | Cena w złocie | Premia | Kto może upuścić wersję z rytem |
| --- | ---: | --- | --- |
| Skórzana zbroja | 14 | +1 do obrony | Szkielet |
| Żelazny napierśnik | 36 | +2 do obrony | Ork wojownik, Dzwonnik |
| Szata zaklinacza | 14 | +1 do obrony | Zombie, ork mag |
| Nogawice splotu | 30 | +1 do regeneracji many co 3 s | Ork mag, Dzwonnik |
| Skórzane rękawice | 15 | +1 do obrażeń fizycznych, w tym łuków i sztyletów | Ork łucznik |
| Rękawice maga | 24 | +1 do obrażeń broni magicznej i kuli ognia | Ork mag |

Obrona zbroi sumuje się z obroną hełmu i tarczy. Podczas gry zobaczysz [skórzane rękawice na rękojeści miecza](../reference/screenshots/rekawice_skora.webp) i [rękawice maga przy rzucaniu zaklęć](../reference/screenshots/rekawice_maga.webp).

[Żelazny hełm](../reference/screenshots/zelazny_helm.webp) ma stalowy nosal i złote nity. [Maska jasnowidza](../reference/screenshots/maska_jasnowidza.webp) ma złotą koronę i świecące oczy. Widać też różnicę między skórzanymi spodniami a zielonymi nogawicami gońca. Każdy z czterech amuletów ma swój kształt i porusza się razem z tułowiem. Pierścienie pozostają widoczne w polu ekwipunku. Ryty zmieniają właściwości przedmiotu i zachowują jego podstawowy wygląd.

Strój jest widoczny w obozie i na karcie postaci. Podczas wyprawy widzą go też inni gracze.

Plecak ma 16 pól. Przyciski **Typu** i **Rzadkości** porządkują zawartość bez zmian w założonym zestawie. Przy Dobromirze przycisk **Do skupu** otwiera zakładkę sprzedaży na wybranym przedmiocie. Samo otwarcie skupu niczego nie sprzedaje.

![Szata zaklinacza i Nogawice splotu z aktywną premią za komplet](../reference/screenshots/ekwipunek.webp)

Ostrze zwiększa obrażenia fizyczne, Iskra obrażenia magiczne, a Bylica leczenie miksturą. Przy ladzie kupca naciśnij **E** i wybierz **Pokaż towary**, żeby kupić wyposażenie lub sprzedać rzeczy z plecaka. Mikstura kosztuje 3 złota, spodnie 7, a hełm 10. Za *Ostatnie zapasy* dostaniesz 8 złota. To wystarczy na spodnie albo na miksturę i zwój teleportacji.

### Karta postaci i walka

Naciśnij **C**, żeby zobaczyć bohatera i jego wartości bojowe z założonym sprzętem. Przeciągnij postać, aby ją obrócić. Przy każdym treningu widać obecną wartość, wynik po zakupie i cenę. Najedź na **Trenuj**, żeby sprawdzić, ile złota zostanie lub ile brakuje.

W panelu **C** kupujesz +1 do Siły, Zręczności lub Mocy zaklęć albo +2 do zdrowia, many lub kondycji. Podstawowy limit kondycji wynosi 20 pkt. Każdy punkt wydany na nią w kreatorze zwiększa limit o 2. Trening zwiększa limit o 2 i od razu dodaje 2 pkt do paska. Pierwsze cztery zakupy tej samej statystyki kosztują kolejno 10, 16, 22 i 32 złota. Każda statystyka ma osobną cenę. Awanse i nagrody fabularne nie podnoszą kosztu szkolenia.

![Karta postaci z podglądem treningu i statystykami walki](../reference/screenshots/statystyki.webp)

Pasek i licznik PD pokazują postęp na bieżącym poziomie. Łączną liczbę PD sprawdzisz po najechaniu na licznik na karcie postaci. W trakcie walki obok pasków zasobów widać aktywne efekty bohatera. Nad przeciwnikiem znajdziesz jego zdrowie i nałożone efekty, np. krwawienie.

![Paski życia, aktywne efekty i skróty podczas walki](../reference/screenshots/interfejs_walki.webp)

### Zbrojownia Dobromira

Ikona w rogu broni i pasek **Skalowanie** na karcie przedmiotu pokazują, która statystyka podnosi obrażenia. Każdy punkt właściwej statystyki zwiększa obrażenia trafienia o 1.

- **Zręczność** (zielony łuk) działa na Łuk myśliwski, Łuk wojenny, Sztylet zwiadowcy i Kordzik rozbójnika.
- **Siła** (złoty miecz) działa na pozostałą broń białą, w tym rapier, włócznię i kastety.
- **Moc zaklęć** (fioletowy płomień) działa na kostury, różdżkę i kulę ognia.

Tarcze zapewniają obronę. Premie do obrażeń fizycznych obejmują zarówno broń opartą na Sile, jak i na Zręczności. U Dobromira wpisz w wyszukiwarce `zrecznosc`, aby wyświetlić wszystkie cztery pasujące bronie.

Dobromir sprzedaje 24 dalsze bronie i 5 tarcz z zestawów **KayKit Fantasy Weapons Bits** i **Low Poly Medieval Starter**. W osadzie porozmawiaj z kupcem (**E → Pokaż towary**) i wybierz kategorię. Najedź na ofertę, żeby porównać jej parametry z założonym przedmiotem.

| Wyposażenie | Działanie |
| --- | --- |
| Miecze, sztylety, topory, buławy, młoty i kastety | Cios zużywa kondycję. Lżejsza broń pozwala szybciej ponowić atak. |
| Włócznia i halabarda | Sięgają dalej niż broń krótka i zajmują obie ręce. |
| Łuki | LPM wypuszcza strzałę w kierunku celownika. Strzał zużywa kondycję. Amunicja jest niewyczerpana. |
| Kostury i różdżki | LPM wystrzeliwuje pocisk magiczny. Obrażenia rosną wraz z mocą zaklęć. |
| Tarcze | Załóż tarczę w drugiej ręce przy broni jednoręcznej. Jej obrona zmniejsza otrzymywane obrażenia. |

**Oburącz** walczysz mieczem dwuręcznym, toporem łupieżcy, młotem bojowym, włócznią, halabardą, Gniewem Kuźni oraz wszystkimi łukami i kosturami. Topór łupieżcy daje +4 do obrażeń, kosztuje 4 pkt kondycji i sięga na 2,65 m. Jeżeli w starszym zapisie nosisz go razem z tarczą, znajdziesz ją w plecaku lub, gdy jest pełny, w schowku.

W widoku gracza lewa dłoń podpiera trzonek albo trzyma łuk, a palce prawej puszczają cięciwę przy strzale. Podczas ładowania kuli ognia druga ręka pomaga uformować zaklęcie. Sięgnięcie po łup, otwieranie skrzyni i picie mikstury możesz przerwać atakiem. Drgania i kołysanie dłoni wyłączysz w **Ustawienia → Gra**.

W plecaku (**I**) przeciągnij przedmiot na pole broni lub tarczy. Przy zmianie na broń dwuręczną tarcza trafia do plecaka, jeśli jest w nim miejsce. Po zdjęciu broni podstawowej postać sięga po Miecz traktu. **1** dobywa założonej broni. **2** przełącza na kulę ognia. Na polanie treningowej możesz odebrać ze skrzyni każdą broń i tarczę z oferty kupca.

![Broń biała, łuk i magia w widoku gracza](../reference/screenshots/zbrojownia.webp)

![Porównanie kolorów miecza, tarczy i kostura przed poprawką materiałów i po niej](../reference/screenshots/kolory-uzbrojenia.webp)

Zamach, wypuszczenie strzały, czar i trafienie mają oddzielne odgłosy. Słychać je też u pobliskich graczy. Nagrania z zestawu **Free Fantasy SFX Pack by TomMusic** towarzyszą również podniesieniu rudy i otwieraniu kufra.

### Muzyka i odgłosy świata

W menu i osadzie usłyszysz „Żar pod dzwonnicą”. Za bramą zaczyna się „Trakt pielgrzymów”, a w piwnicy młyna i kopalni grają „Głuche żyły”. Walka wprowadza „Szczęk żelaza”. Przy starciu ze strażnikiem lub nadzorcą rozbrzmiewa „Pod martwą koroną”. Po walce wraca przerwany motyw lokacji. Podczas rozmów i szeptów Kostka muzyka cichnie.

Przy ognisku słychać trzask ognia, a przy moście szum wody. Rytm kroków zależy od przebytej drogi. Kamień, drewno i ziemia brzmią inaczej. Odgłosy otoczenia, kroków oraz dobycia miecza i łuku pochodzą z [paczki TomMusic](../assets/source/audio/free-fantasy-sfx-tommusic). Pięć utworów oraz sygnały zdobycia łupu, awansu, teleportacji, śmierci, wypicia mikstury i przygotowania magii powstały do gry.

### Walka i kontrataki

**Kliknij LPM** na szybki atak. Przytrzymaj LPM do zapełnienia łuku przy celowniku, potem puść. Mocny atak kosztuje o 2 pkt kondycji więcej. Trafienie następuje w chwili cięcia lub wypuszczenia pocisku. Zmiana broni przed trafieniem przerywa zamach.

**Obserwuj pasek pod życiem przeciwnika.** Pokazuje czas do uderzenia albo wystrzelenia pocisku. Przed ciosem ustaw się przodem do wroga i naciśnij **PPM**. Przeciwko łucznikowi czekaj, aż strzała doleci do ciebie. Idealna obrona zwraca koszt, odnawia dodatkowe 4 pkt kondycji i otwiera okno na kontrę. Masz 1,8 s na następny atak. Jeśli spudłujesz, premia przepada.

| Klasa | Mocny atak | Obrona i sposób gry |
| --- | --- | --- |
| Barbarzyńca | **Rozłupanie** rani też do dwóch pobliskich wrogów. | Dwa szybkie trafienia albo idealna garda napełniają furię. Pełne Rozłupanie przerywa zamach zwykłego przeciwnika. |
| Rycerz | **Przełamanie** przerywa zamach. Tarcza wydłuża zachwianie. | Sparuj, zadaj podwójną kontrę i dopiero potem użyj Świętej tarczy. Przytrzymana tarcza zatrzymuje frontalne ciosy kosztem kondycji. |
| Mag | **Wyładowanie** razi cele dookoła trafionego wroga. | Szybkie trafienia ładują wybuch. Idealna Aegida daje oba ładunki i 2 pkt many. |
| Tropiciel | **Przeszycie** z łuku trafia drugiego wroga w linii strzału. | Odskocz w kierunku ruchu lub w tył. Po udanym uniku wykorzystaj dystans na kontrę. |
| Łotrzyk | **Zasadzka** zadaje dodatkowe obrażenia po uniku albo od tyłu. | Przeskocz w kierunku ruchu lub w bok. Zabicie Zasadzką odnawia Przeskok. |
| Nekromanta | **Żniwa** przyspieszają ciosy szkieletów i leczą cię o 1 pkt najwyżej raz na 5 s. | Idealny Całun odnawia 2 pkt many i leczy każdego szkieleta o 1 pkt. |

Mag i nekromanta odzyskują manę za celne trafienia magią. Gdy zabraknie many na różdżkę, kostur lub kulę ognia, kliknij LPM. **Iskra** kosztuje 3 pkt kondycji, a trafienie odnawia 2 pkt many.

Przećwicz ruchy na **Arenie testowej**. W menu **Jak grać → Walka** możesz porównać klasy i sprawdzić, ile trwa ładowanie ataku. W trakcie gry przewodnik otwiera się na klasie twojej postaci.

![Ruchy rycerza, czas parady i sterowanie](../reference/screenshots/walka_klas.webp)

### Zdolności klasowe

Od pierwszego poziomu naciśnij **3** poza azylem. Umiejętność działa od razu i zachowujesz wybraną broń lub kulę ognia. Kolorowa ikona pokazuje gotowość, obok nazwy widać koszt. Na karcie **C** najedź na nazwę zdolności pod postacią, żeby sprawdzić efekt i aktualne obrażenia. Bez wymaganego celu zachowasz zarówno zasoby, jak i gotowość zdolności.

Poniższe wartości dotyczą postaci bez talentów. Trzecia gałąź rozwija zdolność pod **3**. Jej zasięg, liczba trafień i czas odnowienia zmieniają się wraz z wybranymi rangami.

| Klasa | Zdolność | Efekt | Koszt | Odnowienie |
| --- | --- | --- | --- | --- |
| Barbarzyńca | Krwawy wir | Trafia wszystkich w promieniu 4 m. Krwawienie trwa 3 s. | 5 kondycji | 7 s |
| Rycerz | Święta tarcza | Chroni przez 2 s. Fala do 4 m przerywa ataki zwykłych wrogów. Działa też bez celu. | 4 kondycji | 9 s |
| Mag | Łańcuch błyskawic | Wskaż wroga do 14 m. Piorun przeskakuje do 3 razy na kolejne cele w promieniu 5 m. | 4 many | 7 s |
| Tropiciel | [Grad strzał](../reference/screenshots/grad_strzal.webp) | Wskaż wroga do 16 m. Trzy salwy spadają w to samo miejsce, przyszpilając zwykłych wrogów w promieniu 3,2 m. | 4 kondycji | 8 s |
| Łotrzyk | Skok cienia | Doskok do celu w zasięgu 8 m i cięcie zatruwające na 4 s. W zwarciu możesz ciąć bez doskoku. | 4 kondycji | 6 s |
| Nekromanta | Straż umarłych | Przyzywa dwa szkielety na 30 s. Trafienie wroga wskazuje im cel. | 3 many | 15 s |

Wir i tarcza korzystają z Siły, grad i skok ze Zręczności, a piorun i szkielety z Mocy zaklęć. W pierwszych pięciu zdolnościach broń oparta na tej samej statystyce dodaje swoją premię do obrażeń. Wszystkie zdolności działają również po zmianie broni.

![Łańcuch błyskawic w walce testowej z trzema orkami](../reference/screenshots/lancuch_blyskawic.webp)

### Straż umarłych

**Nekromanta** od pierwszego poziomu może przywołać dwóch kościanych strażników. Wyjdź poza azyl i naciśnij **3**. Czar kosztuje **3 many** i odnawia się przez **15 sekund**. Straż walczy przez **30 sekund** lub do śmierci. Ponowne przywołanie zastępuje poprzednią grupę. Wejście do azylu, śmierć i wylogowanie odwołują straż.

![Nekromanta i jego straż na polanie](../reference/screenshots/straz_umarlych.webp)

Strażnicy zajmują miejsca po bokach, z przodu i z tyłu szyku. Podczas postoju możesz rozglądać się bez obracania całego szyku. Przy wąskim przejściu szkielety schodzą z drogi sobie nawzajem, a za przeszkodą doganiają właściciela. W walce rozchodzą się wokół celu. Zmiana piętra przenosi grupę razem z tobą.

W gałęzi **Legion umarłych** trzy rangi **Nieumarłej armii** zwiększają liczebność grupy kolejno do 3, 4 i 5. Na najwyższej randze Więź dusz przedłuża przywołanie do 60 s, Płyty kostne zwiększają życie do 11 pkt, a Pobudka skraca odnowienie do 9 s. Zmiany liczebności, czasu i zdrowia dotyczą kolejnego przywołania. Rozpad zadaje obrażenia przy śmierci szkieletu. Odwołanie grupy i wygaśnięcie czaru nie wywołują wybuchu.

Początkowo każdy strażnik ma 5 pkt życia i może przechwycić strzałę albo pocisk orka. Miętowy pasek życia oznacza twojego szkieleta, niebieski należy do strażnika innego gracza. Przy ikonie czaszki zobaczysz, ilu strażników jeszcze walczy i kiedy znikną.

Straż sama atakuje pobliskich wrogów. Traf przeciwnika, żeby wskazać priorytetowy cel w zasięgu 10 m. Szkielet zadaje połowę obrażeń twojej kuli ognia, po zaokrągleniu w górę. Dostajesz PD, łup i postęp zadania na zwykłych zasadach. Cios szkieleta nie uruchamia talentów za zabicie magią.

[Zobacz walkę z perspektywy Nekromanty](../reference/screenshots/straz_walka.webp)

### Talenty

Naciśnij **T**. Każda klasa ma trzy gałęzie po dziesięć talentów. Każdy talent ma **3 rangi** po jednym punkcie. Na 10. poziomie wydasz **60 z 90 możliwych punktów**. Możesz ukończyć dwie gałęzie albo rozdzielić punkty między wszystkie trzy.

| Poziom | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Łącznie punktów | 0 | 4 | 10 | 16 | 22 | 29 | 36 | 44 | 52 | 60 |

Najedź na ikonę, żeby porównać obecną i kolejną rangę. Dwuklik wydaje jeden punkt. Możesz też wybrać talent i nacisnąć **Poznaj** albo **Rozwiń**. Jeśli prowadzą do niego dwie linie, wystarczy znać **jeden** z połączonych poprzedników. Kolejne rzędy wymagają łącznie 0, 1, 2, 3, 6, 10 i 14 punktów w wyższych rzędach tej samej gałęzi. Panel podaje też wymagany poziom.

**Przykładowy rozwój Nekromanty**

Przeznacz 30 punktów na Legion umarłych, 18 na Klątwy i rozkład i 12 na Straż grobowca. Możesz wtedy prowadzić pięciu strażników, nałożyć klątwę na wybranego wroga, a po zabiciu go magią otrzymać kościaną osłonę. Zszywanie leczy szkielet, który zadał śmiertelny cios, a Myto dusz przywraca ci manę.

W azylu kliknij talent prawym przyciskiem myszy albo wybierz **Cofnij**, aby odzyskać punkt. Jeśli kolejny talent wymaga tego punktu, najpierw cofnij zależną rangę. **Zwróć punkty** po potwierdzeniu zeruje całe drzewko za darmo. Na arenie treningowej masz od razu 60 punktów i możesz je zwracać przy skrzyni. Serwer zachowuje dotychczasowe talenty starszych postaci na pierwszej randze i udostępnia pozostałe punkty za osiągnięty poziom.

![Drzewko Nekromanty z porównaniem czterech i pięciu szkieletów](../reference/screenshots/talenty.webp)

### Mistrzowskie zamówienia

U Dobromira otwórz **Pokaż towary → Mistrzowskie**. Po odebraniu od Warty zapłaty za głębię 1 możesz za 120 złota zamówić sygnet dający +4 do obrażeń fizycznych lub pierścień dający +4 do obrażeń magicznych. Oba zwiększają leczenie miksturą o 1. Po rozliczeniu głębi 3 odblokujesz **Węzeł Głębi** za 190 złota. Ten amulet dodaje po 2 do obrażeń fizycznych, obrażeń magicznych i leczenia miksturą. Mikstura odnawia też 4 pkt kondycji. Najedź na ofertę, aby porównać efekt z założonym wyposażeniem.

### Polana treningowa

Wybierz **Arena testowa** na ekranie startowym, w ustawieniach połączenia, na liście zwykłych postaci lub w menu **Esc** podczas gry na Trakcie. Ta sama mapa uruchamia się na porcie 9081 z osobną listą postaci i zapisem. Utwórz lub wybierz postać treningową i kliknij **Wejdź na arenę**. Zaczynasz przy skrzyni na polanie. Po śmierci odradzasz się w tym samym miejscu. Na polanie stoją trzy rzędy kamieni. Wschodni rząd przywołuje pojedynczego wartownika, popielnika lub szczura. W środkowym wybierzesz trzy szczury, patrol nieumarłych lub Dzwonnika.

**Kamienie orków** stoją w najdalszym rzędzie na zachód od skrzyni. Czerwony przywołuje wojownika, turkusowy łucznika, a fioletowy maga. Podejdź do wybranego kamienia i naciśnij **E**. Każde udane przywołanie odnawia życie, manę i kondycję przywołującego. Nowe przywołanie zastępuje poprzednie starcie na polanie dla wszystkich uczestników treningu. Skrzynia zawiera też relikwię i wszystkie warianty sprzętu spotykane w łupie. Serwer treningowy dla kilku osób można uruchomić poleceniem `godot --headless -- --server --training`.

![Uzbrojenie gracza, Dzwonnik na polanie, odkryte kamienie i rynek osady](../reference/screenshots/trakt-bron-kamienie.webp)

## Punkty odrodzenia w edytorze

W scenie `popielny_trakt.tscn` rozwiń `PunktyStartowe/Potwory`. Każdy znacznik wyznacza miejsce jednego przeciwnika na płaszczyźnie XZ. Serwer kampanii pomija znacznik `DzwonnikPrzyKaplicy`, który działa tylko w trybie treningowym. Aby dodać kolejnego, zduplikuj znacznik, przesuń go na otwarty teren i wybierz gatunek w polu **Species** w Inspektorze. Zapisz scenę i uruchom ponownie serwer. Znacznik **Gracz** wskazuje podłoże w osadzie, a **Trening** polanę dla przywołań. Pozycje podziemnych przeciwników są w scenie `hollow_cave.tscn`, pod węzłem **Potwory**. Nazwa każdego znacznika identyfikuje tego przeciwnika w zapisie wyprawy.

### Modele orków

W Godocie otwórz [Ork.glb](art/enemies/orc/Ork.glb), [OrkLucznik.glb](art/enemies/orc/OrkLucznik.glb) lub [OrkMag.glb](art/enemies/orc/OrkMag.glb). Każdy model zawiera tekstury i siedem animacji na szkielecie Popielnika, opartym na Barbarzyńcy z KayKit Adventurers 2.0 (Kay Lousberg, CC0). W `AnimationPlayer` wybierz `windup`, aby obejrzeć przygotowanie do ataku, i `attack`, aby zobaczyć cios, strzał lub rzucenie zaklęcia.

Na polanie treningowej przywołaj orka przy jednym z trzech kamieni na zachód od skrzyni. Wojownik i łucznik mają bursztynowe tęczówki, a mag fioletowe. Każdy mruga w swoim rytmie, rozgląda się na postoju i kieruje wzrok w stronę skrętu. Przed atakiem zwęża oczy, a po trafieniu na chwilę je przymyka.

W modelu rozwiń węzeł kości głowy i wybierz siatkę `Oczy`. W **Blend Shapes** możesz ręcznie sprawdzić powieki (`Blink`), kierunek spojrzenia (`LookX`, `LookY`) i napięcie brwi (`Focus`). Podczas gry tymi wartościami steruje [orc_visual.gd](orc_visual.gd). Powyżej 20 m klient wyłącza animowanie twarzy klatka po klatce.

W polu **Species** wybierz `orc`, `orc_archer` lub `orc_mage`. Węzły `Grot` i `Krysztal` wskazują miejsca, w których pojawia się poświata podczas celowania. Czas przygotowania ataku określa `WINDUP` w [trakt_enemy.gd](trakt_enemy.gd).

![Łucznik, wojownik z toporem i mag przy ognisku w obozie orków](../reference/screenshots/orkowie.webp)

## Sterowanie

| Klawisz | Działanie |
| --- | --- |
| WASD, mysz, Shift | Ruch, rozglądanie się i sprint |
| 1, 2 | Wybór założonej broni lub kuli ognia |
| LPM | Kliknij, aby zaatakować. Przytrzymaj i puść, aby wykonać mocny atak. |
| PPM | Garda, parada lub unik zależnie od klasy. Użyj tuż przed trafieniem, żeby skontrować. |
| 3 | Natychmiastowe użycie zdolności klasowej |
| 5 | Po trzecim zadaniu lub na arenie. Wyjmij lub schowaj czaszkę. Gdy trzymasz ją w dłoni, **E** lub **LPM** otwiera rozmowę. |
| E, Q | Interakcja ze światem i wypicie mikstury |
| 1, 2, 3 podczas śledztwa | Wybierz kartę przy wozie, w składzie lub w lazarecie. Klawisz **E** przechodzi do następnego kroku. |
| I, C, T, M, J | Plecak, rozwój postaci, talenty, mapa, dziennik zadań |
| K | Pokaż lub ukryj drogę na ziemi do śledzonego celu |
| Esc, N | Menu lub powrót do gry, odrodzenie po śmierci |

Sprint i ataki bronią białą zużywają kondycję. Kula ognia kosztuje 2 many. Bazowa regeneracja wynosi 1 manę co 3 sekundy. Serwer prowadzi grę również przy otwartym menu.

## Kostek, gadająca czaszka

W drugim zadaniu podejdź do kraty i naciśnij **E**. W trzecim uwolnij czaszkę i na końcu rozmowy wybierz **Zabierz Kostka**. Od tej chwili możesz nacisnąć **5**, również w osadzie. Postać schowa broń, tarczę lub magię i uniesie czaszkę. Możesz chodzić i rozglądać się. Kostek czasem sam szepnie, co zauważył. Przy niskim zdrowiu potrafi ostrzec cię również z plecaka. Po odrodzeniu możesz zapytać, co widział przed twoją śmiercią.

![Kostek w Godocie](../reference/screenshots/kostek-zepsucie.webp)

**E** lub **LPM** otwiera rozmowę. Wpisz pytanie i naciśnij **Enter** albo wybierz jeden z czterech przycisków. Gdy Kostek skończy mówić, spróbuj stuknąć go w czoło. Możesz też wpisać „Puść oko”, „Ukłoń się”, „Rozejrzyj się” lub „Szepnij coś”.

| Pytanie | Co sprawdza Kostek |
| --- | --- |
| Pomóż mi z zadaniem | Kostek wskazuje następny krok zależnie od miejsca i postępów. Dopytaj „Gdzie dokładnie?”. O skróty zapytaj osobno „Jak włączyć szlak?”. |
| Co o tym wszystkim myślisz? | Własny komentarz do obecnego etapu. Zapytaj, dlaczego masz mu ufać, a później wróć do tego pytania po wizycie w kostnicy. |
| Opowiedz mi o świecie | Kolejne historie z drogi i odkrycia tej postaci. |
| Pytanie zależne od sytuacji | Zmienia się m.in. przy kupcu, dzwonnicy, zagrożeniu, niskim zdrowiu, dostępnych talentach i po odrodzeniu. |

**Możesz dopytywać.** Zacznij od „Kim jest Ruta?”, potem zapytaj „A gdzie ona jest?”. Po „Ile kosztuje żelazny hełm?” spróbuj „A stać mnie?” i „Ile mi brakuje?”. Kostek ponownie sprawdzi, ile masz złota. Po podpowiedzi o zadaniu „A czemu?” dotyczy powodu wyprawy. Po pytaniu o zaufanie dotyczy słów Kostka.

**„Już to mówiłeś”** pozwala poprosić o inny szczegół, a **„Powtórz”** celowo odtwarza ostatnią kwestię. Napisz **„Nie o to pytam”**, jeżeli Kostek źle zrozumiał temat. Przy wyborze opinii i opowieści gra pomija niedawno użyte kwestie. Po wyczerpaniu możliwości mogą wrócić starsze wypowiedzi. Odpowiedzi o liczbach i przedmiotach mogą pozostać takie same, jeśli stan gry się nie zmienił.

Bez pobierania modelu możesz pytać o postępy, drogę, swoją postać, kupca i mieszkańców oraz pogadać z Kostkiem o tym, co przeżyliście. Pozostałe pytania obsługuje opcjonalny **Qwen 3.5 9B**. Model może się pomylić. Aktualny cel zawsze sprawdzisz w dzienniku.

Świat podczas rozmowy nadal działa. **Esc** zamyka okno. Schowaj czaszkę kolejnym **5**, zanim użyjesz **E** na obiektach w świecie. **1** i **2** pozwalają od razu wybrać broń lub kulę ognia. Kostek może ostrzegać i doradzać. Rozmowa nie wykonuje akcji ani nie przesuwa zadań.

Na początku wypowiedzi słychać jeden krótki szept. W **Ustawienia → Dźwięk** wybierz **Odsłuchaj szept**, żeby sprawdzić brzmienie. Suwak **Szept Kostka** reguluje tylko jego głos. Przy 0% nadal widać napisy, ruch żuchwy i zmiany blasku oczu.

### Pamięć na tym komputerze

Wyjmij Kostka (**5**), porozmawiaj z nim (**E**) i wybierz **Pamięć** u góry okna. Pierwsze **Esc** wraca do rozmowy, drugie ją zamyka. Pamięć działa od razu, również bez pobierania modelu.

| Co wpiszesz | Jak zareaguje Kostek |
| --- | --- |
| Mów mi Paweł | Przy kolejnym wejściu może przywitać cię po imieniu. W niebezpieczeństwie najpierw cię ostrzeże. |
| Zapamiętaj, że lubię łuki | Zapisze notatkę. Przy pytaniu „Co warto kupić?” sprawdzi dostępne łuki, złoto, posiadany sprzęt i miejsce. Gdy zabraknie mikstur, pierwszeństwo ma leczenie. |
| Zapamiętaj, że mój pies ma na imię Burek | Na pytanie „Jak się nazywa mój pies?” przytoczy tę notatkę, nawet jeśli rozmowa zniknęła już z historii. |
| Co ostatnio pisałem? • Co pisałem o łukach? | Przytoczy ostatnią pasującą wiadomość z historii. |
| Mów krótko • Mów dokładniej • Mów normalnie | Zmieni długość wskazówek. Nadal można dopytać o szczegóły. |
| Bez żartów • Więcej żartów | Zmieni ton rozmowy. |
| Mniej komentarzy • Odzywaj się częściej | Zmieni częstotliwość uwag w drodze. Nadal ostrzeże cię o niebezpieczeństwie. |

Gra przechowuje **12 ostatnich par wiadomości i odpowiedzi, 6 notatek oraz ustawienia** w jawnym pliku JSON w `user://kostek/`. Każde konto, postać, adres serwera i tryb gry mają osobny zapis na danym komputerze. Osoba z dostępem do tych plików może je przeczytać. Serwer gry nie synchronizuje rozmów. Nie wpisuj haseł ani innych poufnych danych.

W **Notatkach** możesz usunąć pojedynczy wpis. Wiadomość pozostaje w **Historii**. Wyłączenie pamięci w **Ustawieniach** zatrzymuje dopisywanie i wykorzystywanie wspomnień, a plik zostaje na dysku. **Wyczyść pamięć tej postaci** usuwa po potwierdzeniu historię, notatki, pseudonim i preferencje. Nie zmienia postępów fabuły. Usunięcie bohatera na tym komputerze usuwa też jego lokalny plik.

### Swobodna rozmowa i wersja do dystrybucji

**Windows x64, również po F5.** W oknie rozmowy z Kostkiem wybierz **Pobierz Qwen 3.5 9B · 5,7 GB**. Przygotuj około 6 GB wolnego miejsca na dysku z danymi gry. Podczas pobierania możesz grać. Gra sprawdzi sumy SHA-256 i zapisze pliki w `user://ai/b13530-03b74727`. Jeśli masz już Bielika, pobierz Qwen osobno. Pliki Bielika zostaną na dysku. Każda postać zachowa swoją historię, notatki i ustawienia.

Przy pierwszym pytaniu spoza gotowych dialogów gra uruchamia model na procesorze twojego komputera. Na tę odpowiedź możesz poczekać trochę dłużej. Po 90 sekundach bezczynności gra zwalnia model z pamięci operacyjnej. Jeśli w Windows nie udaje się uruchomić modelu, sprawdź obecność Microsoft Visual C++ Redistributable 2015–2022 x64.

**Instalacja ręczna i paczka z grą.** W edytorze umieść pliki w `prototype/ai/`, po eksporcie w katalogu `ai/` obok pliku wykonywalnego, poza PCK. Gra pominie pobieranie. Na Linuksie przygotuj ten katalog ręcznie.

- [Qwen3.5-9B-Q4_K_M.gguf](https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/blob/3885219b6810b007914f3a7950a8d1b469d598a5/Qwen3.5-9B-Q4_K_M.gguf) od Unsloth, 5 680 522 464 bajty, SHA-256 `03b74727a860a56338e042c4420bb3f04b2fec5734175f4cb9fa853daf52b7e8`.
- [llama.cpp b13530](https://github.com/ggml-org/llama.cpp/releases/tag/b13530) dla właściwej platformy wraz z bibliotekami i licencjami. Windows używa `llama-server.exe`, Linux wykonywalnego `llama-server`.
- Przy dystrybucji dołącz pliki licencyjne modelu (Apache 2.0) i silnika z `prototype/ai/`.

**Prywatność i kontekst rozmowy.** Gra łączy się z modelem na losowym porcie przy `127.0.0.1`. Serwer świata nie otrzymuje pytań i nie wymaga plików AI. Gdy pamięć jest włączona, po powrocie okno przywraca do trzech ostatnich par wypowiedzi. Do modelu trafiają bieżąca wiadomość, krótki opis otoczenia, wskazówki dotyczące tonu oraz co najwyżej dwie bezpośrednio poprzedzające pary swobodnej rozmowy. Odpowiedź z gry lub odrzucona wypowiedź przerywa ten ciąg. Gdy zaczynasz od „Zmieńmy temat” lub „Wyobraź sobie”, Kostek pomija wcześniejszy wątek w kolejnych odpowiedziach. Historia pozostaje w pamięci postaci. Gra sprawdza powtórki i część sprzeczności przed pokazaniem odpowiedzi. Wyjście z postaci czyści okno i kontekst bieżącej sesji. Zapis na dysku pozostaje.

**Testy.** Z katalogu `prototype` uruchom `godot --headless --script res://tests/skull_companion.gd` i `godot --headless --script res://tests/skull_context.gd`. Parametr `-- --test-qwen` dodany na końcu pierwszej komendy sprawdza również lokalną odpowiedź i anulowanie. Wymaga obecności plików AI. Dodatkowe testy to `skull_thread`, `skull_opinion`, `skull_memory`, `skull_memory_panel`, `skull_story`, `skull_banter`, `skull_dialogue`, `skull_view`, `skull_events`, `skull_places`, `skull_trade` i `skull_field` w katalogu `tests`.

## Ustawienia

Przed wyświetleniem menu klient przygotowuje modele, ikony, odgłosy walki i grafikę osady oraz kopalni. Pasek pokazuje postęp bieżącego uruchomienia gry. Pierwsze uruchomienie może potrwać dłużej. Serwer pomija ten etap.

W **Ustawienia → Obraz → Ekrany ładowania** możesz obejrzeć Kaplicę Popiołu, Spalony Młyn, cmentarz i wyrobisko. Zmieniaj plansze strzałkami **←** i **→**, a do ustawień wróć klawiszem **Esc**. W podglądzie pasek zapętla się, żeby można było obejrzeć animację.

![Cztery ekrany ładowania z podpowiedziami](../reference/screenshots/ekrany-ladowania.webp)

Przy łączeniu z serwerem i wchodzeniu do świata świetlny punkt przesuwa się w obie strony. Gra czeka wtedy na odpowiedź serwera. Jeśli musi ponowić próbę, zachowuje tę samą ilustrację.

Domyślnie gra otwiera okno Full HD (1920 × 1080). Jeśli okno z ramką nie mieści się na pulpicie, gra włącza pełny ekran w rozdzielczości monitora. Jeśli gra działa wewnątrz edytora, rozmiarem okna zarządza Godot. Wcześniej zapisane ustawienia obrazu pozostają w mocy.

Na [ekranie startowym](../reference/screenshots/menu_en.webp) wybierz **PL** lub **EN** w prawym górnym rogu. Podczas gry ten sam przełącznik znajdziesz pod **Esc → Ustawienia**. Zmiana działa od razu, także w dzienniku, opisach przedmiotów i drzewkach talentów. Każdy gracz wybiera język niezależnie. Nowa instalacja uruchamia się po polsku.

Przycisk **Jak grać** otwiera krótki przewodnik po pierwszym zadaniu, walce, rozwoju postaci i arenie. Pod **Połączenie** znajdziesz adres serwera i klucz konta.

| Zakładka | Co możesz zmienić |
| --- | --- |
| **Obraz** | Profil grafiki, rozmiar okna, pełny ekran, synchronizację pionową, cienie, wygładzanie, zasięg widzenia i osobny limit FPS w tle. |
| **Dźwięk** | Głośność całej gry, muzyki (domyślnie 55%), walki, otoczenia i szeptu Kostka. Odsłuchaj próbki lub włącz wyciszanie po przełączeniu do innej aplikacji. |
| **Gra** | Czułość i oś Y myszy, pole widzenia, przełączanie sprintu, drgania kamery, pauzę broni po ciosie, znacznik trafienia, liczby obrażeń i kręgi wykrycia. |
| [**Interfejs**](../reference/screenshots/settings_en.webp) | Skalę menu i HUD, kursor, licznik FPS, śledzenie zadań oraz kształt, kolor i rozmiar celownika z podglądem. |
| [**Sterowanie**](../reference/screenshots/sterowanie.webp) | Dwanaście klawiszy ruchu, walki i nawigacji. Domyślnie **W, S, A, D** odpowiadają za ruch, **Shift** za sprint, **1, 2, 3** za broń, kulę ognia i zdolność klasy, **E** za interakcję, **Q** za miksturę, **5** za czaszkę, a **K** za sześć sekund podświetlenia szlaku. |

Aby zmienić klawisz, kliknij jego nazwę i wciśnij nowy. **Esc** anuluje przypisanie. Gra sygnalizuje zajęte i zarezerwowane klawisze. Podpowiedzi pokazują aktualne przypisania.

Zmiany zapisują się automatycznie na tym urządzeniu. **Domyślne klawisze** przywracają samo sterowanie. **Domyślne** po potwierdzeniu resetują pięć zakładek, zachowując język, adres serwera, klucz konta, ostatnią postać i śledzone zadania.

### Płynność ruchu i gra sieciowa

Serwer aktualizuje świat 20 razy na sekundę. Między aktualizacjami gra płynnie przesuwa kamerę, innych graczy i pociski do ostatniej znanej pozycji. Obrót myszy działa niezależnie od tego ruchu. Odrodzenie i daleki teleport od razu ustawiają kamerę w miejscu docelowym.

Bliscy wrogowie pozostają aktywni także za plecami. Gra wstrzymuje animacje odległych modeli poza kadrem, a serwer nadal prowadzi patrole i śledzi cele zadań. Łupy wczytują się w promieniu 64 m. Możesz po nie wrócić, jeśli w międzyczasie nikt ich nie podniósł. Skieruj celownik na ikonę lub nazwę legendarnej broni, żeby odczytać jej statystyki.

Klient i serwer automatycznie uzgadniają kompresję pełnych aktualizacji świata. Każda aktualizacja jest niezależna. Poprzednia wersja gry może nadal korzystać z dotychczasowego formatu. Nie trzeba zmieniać ustawień ani plików postaci.

## Testy gry

Uruchom `godot --headless --script res://tests/world_streaming.gd` z katalogu `prototype`, żeby sprawdzić ruch kamery przy 30–165 klatkach na sekundę, lot strzały, teleportację, zapisywanie łupów i odczyt skompresowanych danych. Test wypisuje rozmiary tej samej aktualizacji przed kompresją i po niej. Test `tests/patrol_view.gd` sprawdza także usypianie i wznawianie modeli po obrocie kamery.

Podział punktów, wczytywanie postaci, ceny treningu i dawne przysięgi sprawdzisz poleceniem `godot --headless --script res://tests/starting_stats.gd` w katalogu `prototype`.

Uruchom `godot --headless --script res://tests/corruption_campaign.gd` dla całej kampanii i `godot --headless --script res://tests/corruption_client.gd` dla rozmów, badania tropów, sterowania i zmiany obszaru. [Pozostałe próby aktu I](../docs/fabula/wdrozenie.md#próby-odbiorowe) obejmują wiedzę Kostka, mapę, przeciwników i zapis.

Test `tests/loading_screen.gd` sprawdza kolejność ilustracji, procent postępu, czekanie na połączenie, ponawianie ładowania, podgląd i układ w obu językach. Testy `tests/surface_horizon.gd`, `tests/mine_scenery.gd` i `tests/spell_flight.gd` obejmują granice świata, wyrobisko i pociski.

Test `tests/patrols.gd` symuluje pełne obchody wrogów, alarm grupy, zamrożenie, odrodzenie i pościg wokół wozu. Sprawdza też swobodne przejście kapsuły gracza po bocznych drogach. Uruchom go również z argumentami `-- --server`. Testy `tests/patrol_view.gd`, `tests/field_atlas.gd`, `tests/backroad_surface.gd` i `tests/wild_sites.gd` obejmują animacje, mapę, nawierzchnię i nowe obiekty.

Uruchom `godot --headless --script res://tests/sparring.gd`, żeby porównać sześć klas w 48 starciach. Każda zaczyna 4 m od przeciwnika ze sprzętem startowym, bez talentów i mikstur. Test sprawdza orka na 1. poziomie postaci oraz Dzwonnika na 4. poziomie po dwóch treningach głównej cechy. Symulacja korzysta z zegara serwera i zaprogramowanych reakcji. Testy `duel.gd` i `combat_input.gd` sprawdzają zasady walki oraz sterowanie myszą.

`tests/first_person.gd` i `tests/hand_poses.gd` sprawdzają ustawienie dłoni, ciągłość chwytu i zmianę pola widzenia. `tests/rat_visual.gd` weryfikuje model [szczura](art/enemies/rat/Szczur.glb), a `tests/quest_path.gd` prowadzenie do kolejnych celów.

`tests/language.gd` sprawdza zmianę języka, zapis, układ menu, opisy talentów oraz wpływ opcji na rozgrywkę. `tests/language_notices.gd` weryfikuje komunikaty serwera i świata. `tests/controls.gd` sprawdza zmianę klawiszy, konflikty i podpowiedzi w obu językach.

Test `godot --headless --script res://tests/character_stats.gd` sprawdza przeliczanie PD, wartości bojowe, podgląd i koszt treningu oraz przełączanie paneli. Test `godot --headless --script res://tests/field_hud.gd` kontroluje układ interfejsu walki. W `tests/settings_sliders.gd` sprawdzisz suwaki i układ zakładek przed wejściem do świata oraz w trakcie gry.

Test `godot --headless --script res://tests/pointer_alignment.gd` sprawdza krawędzie przycisków logowania i pauzy w trzech rozdzielczościach przy skalach 80%, 100% i 120%.

Test `godot --headless --script res://tests/client_warmup.gd` uruchamia grę przez ekran ładowania i sprawdza gotowość broni, dźwięków oraz ponowne użycie liczb obrażeń. Uruchom go również bez `--headless`, aby sprawdzić zwolnienie podglądów po wyrenderowaniu świata.

Test `godot --headless --script res://tests/camp_scenery.gd` sprawdza tekstury i kolory 14 modeli po imporcie oraz obecność pięciu namiotów na planie osady.

Test `godot --headless --script res://tests/orc_encounter.gd` sprawdza trzy modele orków w walce, uniki, pociski, osłony i odrodzenia. Test `godot --headless --script res://tests/orc_model.gd` sprawdza kolory orka i topora, mocowanie broni, ruch dłoni i zgodność siedmiu animacji z Popielnikiem. Test `godot --headless --script res://tests/orc_face.gd` sprawdza mocowanie oczu, niezależne mruganie i mimikę w walce.

Test `godot --headless --script res://tests/merchant_actor.gd` sprawdza modele, kolory, gesty i poświatę zadań Warty, Ruty i Dobromira. Sprawdza też zasięg handlu oraz wygląd Łotrzyka po wizycie w obozie.

Testy `tests/necromancy.gd`, `tests/guard_motion.gd` i `tests/summon_view.gd` sprawdzają przywołanie, obchodzenie przeszkód, walkę, nagrody i animacje strażników.

Uruchom `godot --headless --script res://tests/talent_progression.gd`, żeby sprawdzić przyznawanie punktów, wczytywanie postaci i zwrot punktów. W tym samym katalogu są też testy migracji postaci, sprzętu startowego i walki sześciu klas (`class_combat.gd`, `talent_combat.gd`, `talent_paths.gd`, `physical_paths.gd`, `magic_paths.gd`, `skill_paths.gd`) oraz testy obsługi myszy, klawiatury i skalowania drzewka (`talent_menu.gd`).

Polecenie `godot --headless --script res://tests/character_camp.gd` sprawdza wybór bohatera myszą i klawiaturą, animację, ostrość podglądu przy zmianie skali interfejsu oraz przejścia między obozem a innymi ekranami.

Uruchom `godot --headless --script res://tests/headgear.gd`, a następnie analogicznie `tests/legwear.gd`, `tests/pendants.gd`, `tests/body_armor.gd` i `tests/gloves.gd`. Testy obejmują 24 sylwetki, wymianę przedmiotów oraz powrót do pierwotnego stroju. Test `tests/armor_inventory.gd` sprawdza zakupy, premie i modele dłoni w pierwszej osobie. Test `tests/loadout_view.gd` sprawdza także przybliżanie i zmianę stroju w otwartym plecaku.

Test `godot --headless --script res://tests/treasure.gd` sprawdza dojście do zamków, łup sześciu klas, pełny plecak, zapis i ponowne wejście do gry. Testy `treasure_model.gd`, `treasure_fx.gd`, `treasure_audio.gd` i `treasure_toast.gd` sprawdzają animację, efekty, dźwięk i powiadomienia.

Testy `tests/legend_combat.gd`, `tests/legend_cards.gd` i `tests/cave_expedition.gd` sprawdzają efekty w walce, karty PL/EN oraz odbiór i zapis nagród w wyrobisku. Uruchom każdy przez `godot --headless --script` z katalogu `prototype`.

Test `godot --headless --script res://tests/gear_sets.gd` sprawdza ryty, premie zestawów, porównania i koszt ataku na serwerze.

Test `godot --headless --script res://tests/merchant.gd` sprawdza filtry, podgląd ofert, zakup, potwierdzanie sprzedaży i odbiór ze skrzyni. Uruchom w ten sam sposób `tests/loadout_view.gd` dla obsługi plecaka i skalowania interfejsu oraz `tests/trade_actions.gd` dla zakupu z założeniem, sortowania i cofania zmian po błędzie zapisu. Uruchom `godot --headless --script res://tests/item_descriptions.gd`, aby porównać opisy z efektami po założeniu przedmiotów.

Po zaimportowaniu projektu uruchom w katalogu `prototype` polecenie `godot --headless --script res://tests/loot_progression.gd`. Sprawdza wczytanie starszego ekwipunku, przenoszenie rytowanego przedmiotu, naliczanie premii i awanse. Reguły osady, schowka oraz podróży sprawdza polecenie `godot --headless --script res://tests/town_services.gd`.

Testy `economy_balance.gd`, `surface_encounters.gd`, `enemy_presentation.gd`, `npc_quests.gd` i `cave_expedition.gd` uruchamia się tą samą komendą z odpowiednią nazwą pliku. Sprawdzają kolejno ceny i zakupy, rozmieszczenie spotkań, wyświetlanie potworów, zlecenia mieszkańców i kolejne wyprawy do wyrobiska.

Modele, animacje i położenie stóp sprawdza test `res://tests/animated_heroes.gd`. Przejście od punktu odrodzenia do mieszkańców, kufra, młyna i celów zadań po rozmieszczeniu rekwizytów sprawdza test `res://tests/prop_routes.gd`.

Kliknięcia w 30 kart w skali 80%, 100% i 120%, przyciski dialogowe, wybór śledzonego zadania i odbiór nagrody sprawdza test `res://tests/quest_interface.gd`.

Sprite grella pochodzi z arkusza Pawła „Nmn” Zarzyńskiego, Monster for 3d shooter – Sprite (CC0), OpenGameArt. Zastosowano wyciętą klatkę z przezroczystym tłem.
