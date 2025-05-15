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
  ( checkCollision(NewGrid, NumOfColumns,InsertPos, Block, CollisionEffects) ->
      ( 
        Effects = [effect(NewGrid, [])|CollisionEffects]
      )
  ; % else
      (
        Effects = [effect(NewGrid, [])]
      )
  ).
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
% checkCollision(+Grid, +NumOfColumns, +InsertPos, +Block, -Effects)
%
% Checks for collisions after inserting a block. If a collision is found, it clears
% the connected blocks and applies gravity to the grid. The effects of the operation
% are returned in Effects.
%------------------------------------------------------------------------------
checkCollision(Grid, NumOfColumns, InsertPos, Block, Effects):-
  sameBlockConected(InsertPos, Grid, NumOfColumns, Block, ConnectedPositions),
  length(ConnectedPositions, Length),
  Length > 1,
  calculatePoints(ConnectedPositions, Block, Points),
  clearConnectedPositions(Grid, ConnectedPositions, ClearedGrid),
  moveUp(ClearedGrid, NumOfColumns, InsertPos, FinalPos),
  insertBlockInGrid(ClearedGrid, FinalPos, Points, GridAfterInsert),
  effectPayload(Points, Grid, Payload),
  ( checkCollision(GridAfterInsert, NumOfColumns, FinalPos, Points, CollisionEffects) ->
      ( 
        PreliminarEffects = [effect(GridAfterInsert, Payload)|CollisionEffects]
      )
  ; % else
      (
        PreliminarEffects = [effect(GridAfterInsert, Payload)]
      )
  ),
  applyGravityToGrid(GridAfterInsert, NumOfColumns, GravityEffects),
  append(PreliminarEffects, GravityEffects, Effects).

% ------------------------------------------------------------------------------
% sameBlockConected(+Pos:int, +Grid:list, +NumCols:int, +Block:number, -Connected:list)
%
% Returns a list of positions connected to the given position that contain the same block.
% ------------------------------------------------------------------------------
sameBlockConected(Pos, Grid, NumCols, Block, Connected) :-
  findall(AdjPos, (
    adjacentPosition(Pos, NumCols, AdjPos),
    nth0(AdjPos, Grid, Value),
    number(Value),
    Value == Block
  ), Neighbors),
  Connected = [Pos | Neighbors].

% ------------------------------------------------------------------------------
%findAdjacentSameBlock(+Pos:int, +Grid:list, +NumCols:int, +Block:number, -Connected:list)
%
% Finds all adjacent positions that contain the same block as the given position.
% ------------------------------------------------------------------------------
findAdjacentSameBlock(Pos, Grid, NumCols, Block, SameNeighbors) :-
  findall(AdjPos, (
    adjacentPosition(Pos, NumCols, AdjPos),
    nth0(AdjPos, Grid, Value),
    number(Value),
    Value == Block
  ), SameNeighbors).

% ------------------------------------------------------------------------------
% adjacentPosition(+Position:int, +NumOfColumns:int, -Adjacent:int)
%
% Returns the adjacent positions (up, down, left, right) of a given position in the grid.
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
% calculatePoints(+Connected:list(integer), +Block:number, -Points:number)
%
% Calculates the points based on the number of connected blocks.
% ------------------------------------------------------------------------------
calculatePoints([_], Block, Block).
calculatePoints(Connected, Block, Points) :-
  length(Connected, N),
  Exp is N - 1,
  Points is Block * (2 ** Exp).

% ------------------------------------------------------------------------------
% clearConnectedPositions(+Grid:list, +Positions:list(integer), -NewGrid:list)
%
% Clears the connected positions in the grid by replacing them with '-'.
% ------------------------------------------------------------------------------
clearConnectedPositions(Grid, [], Grid).
clearConnectedPositions(Grid, [Head|Tail], FinalGrid) :-
  insertBlockInGrid(Grid, Head, '-', TempGrid),
  clearConnectedPositions(TempGrid, Tail, FinalGrid).

% ------------------------------------------------------------------------------
% moveUp(+Grid, +NumOfColumns, +PrevPos, -FinalPos)
%
% Finds the next available upper cell in the same column.
% ------------------------------------------------------------------------------
% Caso recursivo: hay espacio libre arriba → seguimos subiendo
moveUp(Grid, NumCols, Pos, FinalPos) :-
    Up is Pos - NumCols,
    Up >= 0,
    nth0(Up, Grid, '-'),
    !,
    moveUp(Grid, NumCols, Up, FinalPos).

