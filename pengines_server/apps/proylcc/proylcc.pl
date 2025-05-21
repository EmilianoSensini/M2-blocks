:- module(proylcc, 
  [  
    randomBlock/2,
    shoot/5
  ]
).

/**
 * Module: proylcc
 * 
 * This module models interactions with a tile-based grid for a number-combining puzzle game.
 * It provides predicates to generate random blocks based on the grid's state and to simulate
 * shooting a block into a grid column, handling insertions and merges.
 */

% ------------------------------------------------------------------------------
% maxNumber(+GridNumbers: list(number), -MaxValue: number)
%
% Finds the maximum number in a non-empty list of numbers.
% ------------------------------------------------------------------------------
maxNumber([Head | Tail], MaxValue) :- findMaxNumber(Tail, Head, MaxValue).

% ------------------------------------------------------------------------------
% findMaxNumber(+Remaining: list(number), +CurrentMax: number, -MaxValue: number)
%
% Helper predicate for maxNumber/2. Iterates through the list, updating the maximum value
% when a larger number is found.
% ------------------------------------------------------------------------------
findMaxNumber([], MaxValue, MaxValue).

findMaxNumber([Head | Tail], CurrentMax, MaxValue) :-
  Head > CurrentMax, !,
  findMaxNumber(Tail, Head, MaxValue).

findMaxNumber([_ | Tail], CurrentMax, MaxValue) :- findMaxNumber(Tail, CurrentMax, MaxValue).

% ------------------------------------------------------------------------------
% randomBlockRangeLimits(+GridMax: number, -MinRange: number, -MaxRange: number)
%
% Determines the valid range for generating random blocks based on the maximum number
% in the grid. Returns predefined ranges for specific maximum values or calculates
% dynamic ranges for others.
% ------------------------------------------------------------------------------
randomBlockRangeLimits(GridMax, 2, 4) :- member(GridMax, [2, 4, 8]), !.
randomBlockRangeLimits(16, 2, 8) :- !.
randomBlockRangeLimits(32, 2, 16) :- !.
randomBlockRangeLimits(64, 2, 32) :- !.
randomBlockRangeLimits(GridMax, 2, 64) :- member(GridMax, [128, 256, 512]), !.
randomBlockRangeLimits(1024, 4, 128) :- !.
randomBlockRangeLimits(2048, 8, 256) :- !.
randomBlockRangeLimits(GridMax, 16, 512) :- member(GridMax, [4096, 8192]), !.

randomBlockRangeLimits(GridMax, MinRange, MaxRange) :-
  calculateMaxRangeLimit(GridMax, MaxRange),
  calculateMinRangeLimit(MaxRange, MinRange).

% ------------------------------------------------------------------------------
% calculateMaxRangeLimit(+GridMax: number, -MaxRange: number)
%
% Calculates the maximum range limit for random block generation by dividing the
% grid's maximum number by 16.
% ------------------------------------------------------------------------------
calculateMaxRangeLimit(GridMax, MaxRange) :- MaxRange is GridMax // 16.

% ------------------------------------------------------------------------------
% calculateMinRangeLimit(+MaxRange: number, -MinRange: number)
%
% Calculates the minimum range limit for random block generation by dividing the
% maximum range by 32.
% ------------------------------------------------------------------------------
calculateMinRangeLimit(MaxRange, MinRange) :- MinRange is MaxRange // 32.

% ------------------------------------------------------------------------------
% generateBlockOptions(+Start: number, +End: number, -BlockOptions: list(number))
%
% Generates a list of powers of two from Start to End (inclusive) for use as possible
% random blocks.
% ------------------------------------------------------------------------------
generateBlockOptions(Start, End, []) :- Start > End, !.

generateBlockOptions(Start, End, [Start | Rest]) :-
  Next is Start * 2,
  generateBlockOptions(Next, End, Rest).

% ------------------------------------------------------------------------------
% randomBlock(+Grid: list(any), -Block: number)
%
% Generates a random block based on the maximum value in the grid. Returns 2 if the
% grid has no numbers. Otherwise, selects a random block from a range determined by
% the grid's maximum number.
% ------------------------------------------------------------------------------
randomBlock(Grid, 2) :- include(number, Grid, []), !.

randomBlock(Grid, Block) :-
  include(number, Grid, GridNumbers),
  maxNumber(GridNumbers, GridMax),
  randomBlockRangeLimits(GridMax, MinRange, MaxRange),
  generateBlockOptions(MinRange, MaxRange, BlockOptions),
  random_member(Block, BlockOptions).

