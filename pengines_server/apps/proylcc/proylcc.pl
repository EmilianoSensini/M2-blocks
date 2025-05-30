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
% effects until no more merges occur.
% ------------------------------------------------------------------------------
processMergeEffects(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, GridAfterCollisions) :-
  immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, PreliminarEffects, [], FinalBlocksToApplyGravity, GridAfterCollisions),
  applyGravityEffects(GridAfterCollisions, NumColumns, FinalBlocksToApplyGravity, GravityEffects),
  append(PreliminarEffects, GravityEffects, FinalEffects), !.

% ------------------------------------------------------------------------------
% immediateCollisions(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, +AccumulatedEffects: list, -FinalEffects: list, +AccumalatedBlocksToApplyGravity: list, -FinalBlocksToApplyGravity: list, -GridAfterCollisions: list)
%
% Checks for adjacent blocks (up, left, right, down) with the same value as Block at InsertPosition
% and processes merges. Updates the grid, accumulates effects, and tracks positions requiring gravity.
% Handles 16 cases for all possible combinations of adjacent blocks (2^4 for up, left, right, down).
% Each case calculates points, clears merged positions, inserts the new block, and recursively
% checks for further merges. The base case handles no matches.
% ------------------------------------------------------------------------------
% Case 1: All four adjacent positions (up, left, right, down) match Block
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
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 4),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition, LeftAdjacentPosition, RightAdjacentPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition, RightAdjacentPosition, DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 2: Up, left, right match Block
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

