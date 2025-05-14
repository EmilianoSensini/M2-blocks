:- module(proylcc, 
  [  
    randomBlock/2,
    shoot/5
  ]
).

/**
 * Module: proylcc
 * 
 * This module models the interaction with a tile-based grid for a number-combining puzzle game. 
 * It includes predicates for generating random blocks based on the current grid state, and simulating 
 * the effect of shooting a block into a column of the grid.
 */

% ------------------------------------------------------------------------------
% maxNumber(+NumbersList:list(number), -MaxNumber:number)
% 
% Returns the maximum number in a non-empty list.
% ------------------------------------------------------------------------------
maxNumber([H | T], MaxNumber) :- findMaxNumber(T, H, MaxNumber).

% ------------------------------------------------------------------------------
% findMaxNumber(+List:list(number), +Current:number, -Max:number)
%
% Helper predicate for maxNumber/2. Traverses the list maintaining the current maximum.
% ------------------------------------------------------------------------------
findMaxNumber([], Max, Max).
findMaxNumber([H | T], Current, Max) :-
    H > Current,
    findMaxNumber(T, H, Max).
findMaxNumber([H | T], Current, Max) :-
    H =< Current,
    findMaxNumber(T, Current, Max).

% ------------------------------------------------------------------------------
% randomBlockRangeLimits(+MaxGridNumber:number, -MinRange:number, -MaxRange:number)
%
% Given the maximum number in the grid, returns the valid range of random blocks to generate.
% ------------------------------------------------------------------------------
randomBlockRangeLimits(MaxGridNumber, 2, 4) :- member(MaxGridNumber, [2, 4, 8]), !.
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

% ------------------------------------------------------------------------------
% getMaxLimitRange(+MaxGridNumber:number, -MaxLimitRange:number)
% ------------------------------------------------------------------------------
getMaxLimitRange(MaxGridNumber, MaxLimitRange) :- MaxLimitRange is MaxGridNumber // 16.

% ------------------------------------------------------------------------------
% getMinLimitRange(+MaxLimitRange:number, -MinLimitRange:number)
% ------------------------------------------------------------------------------
getMinLimitRange(MaxLimitRange, MinLimitRange) :- MinLimitRange is MaxLimitRange // 32.

% ------------------------------------------------------------------------------
% generateRandomBlocksList(+Start:number, +End:number, -List:list(number))
%
% Generates a list of powers of two between Start and End.
% ------------------------------------------------------------------------------
generateRandomBlocksList(Start, End, []) :- Start > End, !.
generateRandomBlocksList(Start, End, [Start | Rest]) :-
  Next is Start * 2,
  generateRandomBlocksList(Next, End, Rest).

% ------------------------------------------------------------------------------
% randomBlock(+Grid:list(any), -Block:number)
%
% Generates a new block to be inserted into the grid, based on the maximum
% value currently present. If the grid is empty, returns 2.
% ------------------------------------------------------------------------------
randomBlock(Grid, 2) :-
  include(number, Grid, GridNumbers),
  GridNumbers == [], !.

randomBlock(Grid, Block) :-
  include(number, Grid, GridNumbers),
  maxNumber(GridNumbers, MaxGridNumber),
  randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange),
  generateRandomBlocksList(MinRange, MaxRange, PossibleBlocks),
  random_member(Block, PossibleBlocks).

% ------------------------------------------------------------------------------
% shoot(+Block:number, +Column:integer, +Grid:list(any), +NumOfColumns:integer, -Effects:list)
%
% Simulates inserting a block into the grid. Effects is a list describing the
% result after insertion and any merges. If a match is made, blocks are removed
% and a new one is added above.
% ------------------------------------------------------------------------------
shoot(Block, Column, Grid, NumOfColumns, Effects) :-
  addBlockToColumn(Grid, Column, NumOfColumns, Block, InsertPos, NewGrid),
  ( checkCollision(InsertPos, Block, NewGrid, NumOfColumns, ColssionEffects) ->
      ( 
        Effects = [effect(NewGrid, [])|ColssionEffects]
      )
  ; % else
      (
        Effects = [effect(NewGrid, [])]
      )
  ).
  