% ------------------------------------------------------------------------------
% shoot(+Grid: list(any), +NumColumns: integer, +Column: integer, +Block: number, -Effects: list)
%
% Simulates inserting a block into a specified column of the grid. Returns a list of
% effects describing the grid state after insertion and any subsequent merges or
% gravity effects.
%
% Execution Flow:
% 1. Inserts the block into the first available position in the column.
% 2. Generates an initial effect with the updated grid and payload (indicating if the
%    block is new to the grid).
% 3. Processes any merges or gravity effects recursively, accumulating all effects.
% ------------------------------------------------------------------------------
shoot(Grid, NumColumns, Column, Block, Effects) :-
  insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertPosition, UpdatedGrid),
  buildEffectPayload(UpdatedGrid, Block, Payload),
  processMergeEffects(UpdatedGrid, NumColumns, InsertPosition, Block, [effect(UpdatedGrid, Payload)], Effects).

% ------------------------------------------------------------------------------
% insertBlockIntoColumn(+Grid: list, +NumColumns: integer, +Column: integer, +Block: number, -InsertPosition: integer, -UpdatedGrid: list)
%
% Inserts a block into the first available position in the specified column. Returns
% the position where the block was inserted and the updated grid.
% ------------------------------------------------------------------------------
insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertPosition, UpdatedGrid) :-
  getAvailablePosition(Grid, NumColumns, Column, InsertPosition),
  InsertPosition >= 0,
  insertBlockAtPosition(Grid, InsertPosition, Block, UpdatedGrid).

% ------------------------------------------------------------------------------
% getAvailablePosition(+Grid: list, +NumColumns: integer, +CurrentPosition: integer, -InsertPosition: integer)
%
% Finds the first available (empty) position in the specified column. Returns -1 if
% no position is available (column is full or out of bounds).
% ------------------------------------------------------------------------------
getAvailablePosition(_, _, CurrentPosition, -1) :- CurrentPosition > 35, !.

getAvailablePosition(Grid, _, CurrentPosition, InsertPosition) :-
  nth0(CurrentPosition, Grid, CurrentBlock),
  CurrentBlock == '-',
  InsertPosition is CurrentPosition, !.

getAvailablePosition(Grid, NumColumns, CurrentPosition, InsertPosition) :-
  NextPosition is CurrentPosition + NumColumns,
  NextPosition =< 34,
  getAvailablePosition(Grid, NumColumns, NextPosition, InsertPosition).

% ------------------------------------------------------------------------------
% processMergeEffects(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, +AccumulatedEffects: list, -FinalEffects: list)
%
% Processes effects after inserting a block. Checks for connected blocks of the same
% value, merges them if found, applies gravity, and recursively processes further
% effects until no more merges occur.
%
% Execution Flow:
% 1. Identifies connected positions with the same block value.
% 2. If multiple connected blocks exist, calculates points, clears them, inserts a
%    new block with the merged value, applies gravity, and accumulates effects.
% 3. Recursively processes the updated grid for further merges.
% 4. If no merges occur, returns the accumulated effects.
% ------------------------------------------------------------------------------
processMergeEffects(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects) :-
  inmediateCollisions(Grid,NumColumns, InsertPosition, Block, AccumulatedEffects, PreliminarEffects, [], FinalBlocksToApplyGravity),
  extractLastGrid(PreliminarEffects, Last),
  unique_columns(NumColumns, FinalBlocksToApplyGravity, ColumnsToApplyGravity),
  %applyGravityEffects(Last, NumColumns, ColumnsToApplyGravity, GravityEffects), !, -> Arreglar
  append(PreliminarEffects, GravityEffects, FinalEffects).

% ------------------------------------------------------------------------------
% inmediateCollisions(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, +AccumulatedEffects: list, -FinalEffects: list)
%

inmediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  getLeftAdjacentPosition(InsertPosition, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  getRightAdjacentPosition(InsertPosition, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 3),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition, LeftAdjacentPosition, RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition, RightAdjacentPosition], UpdatedBlocksToApplyGravity),
  inmediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity), !.

inmediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  getLeftAdjacentPosition(InsertPosition, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  Points is Block * (2 ** 2),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition, LeftAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition], UpdatedBlocksToApplyGravity),
  inmediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity), !.

inmediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  getRightAdjacentPosition(InsertPosition, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 2),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition, RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [RightAdjacentPosition], UpdatedBlocksToApplyGravity),
  inmediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity), !.

inmediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  inmediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity), !.

inmediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity) :-
  getLeftAdjacentPosition(InsertPosition, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [InsertPosition, LeftAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition], UpdatedBlocksToApplyGravity),
  inmediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity), !.

inmediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity) :-
  getRightAdjacentPosition(InsertPosition, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [InsertPosition, RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [RightAdjacentPosition], UpdatedBlocksToApplyGravity),
  inmediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity), !.

inmediateCollisions(_, _, _, _, AccumulatedEffects, AccumulatedEffects, AccumalatedBlocksToApplyGravity, AccumalatedBlocksToApplyGravity).

% ------------------------------------------------------------------------------
% getAdjacentPosition(+Position: integer, +NumColumns: integer, -AdjacentPosition: integer)
%
% Returns an adjacent position (up, left, or right) to the given position,
% ensuring it is within grid bounds and valid for the column structure.
% ------------------------------------------------------------------------------
getUpperAdjacentPosition(Position, NumColumns, Up) :-
  Up is Position - NumColumns,
  Up >= 0.

getLeftAdjacentPosition(Position, NumColumns, Left) :-
  Position mod NumColumns =\= 0,
  Left is Position - 1.

getRightAdjacentPosition(Position, NumColumns, Right) :-
  (Position + 1) mod NumColumns =\= 0,
  Right is Position + 1.

% ------------------------------------------------------------------------------
% calculateMergePoints(+ConnectedPositions: list(integer), +Block: number, -Points: number)
%
% Calculates the points awarded for merging connected blocks. For N connected
% blocks, points are calculated as Block * 2^(N-1).
% ------------------------------------------------------------------------------
calculateMergePoints([_], Block, Block).

calculateMergePoints(ConnectedPositions, Block, Points) :-
  length(ConnectedPositions, Count),
  Exponent is Count - 1,
  Points is Block * (2 ** Exponent).

% ------------------------------------------------------------------------------
% clearPositions(+Grid: list, +Positions: list(integer), -ClearedGrid: list)
%
% Replaces the specified positions in the grid with '-' to clear them.
% ------------------------------------------------------------------------------
clearPositions(Grid, [], Grid).

clearPositions(Grid, [Head | Tail], FinalGrid) :-
  insertBlockAtPosition(Grid, Head, '-', TempGrid),
  clearPositions(TempGrid, Tail, FinalGrid).

% ------------------------------------------------------------------------------
% moveBlockUp(+Grid: list, +NumColumns: integer, +CurrentPosition: integer, -FinalPosition: integer)
%
% Finds the highest available position in the same column by moving up from the
% current position until no further upward movement is possible.
% ------------------------------------------------------------------------------
moveBlockUp(Grid, NumColumns, CurrentPosition, FinalPosition) :-
  UpPosition is CurrentPosition - NumColumns,
  UpPosition >= 0,
  nth0(UpPosition, Grid, '-'), !,
  moveBlockUp(Grid, NumColumns, UpPosition, FinalPosition).

moveBlockUp(_, _, CurrentPosition, CurrentPosition).

% ------------------------------------------------------------------------------
% insertBlockAtPosition(+Grid: list, +Position: integer, +NewElement: any, -UpdatedGrid: list)
%
% Inserts a new element at the specified position in the grid, replacing the existing
% value.
% ------------------------------------------------------------------------------
insertBlockAtPosition(Grid, Position, NewElement, UpdatedGrid) :-
  length(Left, Position),
  append(Left, [_ | Right], Grid),
  append(Left, [NewElement | Right], UpdatedGrid).

% ------------------------------------------------------------------------------
% buildEffectPayload(+Grid: list, +Block: number, -Payload: list)
%
% Constructs the payload for an effect. Returns [newBlock(Block)] if the block is
% not already in the grid; otherwise, returns an empty list.
% ------------------------------------------------------------------------------
buildEffectPayload(Grid, Block, []) :- member(Block, Grid), !.
buildEffectPayload(_, Block, [newBlock(Block)]).

