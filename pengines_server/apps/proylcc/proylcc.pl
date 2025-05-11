:- module(proylcc, 
	[  
		randomBlock/2,
		shoot/5	
	]).

get_max_range(MaxGridNumber, MaxRange) :- MaxRange is MaxGridNumber // 16.
get_min_range(MaxRange, MinRange) :- MinRange is MaxRange // 32.

random_block_range(MaxGridNumber, 2, 4) :- member(MaxGridNumber, [2,4,8]), !.

random_block_range(16, 2, 8) :- !.
random_block_range(32, 2, 16) :- !.
random_block_range(64, 2, 32) :- !.

random_block_range(MaxGridNumber, 2, 64) :- member(MaxGridNumber, [128, 256, 512]), !.

random_block_range(1024, 4, 128) :- !.
random_block_range(2048, 8, 256) :- !.

random_block_range(MaxGridNumber, 16, 512) :- member(MaxGridNumber, [4096, 8192]), !.

random_block_range(MaxGridNumber, MinRange, MaxRange) :-
	get_max_range(MaxGridNumber, MaxRange),
	get_min_range(MaxRange, MinRange).


/**
 * randomBlock(+Grid, -Block)
 */

/**
 * max_number(+NumbersList, -ListMaxNumber)
 * 
 * Predicado que devuelve el mayor elemento presente en una lista
 */

max_number([H | T], ListMaxNumber) :- max_number_rec(T, H, ListMaxNumber).

max_number_rec([], Max, Max).
max_number_rec([H | T], Current, Max) :-
    H > Current,
    max_number_rec(T, H, Max).
max_number_rec([H | T], Current, Max) :-
    H =< Current,
    max_number_rec(T, Current, Max).

% Caso 1: no hay números en el grid => se retorna 2
randomBlock(Grid, 2) :-
    include(number, Grid, GridNumbers),
    GridNumbers == [], !.

% Caso 2: hay números en el grid => se retorna random entre min y max
randomBlock(Grid, Block) :-
    include(number, Grid, GridNumbers),
    max_number(GridNumbers, MaxGridNumber),
    random_block_range(MaxGridNumber, MinRange, MaxRange),
    random_between(MinRange, MaxRange, PreFinalRandom),
    % Asegura que el número sea par
    Block is PreFinalRandom - mod(PreFinalRandom, 2).


/**
 * shoot(+Block, +Column, +Grid, +NumOfColumns, -Effects) 
 * RGrids es la lista de grillas representando el efecto, en etapas, de combinar las celdas del camino Path
 * en la grilla Grid, con número de columnas NumOfColumns. El número 0 representa que la celda está vacía. 
 */

get_available_pos(_, Column, _, AvailablePos) :-
	Column > 35,
	AvailablePos is -1, !.

get_available_pos(Grid, Column, _, AvailablePos) :-
	nth0(Column, Grid, CurrentBlock),
	CurrentBlock == '-',
	AvailablePos is Column, !.

get_available_pos(Grid, Column, NumOfColumns, AvailablePos) :-
	NextPosInColumn is Column + NumOfColumns,
	NextPosInColumn =< 35,
	get_available_pos(Grid, NextPosInColumn, NumOfColumns, AvailablePos).

insert_block_in_grid(Grid, Position, NewElement, NewGrid) :-
  length(Left, Position),
  append(Left, [_|Right], Grid),
  append(Left, [NewElement|Right], NewGrid).

add_block_to_column(Grid, Column, NumOfColumns, Block, NewGrid) :-
	get_available_pos(Grid, Column, NumOfColumns, AvailablePos),
	AvailablePos >= 0,
	insert_block_in_grid(Grid, AvailablePos, Block, NewGrid).

shoot(Block, Column, Grid, NumOfColumns, Effects) :-
	add_block_to_column(Grid, Column, NumOfColumns, Block, NewGrid),
	Effects = [effect(NewGrid, [newBlock(Block)])].

