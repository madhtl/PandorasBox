:- dynamic player_position/2.
:- dynamic player_inventory/1.
:- dynamic item_at/3.
:- dynamic trapped_in_bunker/0.
:- dynamic dug_hole/2.

% Mapping pixeli na poszczególne obszary - snippet output-u z kodu pythona.
location(0, 0, deep_water).
location(1, 0, deep_water).
location(2, 0, deep_water).
location(3, 0, deep_water).
location(4, 0, deep_water).
location(2, 3, deep_water).
location(3, 3, forest).
location(4, 3, meadow).
location(5, 3, magnetic_field).
location(6, 3, magnetic_field).
location(7, 3, forest).
location(8, 3, rocks).
location(5, 5, bunker).

% Przykładowo rozłożone przedmioty na mapie
item_at(3, 3, toporek).
item_at(4, 3, sznur).
item_at(5, 3, akwalung).
item_at(6, 3, kompas).
item_at(2, 3, shovel).

% Inicjalizacja gracza
init_player :-
    retractall(player_position(_, _)),
    retractall(player_inventory(_)),
    retractall(trapped_in_bunker),
    retractall(dug_hole(_, _)),
    assertz(player_position(0, 0)),
    assertz(player_inventory([])).

% Kierunki i ich przesunięcia
direction(north, 0, -1).
direction(south, 0, 1).
direction(west, -1, 0).
direction(east, 1, 0).

% Tereny zablokowane dla ruchu
blocked(mine).

% przykładowe blokowania- sam borkowski nie pamięta jak działają
blocked_transition(forest, desert).
blocked_transition(desert, forest).

% Sprawdzenie, czy ruch z (X1,Y1) do (X2,Y2) jest zablokowany
is_blocked_move(X1, Y1, X2, Y2) :-
    location(X1, Y1, Terrain1),
    location(X2, Y2, Terrain2),
    (blocked(Terrain2); blocked_transition(Terrain1, Terrain2)).

% Komenda ruchu "wejść"
move(wejść, Dir) :-
    move_in_direction(Dir).

% Dla lądu
move(Dir) :-
    direction(Dir, _, _),
    player_position(X,Y),
    location(X,Y, Terrain),
    \+ member(Terrain, [shallow_water, deep_water]),
    move_in_direction(Dir).

% Dla wody
move(PŁYNĄĆ(Dir)) :-
    direction(Dir, _, _),
    player_position(X,Y),
    location(X,Y, Terrain),
    member(Terrain, [shallow_water, deep_water]),
    move_in_direction(Dir).

% Ruch uwzględniający anomalię magnetyczną
move_in_direction(Dir) :-
    player_position(X,Y),
    location(X,Y, magnetic_field),
    !,
    random_move_from(X, Y).

% Ruch z uwzględnieniem blokad i lasu (Forest randomness)
move_in_direction(Dir) :-
    direction(Dir, DX, DY),
    player_position(X,Y),
    NX is X + DX,
    NY is Y + DY,
    (location(NX, NY, Terrain) ->
        (\+ is_blocked_move(X,Y,NX,NY), handle_forest_movement(NX, NY, Terrain))
    ;
        write('Nie możesz się tam udać. Koniec mapy lub teren nieznany.'), nl, fail).

% jeśli jest izolowany w lesie -> losowy ruch
handle_forest_movement(X, Y, forest) :-
    isolated_forest(X, Y),
    !,
    random_move_from(X, Y).

handle_forest_movement(X, Y, _Terrain) :-
    retract(player_position(_, _)),
    assertz(player_position(X, Y)).

% czy las sąsiaduje tylko z lasem
isolated_forest(X, Y) :-
    forall((direction(_, DX, DY), NX is X + DX, NY is Y + DY, location(NX, NY, NeighborTerrain)), NeighborTerrain = forest).

% Losowy ruch z aktualnej pozycji
random_move_from(X, Y) :-
    findall((NX, NY), (direction(_, DX, DY), NX is X + DX, NY is Y + DY, location(NX, NY, Terrain), \+ blocked(Terrain)), ValidMoves),
    random_member((RX, RY), ValidMoves),
    retract(player_position(_, _)),
    assertz(player_position(RX, RY)).