checkCollision(InsertPos, Block, Grid, NumOfColumns, Effects):-
  sameBlockConected(InsertPos, Grid, NumOfColumns, Block, ConnectedPositions),
  length(ConnectedPositions, Length),
  Length > 1,
  calculatePoints(ConnectedPositions, Block, PreliminarPoints),
  clearConnectedPositions(Grid, ConnectedPositions, NewGrid),
  applyGravitySurrounding(NewGrid, NumOfColumns, ConnectedPositions, FinalPos, AfterGravityGrid),
  insertBlockInGrid(AfterGravityGrid, FinalPos, PreliminarPoints, PreliminarFinalGrid),
  effectPayload(Block, Grid, PayloadFirstEffect),
  (checkCollision(FinalPos, PreliminarPoints, PreliminarFinalGrid, NumOfColumns, AfterCollisionEffects)->
    (
    append([effect(PreliminarFinalGrid, PayloadFirstEffect)], AfterCollisionEffects, Effects)
    )
  ;% else
    (
      Effects = [effect(PreliminarFinalGrid, PayloadFirstEffect)]
    )
  ).

applyGravitySurrounding(Grid, NumOfColumns, [InsertPos|Neighbors], FinalPos, NewGrid):-
  %obtengo solo los vecinos, sin incluir el mismo bloque
  bringDownColumns(Grid, NumOfColumns, Neighbors, NewGrid),
  getNewPosition(NewGrid, NumOfColumns,InsertPos, FinalPos).

bringDownColumns(Grid, _, [], Grid).
bringDownColumns(Grid, NumOfColumns, [First|Rest], NewGrid):-
  bringDownColumnInPosition(Grid, NumOfColumns, First, NewGrid1),
  bringDownColumns(NewGrid1, NumOfColumns, Rest, NewGrid).

bringDownColumnInPosition(Grid, NumOfColumns, Pos, NewGrid) :-
  Pos =< NumOfColumns*6-1,            % hasta la penúltima fila
  LowPos is Pos + NumOfColumns,
  nth0(LowPos, Grid, LowBlock),
  insertBlockInGrid(Grid, Pos, LowBlock, Temp1),
  insertBlockInGrid(Temp1, LowPos, '-', Temp2),
  bringDownColumnInPosition(Temp2, NumOfColumns, LowPos, NewGrid).
bringDownColumnInPosition(Grid, NumOfColumns, Pos, Grid) :-
  Pos > NumOfColumns*6-1.             % base: ya en última fila, no cambia

%Si estoy en la primera fila enotnces inserto en la que misma, no pudo haber pasado que se haya elminado el bloque de arriba.
getNewPosition(_, NumOfColumns, Position, NewPosition):-
  Position<NumOfColumns,
  NewPosition = Position.
getNewPosition(Grid, NumOfColumns, Position, NewPosition):-
  Position>=NumOfColumns,
  UpPosition is Position - NumOfColumns,
  (nth0(UpPosition, Grid, '-'))->
    (
      %Se elmino el bloque de arriba entonces tengo que inserteralo arriba.
      NewPosition = UpPosition
    )
  ;
    (
      %No se elimino el bloque de arriba entonces inserto en la misma posicion.
      NewPosition = Position
    ).
 
% ------------------------------------------------------------------------------
% effectPayload(+Block, +OriginalGrid, -Payload)

% Returns [newBlock(Block)] if Block was not already in the grid; otherwise [].
% ------------------------------------------------------------------------------
effectPayload(Block, Grid, []) :-
  member(Block, Grid), !.
effectPayload(Block, _, [newBlock(Block)]).

% ------------------------------------------------------------------------------
% addBlockToColumn(+Grid, +Column, +NumOfColumns, +Block, -AvailablePos, -NewGrid)
% ------------------------------------------------------------------------------
addBlockToColumn(Grid, Column, NumOfColumns, Block, AvailablePos, NewGrid) :-
  getAvailablePos(Grid, Column, NumOfColumns, AvailablePos),
  AvailablePos >= 0,
  insertBlockInGrid(Grid, AvailablePos, Block, NewGrid).