% Case 3: Up, left, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  getLeftAdjacentPosition(InsertPosition, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 3),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition, LeftAdjacentPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition, DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 4: Up, right, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  getRightAdjacentPosition(InsertPosition, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 3),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition, RightAdjacentPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [RightAdjacentPosition, DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 5: Left, right, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getLeftAdjacentPosition(InsertPosition, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  getRightAdjacentPosition(InsertPosition, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 3),
  clearPositions(Grid, [InsertPosition, LeftAdjacentPosition, RightAdjacentPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition, RightAdjacentPosition, DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 6: Up, left match Block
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

% Case 7: Up, right match Block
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

% Case 8: Up, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getUpperAdjacentPosition(InsertPosition, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 2),
  clearPositions(Grid, [InsertPosition, UpperAdjacentPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, UpperAdjacentPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, UpperAdjacentPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 9: Left, right match Block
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
  clearPositions(Grid, [InsertPosition, LeftAdjacentPosition, RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition, RightAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 10: Left, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getLeftAdjacentPosition(InsertPosition, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 2),
  clearPositions(Grid, [InsertPosition, LeftAdjacentPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [LeftAdjacentPosition, DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 11: Right, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getRightAdjacentPosition(InsertPosition, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 2),
  clearPositions(Grid, [InsertPosition, RightAdjacentPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [RightAdjacentPosition, DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 12: Only up matches Block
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

% Case 13: Only left matches Block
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

% Case 14: Only right matches Block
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

% Case 15: Only down matches Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions) :-
  getDownAdjacentPosition(InsertPosition, NumColumns, DownAdjacentPosition),
  nth0(DownAdjacentPosition, Grid, ValueDownAdjacentPosition),
  number(ValueDownAdjacentPosition),
  ValueDownAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [InsertPosition, DownAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, InsertPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  append(AccumulatedEffects, [effect(GridAfterInsert, Payload)], UpdatedEffects),
  append(AccumalatedBlocksToApplyGravity, [DownAdjacentPosition], UpdatedBlocksToApplyGravity),
  immediateCollisions(GridAfterInsert, NumColumns, InsertPosition, Points, UpdatedEffects, FinalEffects, UpdatedBlocksToApplyGravity, FinalBlocksToApplyGravity, GridAfterCollisions), !.

% Case 16: No adjacent positions match Block (base case)
immediateCollisions(Grid, _, InsertPosition, Block, AccumulatedEffects, FinalEffects, AccumalatedBlocksToApplyGravity, AccumalatedBlocksToApplyGravity, GridAfterInsert) :-
  insertBlockAtPosition(Grid, InsertPosition, Block, GridAfterInsert),
  append(AccumulatedEffects, [effect(GridAfterInsert, [])], FinalEffects), !.

% ------------------------------------------------------------------------------
% getAvailablePosition(+Grid: list, +NumColumns: integer, +CurrentPosition: integer, -InsertPosition: integer)
%
% Finds the first available (empty, '-') position in the specified column.
% ------------------------------------------------------------------------------
getAvailablePosition(_, _, CurrentPosition, -1) :- 
  CurrentPosition >= 35, !.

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
% Returns the position directly above the given Position in the same column.
% ------------------------------------------------------------------------------
getUpperAdjacentPosition(Position, NumColumns, Up) :-
  Up is Position - NumColumns,
  Up >= 0.

% ------------------------------------------------------------------------------
% getLeftAdjacentPosition(+Position: integer, +NumColumns: integer, -Left: integer)
%
% Returns the position to the left of the given Position, if not at the left edge.
% ------------------------------------------------------------------------------
getLeftAdjacentPosition(Position, NumColumns, Left) :-
  Position mod NumColumns =\= 0,
  Left is Position - 1.

% ------------------------------------------------------------------------------
% getRightAdjacentPosition(+Position: integer, +NumColumns: integer, -Right: integer)
%
% Returns the position to the right of the given Position, if not at the right edge.
% ------------------------------------------------------------------------------
getRightAdjacentPosition(Position, NumColumns, Right) :-
  (Position + 1) mod NumColumns =\= 0,
  Right is Position + 1.

% ------------------------------------------------------------------------------
% getDownAdjacentPosition(+Position: integer, +NumColumns: integer, -Down: integer)
%
% Returns the position directly below the given Position in the same column, if within bounds.
% ------------------------------------------------------------------------------
getDownAdjacentPosition(Position, NumColumns, Down) :-
  Down is Position + NumColumns,
  Down =< 34.

% ------------------------------------------------------------------------------
% insertBlockAtPosition(+Grid: list, +Position: integer, +NewElement: any, -UpdatedGrid: list)
%
% Inserts NewElement at the specified Position in the grid.
% ------------------------------------------------------------------------------
insertBlockAtPosition(Grid, Position, NewElement, UpdatedGrid) :-
  length(Left, Position),
  append(Left, [_ | Right], Grid),
  append(Left, [NewElement | Right], UpdatedGrid), !.

% ------------------------------------------------------------------------------
% buildEffectPayload(+Grid: list, +Block: number, -Payload: list)
%
% Constructs the payload for an effect.
% ------------------------------------------------------------------------------
buildEffectPayload(Grid, Block, []) :- 
  member(Block, Grid), !.
buildEffectPayload(_, Block, [newBlock(Block)]).

% ------------------------------------------------------------------------------
% calculateMergePoints(+ConnectedPositions: list(integer), +Block: number, -Points: number)
%
% Calculates points for merging connected blocks.
% ------------------------------------------------------------------------------
calculateMergePoints([_], Block, Block) :- !.

calculateMergePoints(ConnectedPositions, Block, Points) :-
  length(ConnectedPositions, Count),
  Exponent is Count - 1,
  Points is Block * (2 ** Exponent).

% ------------------------------------------------------------------------------
% clearPositions(+Grid: list, +Positions: list(integer), -ClearedGrid: list)
%
% Replaces the specified positions in the grid with '-'.
% ------------------------------------------------------------------------------
clearPositions(Grid, [], Grid).

clearPositions(Grid, [Head | Tail], FinalGrid) :-
  insertBlockAtPosition(Grid, Head, '-', TempGrid),
  clearPositions(TempGrid, Tail, FinalGrid).

% ------------------------------------------------------------------------------
% applyGravityEffects(+GridAfterCollisions: list, +NumColumns: integer, +BlocksToApplyGravity: list, -GravityEffects: list)
%
% Applies gravity to the specified positions.
% ------------------------------------------------------------------------------
applyGravityEffects(GridAfterCollisions, NumColumns, BlocksToApplyGravity, GravityEffects) :-
  applyGravityToTheGrid(GridAfterCollisions, NumColumns, BlocksToApplyGravity, GravityEffects).

% ------------------------------------------------------------------------------
% applyGravityToTheGrid(+Grid: list, +NumColumns: integer, +BlocksToApplyGravity: list, -GravityEffects: list)
%
% Iterates through BlocksToApplyGravity, applying gravity to each column.
% ------------------------------------------------------------------------------
applyGravityToTheGrid(_, _, [], []).

applyGravityToTheGrid(Grid, NumColumns, [H | T], FinalGravityEffects) :-
  moveColumnUpToPositionRecursively(H, NumColumns, Grid, FinalGrid, [], NewEffects, [], BlocksToApplyGravity),
  append(BlocksToApplyGravity, T, BlocksToApplyGravityAfterMovingCol),
  applyGravityToTheGrid(FinalGrid, NumColumns, BlocksToApplyGravityAfterMovingCol, RestEffects),
  append(NewEffects, RestEffects, FinalGravityEffects), !.

moveColumnUpToPositionRecursively(Position, NumColumns, Grid, FinalGrid, AccEffects, NewEffects, AccBlocks, BlocksToApplyGravityAfterMovingCol) :-
  moveColumnUpToPosition(Position, NumColumns, Grid, AccEffects, PositionsMovedUp, NewGrid),
  append(AccEffects, [effect(NewGrid, [])], NewAcc),
  checkMerges(NewGrid, NumColumns, PositionsMovedUp, NewAcc, InnnerEffects, InnerGrid,[], BlocksToApplyGravity),
  append(BlocksToApplyGravity, AccBlocks, NewAccBlocks),
  getPosLastNumberInCol(InnerGrid, NumColumns, Position, Last),
  firstBlankSpace(InnerGrid, NumColumns, Position, Blank),
  Blank >= 0,
  Blank < Last,
  moveColumnUpToPositionRecursively(Blank, NumColumns, InnerGrid, FinalGrid, InnnerEffects, NewEffects, NewAccBlocks, BlocksToApplyGravityAfterMovingCol), !.

moveColumnUpToPositionRecursively(Position, NumColumns, Grid, FinalGrid, AccEffects, NewEffects, AccBlocks, BlocksToApplyGravityAfterMovingCol) :-
  moveColumnUpToPosition(Position, NumColumns, Grid, AccEffects, PositionsMovedUp, NewGrid),
  append(AccEffects, [effect(NewGrid, [])], NewAcc),
  checkMerges(NewGrid, NumColumns, PositionsMovedUp, NewAcc, NewEffects, FinalGrid, [], BlocksToApplyGravity),
  append(BlocksToApplyGravity, AccBlocks, BlocksToApplyGravityAfterMovingCol).

getPosLastNumberInCol(_, _, Position, -1) :- Position >= 35, !.

getPosLastNumberInCol(Grid, _, Position, Res) :-
  nth0(Position, Grid, '-'),
  Res is Position, !.

getPosLastNumberInCol(Grid, NumColumns, Position, Res) :-
  NextPos is Position + NumColumns,
  getPosLastNumberInCol(Grid, NumColumns, NextPos, Res).

firstBlankSpace(_, _, Position, -1) :- Position >= 35, !.

firstBlankSpace(Grid, _, Position, Res) :-
  nth0(Position, Grid, Blank),
  Blank == '-', 
  Res is Position, !.

firstBlankSpace(Grid, NumColumns, Position, Res) :-
  NewPos is Position + NumColumns,
  firstBlankSpace(Grid, NumColumns, NewPos, Res).


extractCol(_, _, Pos, []) :- Pos >= 35.
extractCol(Grid, NumColumns, Pos, [Block | Col]) :-
  nth0(Pos, Grid, Block),
  NextPos is Pos + NumColumns,
  extractCol(Grid, NumColumns, NextPos, Col).

checkMerges(NewGrid, _, [], Effects, Effects, NewGrid, Acc, Acc).

checkMerges(NewGrid, NumColumns, [H | T], Effects, NewEffects, FinalGrid, Acc, BlocksToApplyGravityAfterMovingCol) :-
  adjacentCollisions(NewGrid, NumColumns, H, Effects, EffectsOfBlock, TempGrid, BlocksRemoved),
  append(BlocksRemoved, Acc, NewAcc),
  checkMerges(TempGrid, NumColumns, T, EffectsOfBlock, NewEffects, FinalGrid, NewAcc, BlocksToApplyGravityAfterMovingCol).

% Case 1: Up, left, and right match Block (provided)
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [UpperAdjacentPosition, LeftAdjacentPosition, RightAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getUpperAdjacentPosition(Position, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  getLeftAdjacentPosition(Position, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  getRightAdjacentPosition(Position, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 3),
  clearPositions(Grid, [UpperAdjacentPosition, LeftAdjacentPosition, RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, FinalGrid),
  buildEffectPayload(Grid, Points, Payload),
  append(CurrentEffects, [effect(FinalGrid, Payload)], FinalEffects), !.


% Case 4: Left and right match Block (provided)
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [LeftAdjacentPosition, RightAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getLeftAdjacentPosition(Position, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  getRightAdjacentPosition(Position, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 2),
  clearPositions(Grid, [LeftAdjacentPosition, RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, FinalGrid),
  buildEffectPayload(Grid, Points, Payload),
  append(CurrentEffects, [effect(FinalGrid, Payload)], FinalEffects), !.

% Case 6: Only left matches Block (provided)
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [LeftAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getLeftAdjacentPosition(Position, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [LeftAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, FinalGrid),
  buildEffectPayload(Grid, Points, Payload),
  append(CurrentEffects, [effect(FinalGrid, Payload)], FinalEffects), !.

% Case 7: Only right matches Block (provided)
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [RightAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getRightAdjacentPosition(Position, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, FinalGrid),
  buildEffectPayload(Grid, Points, Payload),
  append(CurrentEffects, [effect(FinalGrid, Payload)], FinalEffects), !.

% Case 5: Only up matches Block
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [UpperAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getUpperAdjacentPosition(Position, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [UpperAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, FinalGrid),
  buildEffectPayload(Grid, Points, Payload),
  append(CurrentEffects, [effect(FinalGrid, Payload)], FinalEffects), !.

% Case 8: No adjacent matches (provided)
adjacentCollisions(Grid, _, _, CurrentEffects, CurrentEffects, Grid, []).

% ------------------------------------------------------------------------------
% moveColumnUpToPosition(+Position: integer, +NumColumns: integer, +PrevGrid: list, -NewGrid: list)
%
% Moves blocks up in the column containing Position.
% ------------------------------------------------------------------------------
moveColumnUpToPosition(Position, NumColumns, PrevGrid, Acc, PositionsMovedUp, NewGrid) :-
  PositionToMoveUp is Position + NumColumns,
  PositionToMoveUp =< 34,
  nth0(PositionToMoveUp, PrevGrid, Block),
  number(Block),
  insertBlockAtPosition(PrevGrid, Position, Block, UpdatedGrid),
  insertBlockAtPosition(UpdatedGrid, PositionToMoveUp, '-', FinalUpdatedGrid),
  append(Acc, [Position], UpdatedAcc),
  moveColumnUpToPosition(PositionToMoveUp, NumColumns, FinalUpdatedGrid, UpdatedAcc, PositionsMovedUp, NewGrid), !.

moveColumnUpToPosition(_, _, PrevGrid, Acc, Acc, PrevGrid).

% ------------------------------------------------------------------------------
% moveBlockUp(+Grid: list, +NumColumns: integer, +CurrentPosition: integer, -FinalPosition: integer)
%
% Finds the highest available position in the same column.
% ------------------------------------------------------------------------------
moveBlockUp(Grid, NumColumns, CurrentPosition, FinalPosition) :-
  UpPosition is CurrentPosition - NumColumns,
  UpPosition >= 0,
  nth0(UpPosition, Grid, '-'),
  moveBlockUp(Grid, NumColumns, UpPosition, FinalPosition), !.

moveBlockUp(_, _, CurrentPosition, CurrentPosition).

% ------------------------------------------------------------------------------
% maxNumber(+GridNumbers: list(number), -MaxValue: number)
%
% Finds the maximum number in a non-empty list of numbers.
% ------------------------------------------------------------------------------
maxNumber([Head | Tail], MaxValue) :- 
  findMaxNumber(Tail, Head, MaxValue).

% ------------------------------------------------------------------------------
% findMaxNumber(+Remaining: list(number), +CurrentMax: number, -MaxValue: number)
%
% Helper predicate for maxNumber/2.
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
% Determines the valid range for generating random blocks.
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
% Calculates the maximum range limit for random block generation.
% ------------------------------------------------------------------------------
calculateMaxRangeLimit(GridMax, MaxRange) :- 
  MaxRange is GridMax // 16.

% ------------------------------------------------------------------------------
% calculateMinRangeLimit(+MaxRange: number, -MinRange: number)
%
% Calculates the minimum range limit for random block generation.
% ------------------------------------------------------------------------------
calculateMinRangeLimit(MaxRange, MinRange) :- 
  MinRange is MaxRange // 32.

% ------------------------------------------------------------------------------
% generateBlockOptions(+Start: number, +End: number, -BlockOptions: list(number))
%
% Generates a list of powers of two from Start to End.
% ------------------------------------------------------------------------------
generateBlockOptions(Start, End, []) :- 
  Start > End, !.

generateBlockOptions(Start, End, [Start | Rest]) :-
  Next is Start * 2,
  generateBlockOptions(Next, End, Rest).