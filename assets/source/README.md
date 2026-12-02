# Katalog materiałów źródłowych

| Materiały | Zawartość i zastosowanie |
| --- | --- |
| [Low Poly People](characters/low-poly-people.zip) | 18 wariantów postaci w GLB i FBX. Każdy GLB zawiera szkielet bez klipów animacji. Modele do wyboru wyglądu w kreatorze. |
| [Rycerz](characters/) | Trzy archiwa RAR serii Knight — Basic, Advanced Combat i Extended Movement. Zgodność z modelami Low Poly People wymaga sprawdzenia. |
| [Przeciwnicy](enemies/) | Arkusz grella. Wyciętą klatkę wykorzystuje prototyp. |
| [Gotycki interfejs](ui/gothic/) | Gothic Pixel UI — pełny arkusz oraz osobne ramki, narożniki i paski do menu, kart postaci i HUD-u. |
| [Interfejs horror](ui/horror/) | Free Horror UI — pojedynczy arkusz PNG do wycinania elementów. |
| [Ikony sterowania](ui/controls/) | Kenney Input Prompts 1.5 — symbole klawiatury i myszy do podpowiedzi i ustawień sterowania. |
| [Efekty ognia](effects/fireball/) | Archiwum źródłowe, arkusz PNG i podgląd GIF. Pliki przygotowane dla gry znajdują się w [prototype/art](../../prototype/art/). |
| [Średniowieczne wyposażenie](weapons/) | Low Poly Medieval Starter w kilku formatach, m.in. GLB, FBX i Blender. |
| [Tekstury lochu](textures/) | Archiwum dungeon_pack. |
| [Tiny Dungeon](items/) | Paczka Kenney Tiny Dungeon. |
| [Szkielet](enemies/skeleton/) | FREE Skeleton Pack autorstwa Phewcumber. Arkusze sprite’ów PNG z animacjami bezczynności, chodu, biegu, ataku i otrzymywania obrażeń. |
| [Smart UI](ui/smart/) | Humble Gift – Smart UI. Dodatkowy zestaw do opracowania ekranów interfejsu. |


## Pliki gotowe do pracy w Godot

- [Modele graczy](../../prototype/art/characters/people/) — 18 scen GLB oraz palety kolorów. Modele mają szkielety bez klipów ruchu.
- [Szkielet](../../prototype/art/enemies/skeleton/) — klatki animacji na arkuszach PNG, pogrupowane według ruchu i wyposażenia. Do wyświetlenia na mapie nadaje się AnimatedSprite3D.
- [Interfejs](../../prototype/art/ui/) — gotyckie elementy, arkusz horror oraz klawisze i ikony myszy używane w sterowaniu gry.
- Smart UI — arkusz i dołączoną licencję przygotowuje się lokalnie. Folder `art/ui/smart_local/` jest pomijany przez Git.

Aby odtworzyć wybór plików z oryginalnych paczek, uruchom z katalogu repozytorium `python tools/prepare_art.py` (Windows: `py tools/prepare_art.py`), a następnie otwórz `prototype/project.godot`. Gotowe zasoby można obejrzeć w panelu FileSystem pod `res://art/`. Paczki rycerza, alternatywne formaty wyposażenia i projekt referencyjny pozostają w archiwach źródłowych.