% ------------------------------------------------------------------------------
% getAvailablePos(+Grid:list, +CurrentPos:integer, +NumOfColumns:integer, -AvailablePos:integer)
%
% Returns the next available empty position in the column.
% ------------------------------------------------------------------------------
getAvailablePos(Grid, CurrentPos, _, AvailablePos) :-
  nth0(CurrentPos, Grid, CurrentBlock),
  CurrentBlock == '-',
  AvailablePos is CurrentPos, !.

getAvailablePos(Grid, CurrentPos, NumOfColumns, AvailablePos) :-
  NextPos is CurrentPos + NumOfColumns,
  NextPos =< 34,
  getAvailablePos(Grid, NextPos, NumOfColumns, AvailablePos).

getAvailablePos(_, CurrentPos, _, -1) :-
  CurrentPos > 35, !.

% ------------------------------------------------------------------------------
% insertBlockInGrid(+Grid:list, +Position:integer, +NewElement:any, -NewGrid:list)
%
% Inserts NewElement at Position in Grid.
% ------------------------------------------------------------------------------
insertBlockInGrid(Grid, Position, NewElement, NewGrid) :-
  length(Left, Position),
  append(Left, [_|Right], Grid),
  append(Left, [NewElement|Right], NewGrid).

% ------------------------------------------------------------------------------
% moveUp(+Grid, +NumOfColumns, +PrevPos, -FinalPos)
%
% Finds the next available upper cell in the same column.
% ------------------------------------------------------------------------------
moveUp(Grid, NumOfColumns, PrevPos, FinalPos) :-
  Up is PrevPos - NumOfColumns,
  Up >= 0,
  nth0(Up, Grid, V),
  V == '-',
  moveUp(Grid, NumOfColumns, Up, FinalPos), !.

moveUp(_, _, LastFree, LastFree).

% ------------------------------------------------------------------------------
% calculatePoints(+Connected:list(integer), +Block:number, -Points:number)
% ------------------------------------------------------------------------------
calculatePoints([_], Block, Block).
calculatePoints(Connected, Block, Points) :-
  length(Connected, N),
  Exp is N - 1,
  Points is Block * (2 ** Exp).

% ------------------------------------------------------------------------------
% clearConnectedPositions(+Grid:list, +Positions:list(integer), -NewGrid:list)
% ------------------------------------------------------------------------------
clearConnectedPositions(Grid, [], Grid).
clearConnectedPositions(Grid, [Head|Tail], FinalGrid) :-
  insertBlockInGrid(Grid, Head, '-', TempGrid),
  clearConnectedPositions(TempGrid, Tail, FinalGrid).

% ------------------------------------------------------------------------------
% adjacentPosition(+Position:int, +NumOfColumns:int, -Adjacent:int)
% ------------------------------------------------------------------------------
adjacentPosition(Position, NumOfColumns, Up) :-
  Up is Position - NumOfColumns,
  Up >= 0.
adjacentPosition(Position, NumOfColumns, Down) :-
  Down is Position + NumOfColumns,
  Down < 35.
adjacentPosition(Position, NumOfColumns, Left) :-
  Position mod NumOfColumns =\= 0,
  Left is Position - 1.
adjacentPosition(Position, NumOfColumns, Right) :-
  (Position + 1) mod NumOfColumns =\= 0,
  Right is Position + 1.

% ------------------------------------------------------------------------------

%findAdjacentSameBlock(+Pos:int, +Grid:list, +NumCols:int, +Block:number, -Connected:list)
findAdjacentSameBlock(Pos, Grid, NumCols, Block, SameNeighbors) :-
  findall(AdjPos, (
    adjacentPosition(Pos, NumCols, AdjPos),
    nth0(AdjPos, Grid, Value),
    number(Value),
    Value == Block
  ), SameNeighbors).

sameBlockConected(Pos, Grid, NumCols, Block, Connected) :-
  findall(AdjPos, (
    adjacentPosition(Pos, NumCols, AdjPos),
    nth0(AdjPos, Grid, Value),
    number(Value),
    Value == Block
  ), Neighbors),
  Connected = [Pos | Neighbors].
