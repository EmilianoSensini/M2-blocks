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
 * shooting a block into a grid column, handling insertions, merges, and gravity effects.
 * The grid is represented as a flat list, where each position corresponds to a tile that
 * can hold a number (representing a block's value) or '-' (indicating an empty tile).
 * Columns are organized vertically, and the grid size is defined by NumColumns.
 */

% ------------------------------------------------------------------------------
% randomBlock(+Grid: list(any), -Block: number)
%
% Generates a random block based on the maximum value in the grid. Returns 2 if the
% grid contains no numbers (i.e., is empty or only has '-'). Otherwise, selects a random
% block from a range determined by the grid's maximum number using random_member/2.
% ------------------------------------------------------------------------------
randomBlock(Grid, 2) :- 
  include(number, Grid, []), !.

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
  processMergeEffects(UpdatedGrid, NumColumns, InsertPosition, Block, [effect(UpdatedGrid, Payload)], Effects, _).

% ------------------------------------------------------------------------------
% insertBlockIntoColumn(+Grid: list, +NumColumns: integer, +Column: integer, +Block: number, -InsertPosition: integer, -UpdatedGrid: list)
%
% Inserts a block into the first available position in the specified column. Returns
% the position where the block was inserted and the updated grid. Fails if no position
% is available.
% ------------------------------------------------------------------------------
insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertPosition, UpdatedGrid) :-
  getAvailablePosition(Grid, NumColumns, Column, InsertPosition),
  InsertPosition >= 0,
  insertBlockAtPosition(Grid, InsertPosition, Block, UpdatedGrid).

% ------------------------------------------------------------------------------
% processMergeEffects(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, +AccumulatedEffects: list, -FinalEffects: list)
%
% Processes effects after inserting a block. Checks for connected blocks of the same
% value, merges them if found, applies gravity, and recursively processes further
% effects until no more merges occur. Accumulates all effects in FinalEffects.
%
% Execution Flow:
% 1. Calls immediateCollisions/9 to check for mergeable blocks adjacent to InsertPosition.
% 2. If merges occur, updates the grid, calculates points, and tracks positions for gravity.
% 3. Applies gravity to affected columns using applyGravityEffects/4.
% 4. Combines merge and gravity effects into FinalEffects.
% ------------------------------------------------------------------------------
processMergeEffects(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, GridAfterCollisions) :-
  immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, PreliminarEffects, [], FinalBlocksToApplyGravity, GridAfterCollisions),
  applyGravityEffects(GridAfterCollisions, NumColumns, FinalBlocksToApplyGravity, GravityEffects),
  append(PreliminarEffects, GravityEffects, FinalEffects), !.