/* 
shoot(2, 1, 
	[
		4,2,8,64,32,
		2,-,-,4,16,
		-,-,-,-,2,
		-,-,-,-,16,
		-,-,-,-,2,
		-,-,-,-,-,
		-,-,-,-,-
	], 5,
	[
		effect([
			4,2,8,64,32,
			2,-,-,4,16,
			2,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], []),
		effect([
			4,2,8,64,32,
			4,-,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(4)]),
		effect([
			8,2,8,64,32,
			-,-,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(8)])
	]
).

shoot(2, 2, 
	[
		4,2,8,64,32,
		2,-,-,4,16,
		-,-,-,-,2,
		-,-,-,-,16,
		-,-,-,-,2,
		-,-,-,-,-,
		-,-,-,-,-
	], 5,
	[
		effect([
			4,2,8,64,32,
			2,2,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], []),
		effect([
			4,-,8,64,32,
			-,8,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(8)]),
		effect([
			4,8,8,64,32,
			-,-,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], []),
		effect([
			4,16,-,64,32,
			-,-,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(16)])
	]
).

shoot(2, 3, 
	[
		4,2,8,64,32,
		2,-,-,4,16,
		-,-,-,-,2,
		-,-,-,-,16,
		-,-,-,-,2,
		-,-,-,-,-,
		-,-,-,-,-
	], 5,
	[
		effect([
			4,2,8,64,32,
			2,-,2,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], [])
	]
).

shoot(2, 4, 
	[
		4,2,8,64,32,
		2,-,-,4,16,
		-,-,-,-,2,
		-,-,-,-,16,
		-,-,-,-,2,
		-,-,-,-,-,
		-,-,-,-,-
	], 5,
	[
		effect([
			4,2,8,64,32,
			2,-,-,4,16,
			-,-,-,2,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], []),
		effect([
			4,2,8,64,32,
			2,-,-,4,16,
			-,-,-,4,-,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(4)]),
		effect([
			4,2,8,64,32,
			2,-,-,4,16,
			-,-,-,4,16,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-
		], []),
		effect([
			4,2,8,64,32,
			2,-,-,8,32,
			-,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(8), newBlock(32)]),
		effect([
			4,2,8,64,64,
			2,-,-,8,2,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(64)]),		
		effect([
			4,2,8,-,128,
			2,-,-,8,2,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-
		], []),			
		effect([
			4,2,8,8,128,
			2,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(128)]),			
		effect([
			4,2,-,16,128,
			2,-,-,-,2,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(16)])
	]
).

shoot(2, 5, 
	[
		4,2,8,64,32,
		2,-,-,4,16,
		-,-,-,-,2,
		-,-,-,-,16,
		-,-,-,-,2,
		-,-,-,-,-,
		-,-,-,-,-
	], 5,
	[
		effect([
			4,2,8,64,32,
			2,-,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,2,
			-,-,-,-,2,
			-,-,-,-,-
		], []),
		effect([
			4,2,8,64,32,
			2,-,-,4,16,
			-,-,-,-,2,
			-,-,-,-,16,
			-,-,-,-,4,
			-,-,-,-,-,
			-,-,-,-,-
		], [newBlock(4)])
	]
). */

%Chequear porque no esta funcionando

extract_column(Grid, ColIndex, Column) :-
    extract_column(Grid, ColIndex, 0, Column).

extract_column(Grid,ColIndex, 6, [Value]):- %Llegar a ultima elemento de la columna
	Pos is 6 * 5 + ColIndex,
	nth0(Pos, Grid, Value).

extract_column(Grid, ColIndex, RowIndex, [Value|Rest]) :-
    Pos is RowIndex * 5 + ColIndex,
    nth0(Pos, Grid, Value), %TODO: Checkear que no realemnte devuleva le valor en la posición
    NextRow is RowIndex + 1,
    extract_column(Grid, ColIndex, NextRow, Rest).


