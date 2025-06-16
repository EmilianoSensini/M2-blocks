:- module(proylcc, 
  [  
    randomBlock/1,
    shoot/5
  ]
).

:- dynamic maxGridNumber/1.
:- dynamic currentGrid/1.

% ------------------------------------------------------------------------------  
% getGameBaseNumber(-Base: number)
%
% Returns the base number used for game operations.
% The base number is defined as 2.
% ------------------------------------------------------------------------------

getGameBaseNumber(2).

% ------------------------------------------------------------------------------  
% randomBlock(-Block: number)
%
% Generates a random block based on the maximum value in the grid. Returns 2 if the
% grid contains no numbers (i.e., only has '-'). Otherwise, selects a random
% block from a calculated power-of-two range using efficient exponentiation.
% ------------------------------------------------------------------------------

randomBlock(2) :-
  maxGridNumber(-1), !. 

randomBlock(Block) :-
  maxGridNumber(MaxGridNumber),
  randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange),
  generateRandomBlockValue(MinRange, MaxRange, Block).

% ------------------------------------------------------------------------------  
% randomBlockRangeLimits(+MaxGridNumber: number, -MinRange: number, -MaxRange: number)
%
% Determines the minimum and maximum range limits for generating random blocks based
% on the grid's maximum value, using predefined rules for specific maximum values or
% calculated ranges for others.
% ------------------------------------------------------------------------------

randomBlockRangeLimits(MaxGridNumber, 2, 4) :- 
  member(MaxGridNumber, [2, 4, 8]), !.

randomBlockRangeLimits(16, 2, 8) :- !.
randomBlockRangeLimits(32, 2, 16) :- !.
randomBlockRangeLimits(64, 2, 32) :- !.

randomBlockRangeLimits(MaxGridNumber, 2, 64) :- 
  member(MaxGridNumber, [128, 256, 512]), !.

randomBlockRangeLimits(1024, 4, 128) :- !.
randomBlockRangeLimits(2048, 8, 256) :- !.

randomBlockRangeLimits(MaxGridNumber, 16, 512) :- 
  member(MaxGridNumber, [4096, 8192]), !.

randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange) :-
  calculateMaxRangeLimit(MaxGridNumber, MaxRange),
  calculateMinRangeLimit(MaxRange, MinRange).

% ------------------------------------------------------------------------------  
% calculateMaxRangeLimit(+MaxGridNumber: number, -MaxRange: number)
%
% Calculates the upper range limit for random block generation by dividing the
% grid's maximum value by the upper range divisor.
% ------------------------------------------------------------------------------

calculateMaxRangeLimit(MaxGridNumber, MaxRange) :- 
  upperRangeDivisor(Divisor),
  MaxRange is MaxGridNumber // Divisor.

% ------------------------------------------------------------------------------  
% calculateMinRangeLimit(+MaxRange: number, -MinRange: number)
%
% Calculates the lower range limit for random block generation by dividing the
% maximum range limit by the lower range divisor.
% ------------------------------------------------------------------------------

calculateMinRangeLimit(MaxRange, MinRange) :- 
  lowerRangeDivisor(Divisor),
  MinRange is MaxRange // Divisor.

% ------------------------------------------------------------------------------  
% upperRangeDivisor(-Factor: number)
%
% Returns the factor by which the grid's maximum value is divided to calculate
% the upper limit of the random block generation range.
% (2^4 = 16)
% ------------------------------------------------------------------------------

upperRangeDivisor(Factor) :-
  Factor is 2 ** 4.

% ------------------------------------------------------------------------------  
% lowerRangeDivisor(-Factor: number)
%
% Returns the factor by which the upper range limit is divided to calculate
% the lower limit of the random block generation range.
% (2^5 = 32)
% ------------------------------------------------------------------------------

lowerRangeDivisor(Factor) :-
  Factor is 2 ** 5.

% ------------------------------------------------------------------------------  
% generateRandomBlockValue(+Start: number, +End: number, -Block: number)
%
% Efficiently generates a random power-of-two block value between Start and End.
% ------------------------------------------------------------------------------

generateRandomBlockValue(Start, End, Block) :-
  getGameBaseNumber(Base),
  calculatePowerExponent(Base, Start, StartExponent),
  calculatePowerExponent(Base, End, EndExponent),
  random_between(StartExponent, EndExponent, RandomExponent),
  Block is Base ** RandomExponent.

% ------------------------------------------------------------------------------  
% calculatePowerExponent(+Base: number, +Value: number, -Exponent: number)
%
% Computes the integer exponent such that Base^Exponent = Value.
% Assumes that Value is an exact power of Base.
% ------------------------------------------------------------------------------

calculatePowerExponent(Base, Value, Exponent) :-
  Exponent is integer(log(Value) / log(Base)).

% ------------------------------------------------------------------------------
% shoot(+Grid: list(number), +NumColumns: integer, +Column: integer, +Block: number, -Effects: list)
%
% Simulates inserting a block into a specified column of the grid, handling insertion
% and subsequent merges or gravity effects. Returns a list of effects describing the
% grid state after each operation.
% ------------------------------------------------------------------------------

shoot(Grid, NumColumns, Column, Block, [effect(UpdatedGrid, []) | Effects]) :-
  insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertedBlock-InsertPosition, UpdatedGrid),
  updateCurrentGrid(UpdatedGrid),
  updateMaxGridNumber(InsertedBlock),
  processMerge(UpdatedGrid, NumColumns, InsertedBlock-InsertPosition, Effects).

