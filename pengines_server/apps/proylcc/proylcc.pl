:- module(proylcc, 
	[  
		randomBlock/2,
		shoot/5	
	]).

/**
 * maxNumber(+NumbersList, -MaxNumber)
 * 
 * Predicado que devuelve el mayor elemento presente en una lista
 */

/*

TODO: HAY ADVERTENCIAS
NO LLEGUE A REVISARLAS
*/

maxNumber([H | T], MaxNumber) :- findMaxNumber(T, H, MaxNumber).
%findMaxNumber(+List, +Current, -Max).
findMaxNumber([], Max, Max).
findMaxNumber([H | T], Current, Max) :-
    H > Current,
    findMaxNumber(T, H, Max).
findMaxNumber([H | T], Current, Max) :-
    H =< Current,
    findMaxNumber(T, Current, Max).
/**
 * randomBlock(+MaxGridNumber, -MinRange, -MaxRange)
 */
randomBlockRangeLimits(MaxGridNumber, 2, 4) :- member(MaxGridNumber, [2,4,8]), !.

randomBlockRangeLimits(16, 2, 8) :- !.
randomBlockRangeLimits(32, 2, 16) :- !.
randomBlockRangeLimits(64, 2, 32) :- !.

randomBlockRangeLimits(MaxGridNumber, 2, 64) :- member(MaxGridNumber, [128, 256, 512]), !.

randomBlockRangeLimits(1024, 4, 128) :- !.
randomBlockRangeLimits(2048, 8, 256) :- !.

randomBlockRangeLimits(MaxGridNumber, 16, 512) :- member(MaxGridNumber, [4096, 8192]), !.

getMaxLimitRange(MaxGridNumber, MaxRange) :- MaxRange is MaxGridNumber // 16.
getMinLimitRange(MaxRange, MinRange) :- MinRange is MaxRange // 32.

randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange) :-
	getMaxLimitRange(MaxGridNumber, MaxRange),
	getMinLimitRange(MaxRange, MinRange).

genareteRandomBlocksList(Start, End, []) :- Start > End, !.
genareteRandomBlocksList(Start, End, [Start | Rest]) :-
	Next is Start * 2,
	genareteRandomBlocksList(Next, End, Rest).

/**
 * randomBlock(+Grid, -Block)
 */
% Caso 1: no hay números en el grid => se retorna 2
randomBlock(Grid, 2) :-
    include(number, Grid, GridNumbers),
    GridNumbers == [], !.

% Caso 2: hay números en el grid => se retorna random entre min y max
randomBlock(Grid, Block) :-
    include(number, Grid, GridNumbers),
    maxNumber(GridNumbers, MaxGridNumber),
    randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange),
    genareteRandomBlocksList(MinRange, MaxRange, PosibleBlocksList),
    random_member(Block,PosibleBlocksList).


/**
 * shoot(+Block, +Column, +Grid, +NumOfColumns, -Effects) 
 * RGrids es la lista de grillas representando el efecto, en etapas, de combinar las celdas del camino Path
 * en la grilla Grid, con número de columnas NumOfColumns. El número 0 representa que la celda está vacía. 
 */

getAvailablePos(_, Column, _, AvailablePos) :-
	Column > 35,
	AvailablePos is -1, !.

getAvailablePos(Grid, Column, _, AvailablePos) :-
	nth0(Column, Grid, CurrentBlock),
	CurrentBlock == '-',
	AvailablePos is Column, !.

getAvailablePos(Grid, Column, NumOfColumns, AvailablePos) :-
	NextPosInColumn is Column + NumOfColumns,
	NextPosInColumn =< 35,
	getAvailablePos(Grid, NextPosInColumn, NumOfColumns, AvailablePos).

insertBlockInGrid(Grid, Position, NewElement, NewGrid) :-
  length(Left, Position),
  append(Left, [_|Right], Grid),
  append(Left, [NewElement|Right], NewGrid).

addBlockToColumn(Grid, Column, NumOfColumns, Block, NewGrid) :-
	getAvailablePos(Grid, Column, NumOfColumns, AvailablePos),
	AvailablePos >= 0,
	insertBlockInGrid(Grid, AvailablePos, Block, NewGrid).

shoot(Block, Column, Grid, NumOfColumns, Effects) :-
	addBlockToColumn(Grid, Column, NumOfColumns, Block, NewGrid),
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

extractColumn(Grid, ColIndex, Column) :-
    extractColumn(Grid, ColIndex, 0, Column).

extractColumn(Grid,ColIndex, 6, [Value]):- %Llegar a ultima elemento de la columna
	Pos is 6 * 5 + ColIndex,
	nth0(Pos, Grid, Value).

extractColumn(Grid, ColIndex, RowIndex, [Value|Rest]) :-
    Pos is RowIndex * 5 + ColIndex,
    nth0(Pos, Grid, Value), %TODO: Checkear que no realemnte devuleva le valor en la posición
    NextRow is RowIndex + 1,
    extractColumn(Grid, ColIndex, NextRow, Rest).