% Caso base: sólo si ya NO se puede subir más (fuera de rango o bloqueado)
moveUp(Grid, NumCols, Pos, Pos) :-
    Up is Pos - NumCols,
    (   Up < 0
    ;   nth0(Up, Grid, V), V \= '-'
    ).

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
% effectPayload(+Block, +OriginalGrid, -Payload)

% Returns [newBlock(Block)] if Block was not already in the grid; otherwise [].
% ------------------------------------------------------------------------------
effectPayload(Block, Grid, []) :-
  member(Block, Grid), !.
effectPayload(Block, _, [newBlock(Block)]).

%------------------------------------------------------------------------------
% applyGravityToGrid(+Grid, +NumCols, -Effects)

%Retruns the new grid after applying gravity to the blocks
%-----------------------------------------------------------------------------
applyGravityToGrid(Grid, NumCols, Effects) :-
    length(Grid, Len),
    applyGravityToGridByIndex(0, Len, Grid, NumCols, Effects).

% ------------------------------------------------------------------------------
% applyGravityToGridByIndex(+Pos:integer, +Len:integer, +Grid:list, +NumCols:integer, -Effects:list)

%Used an index to apply the gravity to the entire grid
% ------------------------------------------------------------------------------
% 1) Fin de recorrido: ningún índice nuevo, ni efectos, y LastGrid es la última grilla
applyGravityToGridByIndex(Pos, Len, _, _, []) :-
    Pos >= Len, !.

% 2) Caso “sin cambio”:
applyGravityToGridByIndex(Pos, Len, Grid, NumCols, Effects) :-
    Pos < Len,
    applyGravityToElement(Grid, NumCols, Pos, []),  % Efectos vacíos = sin cambio
    NextPos is Pos + 1,
    applyGravityToGridByIndex(NextPos, Len, Grid, NumCols, Effects).

% 3) Caso “con cambio”:
applyGravityToGridByIndex(Pos, Len, Grid, NumCols, Effects) :-
    Pos < Len,
    applyGravityToElement(Grid, NumCols, Pos, BlockEffect),
    BlockEffect \= [],                % aseguramos que hubo cambio
    append(BlockEffect,Rest,Effects),
    NextPos is Pos + 1,
    getLastGridInEffectList(BlockEffect, LastGrid),
    applyGravityToGridByIndex(NextPos, Len, LastGrid, NumCols, Rest).

% ------------------------------------------------------------------------------
% applyGravityToElement(+Grid:list, +NumOfColumns:integer, +Pos:integer, -BlockEffect:list)
%
% Applies gravity to a specific element in the grid. If the element is empty, it does nothing.
% If the element is not empty, it moves it up to the first available position in its column.
% If the element is moved, it checks for collisions and returns the effects.
% ------------------------------------------------------------------------------  
applyGravityToElement(Grid,_,Pos,[]):-
  nth0(Pos, Grid, '-'), !.

applyGravityToElement(Grid, NumOfColumns,FirstPos, []):-
  moveUp(Grid,NumOfColumns,FirstPos, FirstPos).
  

applyGravityToElement(Grid, NumOfColumns,FirstPos,BlockEffect):-
  moveUp(Grid,NumOfColumns,FirstPos, FinalPos),
  nth0(FirstPos,Grid,Value),
  insertBlockInGrid(Grid,FirstPos,'-',GridWithoutOldValue),
  insertBlockInGrid(GridWithoutOldValue,FinalPos,Value,FinalGrid),
  (checkCollision(FinalGrid,NumOfColumns,FinalPos,Value,ColissionEffect)->  
    (   
    	append([effect(FinalGrid, [])],ColissionEffect,BlockEffect)
    )
  ;   
    (
      BlockEffect = [effect(FinalGrid, [])]
    )
  ).

% ------------------------------------------------------------------------------
% getLastGridInEffectList(+Effects:list, -LastGrid:list)
%
% Returns the last grid in the effects list. If the list is empty, it returns an empty list.
%------------------------------------------------------------------------------
getLastGridInEffectList([], []).
getLastGridInEffectList([effect(Grid, _)|_], Grid).
getLastGridInEffectList([effect(_, _)|Rest], LastGrid) :-
  getLastGridInEffectList(Rest, LastGrid).

% ------------------------------------------------------------------------------