% ------------------------------------------------------------------------------
% immediateCollisions(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, +AccumulatedEffects: list, -FinalEffects: list, +AccumalatedBlocksToApplyGravity: list, -FinalBlocksToApplyGravity: list, -GridAfterCollisions: list)
%
% Checks for adjacent blocks with the same value as Block at InsertPosition and processes
% merges. Updates the grid, accumulates effects, and tracks positions requiring gravity.
%
% Why Seven Cases?
% The seven clauses handle all possible combinations of adjacent blocks (up, left, right)
% that match the inserted Block's value, plus a base case for no matches:
% 1. All three adjacent positions (up, left, right) match Block (four blocks merge).
% 2. Up and left positions match Block (three blocks merge).
% 3. Up and right positions match Block (three blocks merge).
% 4. Only the up position matches Block (two blocks merge).
% 5. Only the left position matches Block (two blocks merge).
% 6. Only the right position matches Block (two blocks merge).
% 7. No adjacent positions match Block (no merge, block is inserted as-is).
% These cases are mutually exclusive due to cuts (!) preventing backtracking once a
% matching case is found. Each case calculates points, clears merged positions, inserts
% the new block, and recursively checks for further merges.
%
% Execution Flow (for each merge case):
% 1. Checks if adjacent positions (up, left, right) contain the same value as Block.
% 2. Calculates points as Block * 2^(N-1), where N is the number of merged blocks.
% 3. Clears merged positions by setting them to '-'.
% 4. Inserts the merged block (Points) at the appropriate position (upper for vertical
%    merges, InsertPosition for horizontal merges).
% 5. Builds a payload to indicate if the new block is unique.
% 6. Accumulates the effect (updated grid and payload).
% 7. Tracks positions (left, right) requiring gravity due to cleared blocks.
% 8. Recursively calls immediateCollisions/9 on the updated grid to check for further merges.
% For the base case (no merges):
% 1. Inserts the block at InsertPosition.
% 2. Finalizes the effects list with the updated grid.
% ------------------------------------------------------------------------------
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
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
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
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
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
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
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getLeftAdjacentPosition(InsertPosition, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  getRightAdjacentPosition(InsertPosition, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 2),
  clearPositions(Grid, [LeftAdjacentPosition, RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition, RightAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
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
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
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
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

immediateCollisions(Grid, _, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, AccumalatedBlocksToApplyGravity, GridAfterInsert) :-
  insertBlockAtPosition(Grid, InsertPosition, Block, GridAfterInsert),
  append(AccumulatedEffects, [effect(GridAfterInsert, [])], FinalEffects), !.

% ------------------------------------------------------------------------------
% getAvailablePosition(+Grid: list, +NumColumns: integer, +CurrentPosition: integer, -InsertPosition: integer)
%
% Finds the first available (empty, '-') position in the specified column, starting from
% CurrentPosition. Returns -1 if no position is available (column is full or out of bounds).
% ------------------------------------------------------------------------------
getAvailablePosition(_, _, CurrentPosition, -1) :- 
  CurrentPosition > 35, !.

getAvailablePosition(Grid, _, CurrentPosition, InsertPosition) :-
  nth0(CurrentPosition, Grid, CurrentBlock),
  CurrentBlock == '-',
  InsertPosition is CurrentPosition, !.

getAvailablePosition(Grid, NumColumns, CurrentPosition, InsertPosition) :-
  NextPosition is CurrentPosition + NumColumns,
  NextPosition =< 34,
  getAvailablePosition(Grid, NumColumns, NextPosition, InsertPosition).

% ------------------------------------------------------------------------------
% getUpperAdjacentPosition(+Position: integer, +NumColumns: integer, -Up: integer)
%
% Returns the position directly above the given Position in the same column, if it
% is within the grid bounds (Up >= 0).
% ------------------------------------------------------------------------------
getUpperAdjacentPosition(Position, NumColumns, Up) :-
  Up is Position - NumColumns,
  Up >= 0.

% ------------------------------------------------------------------------------
% getLeftAdjacentPosition(+Position: integer, +NumColumns: integer, -Left: integer)
%
% Returns the position to the left of the given Position, if it is not at the left
% edge of the grid (Position mod NumColumns =\= 0).
% ------------------------------------------------------------------------------
getLeftAdjacentPosition(Position, NumColumns, Left) :-
  Position mod NumColumns =\= 0,
  Left is Position - 1.

% ------------------------------------------------------------------------------
% getRightAdjacentPosition(+Position: integer, +NumColumns: integer, -Right: integer)
%
% Returns the position to the right of the given Position, if it is not at the right
% edge of the grid ((Position + 1) mod NumColumns =\= 0).
% ------------------------------------------------------------------------------
getRightAdjacentPosition(Position, NumColumns, Right) :-
  (Position + 1) mod NumColumns =\= 0,
  Right is Position + 1.

% ------------------------------------------------------------------------------
% insertBlockAtPosition(+Grid: list, +Position: integer, +NewElement: any, -UpdatedGrid: list)
%
% Inserts NewElement at the specified Position in the grid, replacing the existing value.
% Splits the grid at Position, inserts NewElement, and reconstructs the updated grid.
% ------------------------------------------------------------------------------
insertBlockAtPosition(Grid, Position, NewElement, UpdatedGrid) :-
  length(Left, Position),
  append(Left, [_ | Right], Grid),
  append(Left, [NewElement | Right], UpdatedGrid).

% ------------------------------------------------------------------------------
% buildEffectPayload(+Grid: list, +Block: number, -Payload: list)
%
% Constructs the payload for an effect. Returns [newBlock(Block)] if Block is not already
% in the grid; otherwise, returns an empty list.
% ------------------------------------------------------------------------------
buildEffectPayload(Grid, Block, []) :- 
  member(Block, Grid), !.
buildEffectPayload(_, Block, [newBlock(Block)]).

% ------------------------------------------------------------------------------
% calculateMergePoints(+ConnectedPositions: list(integer), +Block: number, -Points: number)
%
% Calculates points for merging connected blocks. For N connected blocks, points are
% calculated as Block * 2^(N-1). If only one position is provided, returns Block.
% ------------------------------------------------------------------------------
calculateMergePoints([_], Block, Block).

calculateMergePoints(ConnectedPositions, Block, Points) :-
  length(ConnectedPositions, Count),
  Exponent is Count - 1,
  Points is Block * (2 ** Exponent).

% ------------------------------------------------------------------------------
% clearPositions(+Grid: list, +Positions: list(integer), -ClearedGrid: list)
%
% Replaces the specified positions in the grid with '-' to clear them. Processes each
% position recursively, updating the grid.
% ------------------------------------------------------------------------------
clearPositions(Grid, [], Grid).

clearPositions(Grid, [Head | Tail], FinalGrid) :-
  insertBlockAtPosition(Grid, Head, '-', TempGrid),
  clearPositions(TempGrid, Tail, FinalGrid).

% ------------------------------------------------------------------------------
% applyGravityEffects(+GridAfterCollisions: list, +NumColumns: integer, +BlocksToApplyGravity: list, -GravityEffects: list)
%
% Applies gravity to the specified positions by moving blocks up in their columns.
% Generates effects for each grid state change during gravity application.
% ------------------------------------------------------------------------------
applyGravityEffects(GridAfterCollisions, NumColumns, BlocksToApplyGravity, GravityEffects) :-
  applyGravityToTheGrid(GridAfterCollisions, NumColumns, BlocksToApplyGravity, GravityEffects).

% ------------------------------------------------------------------------------
% applyGravityToTheGrid(+Grid: list, +NumColumns: integer, +BlocksToApplyGravity: list, -GravityEffects: list)
%
% Iterates through BlocksToApplyGravity, applying gravity to each column by moving blocks
% up to fill empty spaces. Accumulates effects for each grid update.
% ------------------------------------------------------------------------------
applyGravityToTheGrid(Grid, NumColumns, [H | T], FinalGravityEffects) :-
  moveColumnUpToPosition(H, NumColumns, Grid, [], PositionsMovedUp, NewGrid),
  applyGravity(PositionsMovedUp, NewGrid, NumColumns, [effect(NewGrid, [])], NewGravityEffects, FinalGrid),
  applyGravityToTheGrid(FinalGrid, NumColumns, T, RestEffects),
  append(NewGravityEffects, RestEffects, FinalGravityEffects), !.

applyGravityToTheGrid(_, _, [], []).



applyGravity([H | T], Grid, NumColumns, CurrentGravityEffects, NewGravityEffects, NewGrid) :-
  nth0(H, Grid, Block),
  processMergeEffects(Grid, NumColumns, H, Block, [], FinalEffects, GridAfterCollisions),
  append(CurrentGravityEffects, FinalEffects, UpdatedEffects),
  applyGravity(T, GridAfterCollisions, NumColumns, UpdatedEffects, NewGravityEffects, NewGrid), !.

applyGravity([], Grid, _, UpdatedEffects, UpdatedEffects, Grid).

% ------------------------------------------------------------------------------
% moveColumnUpToPosition(+Position: integer, +NumColumns: integer, +PrevGrid: list, -NewGrid: list)
%
% Moves blocks up in the column containing Position until no further upward movement
% is possible. Updates the grid by moving each block to the highest empty position
% above it, setting the original position to '-'.
% ------------------------------------------------------------------------------
moveColumnUpToPosition(Position, NumColumns, PrevGrid, Acc, PositionsMovedUp, NewGrid) :-
  PositionToMoveUp is Position + NumColumns,
  PositionToMoveUp =< 34,
  nth0(PositionToMoveUp, PrevGrid, Block),
  number(Block),
  insertBlockAtPosition(PrevGrid, Position, Block, UpdatedGrid),
  insertBlockAtPosition(UpdatedGrid, PositionToMoveUp, '-', FinalUpdatedGrid),
  moveColumnUpToPosition(PositionToMoveUp, NumColumns, FinalUpdatedGrid, [Position | Acc], PositionsMovedUp, NewGrid), !.

moveColumnUpToPosition(_, _, PrevGrid, Acc, Acc, PrevGrid).

% ------------------------------------------------------------------------------
% moveBlockUp(+Grid: list, +NumColumns: integer, +CurrentPosition: integer, -FinalPosition: integer)
%
% Finds the highest available position in the same column by moving up from CurrentPosition
% until no further upward movement is possible (i.e., hits a non-empty tile or grid boundary).
% ------------------------------------------------------------------------------
moveBlockUp(Grid, NumColumns, CurrentPosition, FinalPosition) :-
  UpPosition is CurrentPosition - NumColumns,
  UpPosition >= 0,
  nth0(UpPosition, Grid, '-'), !,
  moveBlockUp(Grid, NumColumns, UpPosition, FinalPosition), !.

moveBlockUp(_, _, CurrentPosition, CurrentPosition).

% ------------------------------------------------------------------------------
% maxNumber(+GridNumbers: list(number), -MaxValue: number)
%
% Finds the maximum number in a non-empty list of numbers.
% Iterates through the list using findMaxNumber/3 to compare and update the maximum.
% ------------------------------------------------------------------------------
maxNumber([Head | Tail], MaxValue) :- 
  findMaxNumber(Tail, Head, MaxValue).

% ------------------------------------------------------------------------------
% findMaxNumber(+Remaining: list(number), +CurrentMax: number, -MaxValue: number)
%
% Helper predicate for maxNumber/2. Iterates through the list, updating the maximum
% value when a larger number is found. Returns CurrentMax when the list is empty.
% ------------------------------------------------------------------------------
findMaxNumber([Head | Tail], CurrentMax, MaxValue) :-
  Head > CurrentMax, !,
  findMaxNumber(Tail, Head, MaxValue), !.

findMaxNumber([_ | Tail], CurrentMax, MaxValue) :- 
  findMaxNumber(Tail, CurrentMax, MaxValue), !.

findMaxNumber([], MaxValue, MaxValue).

% ------------------------------------------------------------------------------
% randomBlockRangeLimits(+GridMax: number, -MinRange: number, -MaxRange: number)
%
% Determines the valid range for generating random blocks based on the maximum number
% in the grid. Uses predefined ranges for specific maximum values (2, 4, 8, 16, 32, 64,
% 128, 256, 512, 1024, 2048, 4096, 8192) or calculates dynamic ranges for others.
% Returns MinRange and MaxRange as powers of two.
% ------------------------------------------------------------------------------
randomBlockRangeLimits(GridMax, 2, 4) :- 
  member(GridMax, [2, 4, 8]), !.
randomBlockRangeLimits(16, 2, 8) :- !.
randomBlockRangeLimits(32, 2, 16) :- !.
randomBlockRangeLimits(64, 2, 32) :- !.
randomBlockRangeLimits(GridMax, 2, 64) :- 
  member(GridMax, [128, 256, 512]), !.
randomBlockRangeLimits(1024, 4, 128) :- !.
randomBlockRangeLimits(2048, 8, 256) :- !.
randomBlockRangeLimits(GridMax, 16, 512) :- 
  member(GridMax, [4096, 8192]), !.

randomBlockRangeLimits(GridMax, MinRange, MaxRange) :-
  calculateMaxRangeLimit(GridMax, MaxRange),
  calculateMinRangeLimit(MaxRange, MinRange).

% ------------------------------------------------------------------------------
% calculateMaxRangeLimit(+GridMax: number, -MaxRange: number)
%
% Calculates the maximum range limit for random block generation by dividing the
% grid's maximum number by 16. Ensures the range is suitable for block generation.
% ------------------------------------------------------------------------------
calculateMaxRangeLimit(GridMax, MaxRange) :- 
  MaxRange is GridMax // 16.

% ------------------------------------------------------------------------------
% calculateMinRangeLimit(+MaxRange: number, -MinRange: number)
%
% Calculates the minimum range limit for random block generation by dividing the
% maximum range by 32. Ensures a reasonable lower bound for block values.
% ------------------------------------------------------------------------------
calculateMinRangeLimit(MaxRange, MinRange) :- 
  MinRange is MaxRange // 32.

% ------------------------------------------------------------------------------
% generateBlockOptions(+Start: number, +End: number, -BlockOptions: list(number))
%
% Generates a list of powers of two from Start to End (inclusive) for use as possible
% random block values. Returns an empty list if Start exceeds End.
% ------------------------------------------------------------------------------
generateBlockOptions(Start, End, []) :- 
  Start > End, !.

generateBlockOptions(Start, End, [Start | Rest]) :-
  Next is Start * 2,
  generateBlockOptions(Next, End, Rest).