% Limit ekwipunku
inventory_limit(4).

% Podnoszenie przedmiotu 
take_item :-
    player_position(X,Y),
    take_item(X,Y).

take_item(X, Y) :-
    item_at(X, Y, Item),
    player_inventory(Inv),
    length(Inv, Len),
    inventory_limit(Limit),
    Len < Limit,
    \+ member(Item, Inv),
    retract(player_inventory(Inv)),
    assertz(player_inventory([Item|Inv])),
    retract(item_at(X, Y, Item)).

take_item(X, Y) :-
    \+ item_at(X, Y, _),
    write('Brak przedmiotu do podniesienia na tym polu.'), nl.

take_item(_, _) :-
    player_inventory(Inv),
    length(Inv, Len),
    inventory_limit(Limit),
    Len >= Limit,
    write('Twój ekwipunek jest pełny!'), nl,
    fail.

% Wyświetlanie ekwipunku
show_inventory :-
    player_inventory(Inventory),
    (Inventory = [] ->
        writeln("Twój ekwipunek jest pusty.")
    ;
        writeln("Masz w ekwipunku:"),
        forall(member(Item, Inventory), format("- ~w~n", [Item]))).

% Rozejrzyj się dookoła (teren aktualny + sąsiednie pola)
look_around :-
    player_position(X, Y),
    location(X, Y, Terrain),
    format("Jesteś na pozycji (~w, ~w). Teren: ~w.~n", [X, Y, Terrain]),
    findall(Dir-TerrainN, (direction(Dir, DX, DY), NX is X + DX, NY is Y + DY, location(NX, NY, TerrainN)), Neighbors),
    writeln("Sąsiednie pola:"),
    forall(member(Direction-Ter, Neighbors), format(" - ~w: ~w~n", [Direction, Ter])).

% Ruch do bunkra -> zmienia stan na uwięziony i wyświetla komunikat
move_in_direction(Dir) :-
    direction(Dir, DX, DY),
    player_position(X, Y),
    NX is X + DX,
    NY is Y + DY,
    location(NX, NY, Terrain),
    ( Terrain = bunker ->
        retract(player_position(_, _)),
        assert(player_position(NX, NY)),
        assert(trapped_in_bunker),
        write('"Porzuciecie nadzieje, wy ktorzy tu wchodzicie."'), nl,
        write('Musisz zrestartowac gre, nie da sie wyjsc!'), nl,
        fail
    ;
        \+ trapped_in_bunker,
        \+ blocked(Terrain),
        retract(player_position(_, _)),
        assert(player_position(NX, NY)),
        format('Moved to ~w-~w~n', [NX, NY])
    ).

% Jeśli gracz jest uwięziony i próbuje się ruszyć -> odmawiamy ruchu
move_in_direction(_) :-
    trapped_in_bunker,
    write('Drzwi bunkra zatrzasnely sie. Nie mozesz wyjsc. Musisz zrestartowac gre.'), nl,
    fail.

% usuwa stan uwięzienia i ustawia pozycję startową bo RESTART
restart_game :-
    retractall(player_position(_, _)),
    retractall(player_inventory(_)),
    retractall(trapped_in_bunker),
    assert(player_position(0, 0)),
    assert(player_inventory([])),
    write('Jestes z powrotem na polu startowym.'), nl.

% Użycie łopaty
use_item(shovel) :-
    player_inventory(Inv),
    member(shovel, Inv),
    player_position(X, Y),
    \+ dug_hole(X, Y),
    assertz(dug_hole(X, Y)),
    write('Wykopałeś dziurę w ziemi.'), nl.

use_item(shovel) :-
    dug_hole(X, Y),
    player_position(X, Y),
    write('Tutaj już wcześniej wykopano dziurę.'), nl.

use_item(Item) :-
    player_inventory(Inv),
    \+ member(Item, Inv),
    format('Nie masz przedmiotu: ~w~n', [Item]).