% ------------------------------------------------------------------------------
% applyGravityEffects(+Grid: list, +NumColumns: integer, -Effects: list)
%
% Applies gravity to the entire grid, moving blocks upward to fill empty spaces.
% Returns a list of effects describing the grid state after gravity is applied.
%
% Execution Flow:
% 1. Iterates through each grid position using an index.
% 2. For each position, applies gravity to the element (if not empty).
% 3. Accumulates effects from moving blocks and any subsequent merges.
% 4. Continues until all positions are processed.
% ------------------------------------------------------------------------------
applyGravityEffects(Grid, NumColumns, Effects) :-
  length(Grid, GridLength),
  applyGravityByIndex(Grid, NumColumns, 0, GridLength, Effects).

% ------------------------------------------------------------------------------
% applyGravityByIndex(+Grid: list, +NumColumns: integer, +Index: integer, +GridLength: integer, -Effects: list)
%
% Iterates through the grid by index, applying gravity to each element and
% accumulating effects. Handles cases where no changes occur or where blocks move.
%
% Execution Flow:
% 1. If the index exceeds the grid length, returns an empty effect list.
% 2. If applying gravity to the current element produces no effects, moves to the
%    next index.
% 3. If gravity causes a change, extracts the updated grid from the effects and
%    continues processing the next index with the new grid.
% ------------------------------------------------------------------------------
applyGravityByIndex(_, _, Index, GridLength, []) :- Index >= GridLength, !.

applyGravityByIndex(Grid, NumColumns, Index, GridLength, Effects) :-
  Index < GridLength,
  applyGravityToBlock(Grid, NumColumns, Index, []), !,
  NextIndex is Index + 1,
  applyGravityByIndex(Grid, NumColumns, NextIndex, GridLength, Effects).

applyGravityByIndex(Grid, NumColumns, Index, GridLength, Effects) :-
  Index < GridLength,
  applyGravityToBlock(Grid, NumColumns, Index, BlockEffects),
  append(BlockEffects, RestEffects, Effects),
  NextIndex is Index + 1,
  extractLastGrid(BlockEffects, LastGrid),
  applyGravityByIndex(LastGrid, NumColumns, NextIndex, GridLength, RestEffects).

% ------------------------------------------------------------------------------
% applyGravityToBlock(+Grid: list, +NumColumns: integer, +Position: integer, -BlockEffects: list)
%
% Applies gravity to a specific block at the given position. If the position is
% empty, returns no effects. If the block can move up, moves it to the highest
% available position and processes any resulting merges.
%
% Execution Flow:
% 1. If the position is empty ('-'), returns an empty effect list.
% 2. If the block cannot move up (already at the top or blocked), returns an empty
%    effect list.
% 3. If the block can move, relocates it to the highest available position, updates
%    the grid, and processes any merge effects.
% ------------------------------------------------------------------------------
applyGravityToBlock(Grid, _, Position, []) :- nth0(Position, Grid, '-'), !.

applyGravityToBlock(Grid, NumColumns, Position, []) :- moveBlockUp(Grid, NumColumns, Position, Position), !.

applyGravityToBlock(Grid, NumColumns, Position, BlockEffects) :-
  moveBlockUp(Grid, NumColumns, Position, FinalPosition),
  nth0(Position, Grid, Value),
  insertBlockAtPosition(Grid, Position, '-', GridWithoutValue),
  insertBlockAtPosition(GridWithoutValue, FinalPosition, Value, FinalGrid),
  processMergeEffects(FinalGrid, NumColumns, FinalPosition, Value, [effect(FinalGrid, [])], BlockEffects).

% ------------------------------------------------------------------------------
% extractLastGrid(+Effects: list, -LastGrid: list)
%
% Extracts the grid from the last effect in the effect list. Returns an empty list
% if the effect list is empty.
% ------------------------------------------------------------------------------
% Caso base: solo queda un elemento en la lista, ese es el último efecto
extractLastGrid([effect(Grid, _)], Grid).

% Paso recursivo: seguimos recorriendo hasta llegar al último elemento
extractLastGrid([_ | Rest], Grid) :-
  extractLastGrid(Rest, Grid).

unique_columns(NumColumns, Indices, UniqueColumns) :-
  index_to_column(NumColumns, Indices, Columns),
  sort(Columns, UniqueColumns).

index_to_column(_,[], []).
index_to_column(NumColumns, [I|Is], [C|Cs]) :-
  C is I mod NumColumns,
  index_to_column(NumColumns, Is, Cs).