% ------------------------------------------------------------------------------  
% insertBlockIntoColumn(+Grid: list(number), +NumColumns: integer, +CurrentColumnPosition: integer,
%                        +Block: number, -InsertPosition: integer, -UpdatedGrid: list(number))
%
% Inserts a block into the first empty ('-') cell of a column (determined by CurrentColumnPosition). If the bottom cell 
% contains the same block, they merge (Block * 2). If the column is full, 
% InsertPosition is -1. Returns the updated grid.
% ------------------------------------------------------------------------------

insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertedBlock-InsertPosition, UpdatedGrid) :-
  length(Grid, GridLength),
  insertBlockIntoColumnAux(Grid, GridLength, NumColumns, Column, Block, InsertedBlock-InsertPosition, UpdatedGrid).

% ------------------------------------------------------------------------------  
% insertBlockIntoColumnAux(+Grid: list(number), +GridLength: integer, 
%                           +NumColumns: integer, +CurrentColumnPosition: integer, 
%                           +Block: number, -InsertPosition: integer, 
%                           -UpdatedGrid: list(number))
%
% Recursive helper predicate. Scans the column (determined by CurrentColumnPosition) from top to bottom:
% - Inserts if it finds '-'.
% - Merges if at bottom and values match.
% - Fails if index is out of bounds.
% ------------------------------------------------------------------------------

insertBlockIntoColumnAux(Grid, GridLength, _, CurrentColumnPosition, Block, Block-InsertPosition, Grid) :-
  CurrentColumnPosition >= GridLength, !,
  InsertPosition is -1.

insertBlockIntoColumnAux(Grid, _, _, CurrentColumnPosition, Block, Block-InsertPosition, UpdatedGrid) :-
  nth0(CurrentColumnPosition, Grid, CurrentBlock),
  CurrentBlock == '-', !,
  insertBlockAtPosition(Grid, CurrentColumnPosition, Block, UpdatedGrid),
  InsertPosition is CurrentColumnPosition.

insertBlockIntoColumnAux(Grid, GridLength, NumColumns, CurrentColumnPosition, Block, 
                          NewBlock-InsertPosition, UpdatedGrid) :-
  LastRowIndex is GridLength - NumColumns,
  CurrentColumnPosition >= LastRowIndex,
  nth0(CurrentColumnPosition, Grid, CurrentBlock),
  CurrentBlock == Block, !,
  NewBlock is Block * 2,
  insertBlockAtPosition(Grid, CurrentColumnPosition, NewBlock, UpdatedGrid),
  InsertPosition is CurrentColumnPosition.

insertBlockIntoColumnAux(Grid, GridLength, NumColumns, CurrentColumnPosition, Block, 
                          InsertedBlock-InsertPosition, UpdatedGrid) :-
  NewColumnPosition is CurrentColumnPosition + NumColumns,
  insertBlockIntoColumnAux(Grid, GridLength, NumColumns, NewColumnPosition, Block, InsertedBlock-InsertPosition, UpdatedGrid).

% ------------------------------------------------------------------------------  
% insertBlockAtPosition(+Grid: list(number), +CurrentColumnPosition: integer, +Block: number,
%                        -UpdatedGrid: list(number))
%
% Replaces the element at the specified CurrentColumnPosition in the grid with the new block value,
% returning the updated grid.
% ------------------------------------------------------------------------------

insertBlockAtPosition(Grid, CurrentColumnPosition, Block, UpdatedGrid) :-
  length(Left, CurrentColumnPosition),
  append(Left, [_ | Right], Grid),
  append(Left, [Block | Right], UpdatedGrid).

% ------------------------------------------------------------------------------
% updateCurrentGrid(+UpdatedGrid: list(number))
%
% Dynamically updates current game grid. 
% ------------------------------------------------------------------------------

updateCurrentGrid(NewCurrentGrid) :-
  retractall(currentGrid(_)),
  asserta(currentGrid(NewCurrentGrid)).

% ------------------------------------------------------------------------------  
% updateMaxGridNumber(+NewPossibleMaxGridNumber: number)
%
% Updates the dynamic predicate maxGridNumber/1 with the highest value seen so far.
% If the new block value is greater than the currently stored maximum, replaces it.
% ------------------------------------------------------------------------------

updateMaxGridNumber(NewPossibleMaxGridNumber) :-
  maxGridNumber(CurrentMaxGridNumber),
  NewMaxGridNumber is max(CurrentMaxGridNumber, NewPossibleMaxGridNumber),
  retractall(maxGridNumber(_)),
  asserta(maxGridNumber(NewMaxGridNumber)).

% ------------------------------------------------------------------------------
% processMerge(+Grid: list(number), +NumColumns: integer, +Block: number, +InsertPosition: integer, +AccumulatedColumnsToApplyGravity: list(number), +AccumulatedEffects: list, -Effects: list)
%
% Processes merges of adjacent blocks with the same value after insertion, updates
% the grid, calculates merge points, and applies gravity to affected columns. Returns
% the list of effects describing the grid state after each operation.
% ------------------------------------------------------------------------------


processMerge(Grid, NumColumns, InsertedBlock-InsertPosition, Effects) :-
  InsertPosition >= 0,
  LastUpdatedPositions = [],
  getMergePosition([], Grid, NumColumns, InsertPosition, Block, LastUpdatedPositions, MergePosition-PositionsToMerge),
  calculateMergePoints(PositionsToMerge, Block, Points),
  clearPositions(Grid, PositionsToMerge, ClearedGrid),
  PositionsToMerge \== [],
  append(AccumulatedEffects, [effect(MergedGrid, [newBlock(Points)])], InnerEffects),
  append([MergePosition], PositionsToMerge, PositionsToApplyGravity),
  getColumnsToApplyGravity(PositionsToApplyGravity, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity),
  applyGravity(MergedGrid, NumColumns, ColumnsToApplyGravity, [MergePosition | PositionsToApplyGravity], InnerEffects, Effects).

processMerge(_, _, _-_, []).
