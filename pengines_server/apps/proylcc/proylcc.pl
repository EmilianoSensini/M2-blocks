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

randomBlockRangeLimits(MaxGridNumber, MinLimitRange, MaxLimitRange) :-
	getMaxLimitRange(MaxGridNumber, MaxLimitRange),
	getMinLimitRange(MaxLimitRange, MinLimitRange).

getMaxLimitRange(MaxGridNumber, MaxLimitRange) :- MaxLimitRange is MaxGridNumber // 16.
getMinLimitRange(MaxLimitRange, MinLimitRange) :- MinLimitRange is MaxLimitRange // 32.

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

% getAvailablePos(+Grid, +CurrentPos, +NumOfColumns, -AvailablePos)

% Caso 1: se pasa una posicion que es valida y esta vacia
getAvailablePos(Grid, CurrentPos, _, AvailablePos) :-
	nth0(CurrentPos, Grid, CurrentBlock),
	CurrentBlock == '-',
	AvailablePos is CurrentPos, !.

% Caso 2: se pasa una posicion que esta ocupada por otro bloque
getAvailablePos(Grid, CurrentPos, NumOfColumns, AvailablePos) :-
	NextPosInColumn is CurrentPos + NumOfColumns,
	NextPosInColumn =< 34,
	getAvailablePos(Grid, NextPosInColumn, NumOfColumns, AvailablePos).

% Caso 3: se pasa una posicion que es invalida(se sale de la grilla)
getAvailablePos(_, CurrentPos, _, AvailablePos) :-
	CurrentPos > 35,
	AvailablePos is -1, !.

addBlockToColumn(Grid, Column, NumOfColumns, Block, NewGrid) :-
	getAvailablePos(Grid, Column, NumOfColumns, AvailablePos),
	AvailablePos >= 0,
	insertBlockInGrid(Grid, AvailablePos, Block, NewGrid).

insertBlockInGrid(Grid, Position, NewElement, NewGrid) :-
  length(Left, Position),
  append(Left, [_|Right], Grid),
  append(Left, [NewElement|Right], NewGrid).


shoot(Block, Column, Grid, NumOfColumns, Effects) :-
	addBlockToColumn(Grid, Column, NumOfColumns, Block, NewGrid),
	newEffects(NewGrid,RestEffects),
	Effects = [effect(NewGrid, [newBlock(Block)])|RestEffects].
	%Effects([effect([Grid],[NewBlock]])

newEffects(Grid,Effects):-
	(unifyVertically(Grid,0,5,NewGrid),
	include(number, Grid, GridNumbers),
	include(number, NewGrid, NewGridNumbers),
	maxNumber(GridNumbers, ActualMax),
	maxNumber(NewGridNumbers, NewMax),
	maximo(ActualMax, NewMax, Max),
	NewBlock = [newBlock(Max)],
	Effects = [effect(NewGrid, [NewBlock])]);
	(Effects=[effect(Grid, [])]).
/*
effect([[Effects]|[NewBlock]]) :-
	applyEffectVertically(Grid, Effects, 0),
	maxNumber(Grid, ActualMax),
	maxNumber(Effects, NewMax),
	maximo(ActualMax, NewMax, Max),
	NewBlock is [newBlock(Max)].*/

maximo(X, Y, Max) :-
    X >= Y, 
    Max is X.

maximo(X, Y, Max) :-
    X < Y, 
    Max is Y.

applyEffectVertically(Grid, CurrentPos, NewGrid) :- 
	CurrentPos=<29,
	repeatUntilNoUnificationInPos(Grid, CurrentPos, PreliminarGrid),
	NextPos is CurrentPos + 1,
	applyEffectVertically(PreliminarGrid, NextPos, NewGrid).

repeatUntilNoUnificationInPos(Grid, Pos, NewGrid) :-
    NewPos is Pos + 5,
	unifyVertically(Grid, Pos, NewPos, TempGrid), !,
    repeatUntilNoUnificationInPos(TempGrid, Pos, NewGrid).

repeatUntilNoUnificationInPos(Grid, _, Grid).  % No se puede unificar más

unifyVertically(Grid, Pos1, Pos2, NewGrid) :-
	nth0(Pos1, Grid, Block1),
	nth0(Pos2, Grid, Block2),
	Block1 \= '-',
	Block1 == Block2,
	NewValue is Block1*2,
	insertBlockInGrid(Grid, Pos1, NewValue, PreliminarGrid),
	removeblockInGrid(PreliminarGrid, Pos2, NewGrid).

removeblockInGrid(Grid, Position, NewGrid) :-
  Position =<29,
  NewPosition is Position + 5,
  nth0(NewPosition, Grid, Block),
  insertBlockInGrid(Grid, Position, Block, PreliminarGrid),
  removeblockInGrid(PreliminarGrid, NewPosition, NewGrid).

removeblockInGrid(Grid, Position, NewGrid) :-
  Position>29,
  length(Left, Position),
  append(Left, [_|Right], Grid),
  append(Left, ['-'|Right], NewGrid).
	
	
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