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

% ------------------------------------------------------------------------------
% shoot(+Grid: list(any), +NumColumns: integer, +Column: integer, +Block: number, -Effects: list)
%
% Simulates inserting a block into a specified column of the grid. Returns a list of
% effects describing the grid state after insertion and any subsequent merges or
% gravity effects.
% ------------------------------------------------------------------------------
shoot(Grid, NumColumns, Column, Block, Effects) :-
  insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertPosition, UpdatedGrid),!,
  buildEffectPayload(Grid, Block, Payload),
  processMergeEffects(UpdatedGrid, NumColumns, InsertPosition, Block, [effect(UpdatedGrid, Payload)], Effects, _).

shoot(Grid, NumColumns, Column, Block, Effects) :-
  insertBlockIntoFullColumn(Grid, NumColumns, Column, Block, InsertPosition, NewBlock, UpdatedGrid),
  buildEffectPayload(UpdatedGrid, NewBlock, Payload),
  processMergeEffects(UpdatedGrid, NumColumns, InsertPosition, NewBlock, [effect(UpdatedGrid, Payload)], Effects, _).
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

insertBlockIntoFullColumn(Grid, NumColumns, Column, Block, InsertPosition, NewBlock, UpdatedGrid):-
   isFullColumn(Grid, NumColumns, Column),
  LastPositionInColumn is Column + (6 * NumColumns),
  nth0(LastPositionInColumn, Grid, Block),
  InsertPosition is LastPositionInColumn,
  NewBlock is Block * 2,
  insertBlockAtPosition(Grid, LastPositionInColumn, NewBlock, UpdatedGrid).
isFullColumn(Grid, NumColumns, Column):-
  findall(Position, (between(0, 6, Row), Position is Row * NumColumns + Column, nth0(Position, Grid, Block), Block \= '-'), Positions),
  length(Positions, Length),
  Length >= 7.

% ------------------------------------------------------------------------------
% processMergeEffects(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, +AccumulatedEffects: list, -FinalEffects: list)
%
% Processes effects after inserting a block. Checks for connected blocks of the same
% value, merges them if found, applies gravity, and recursively processes further
% effects until no more merges occur.
% ------------------------------------------------------------------------------
processMergeEffects(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, GridAfterCollisions) :-
  immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, PreliminarEffects, [], FinalBlocksToApplyGravity, GridAfterCollisions),
  applyGravityToTheGrid(GridAfterCollisions, NumColumns, FinalBlocksToApplyGravity, PreliminarEffects, FinalEffects).

% ------------------------------------------------------------------------------
% immediateCollisions(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, 
%                    +AccumulatedEffects: list, -FinalEffects: list, 
%                    +AccumulatedBlocks: list, -FinalBlocks: list, -GridAfterCollisions: list)
%
% Verifica bloques adyacentes (arriba, izquierda, derecha, abajo) que coinciden con Block en InsertPosition.
% Procesa fusiones, actualiza el grid, acumula efectos y rastrea posiciones para gravedad.
% Maneja 16 casos para todas las combinaciones de adyacentes (2^4).
% ------------------------------------------------------------------------------
% Case 1: All four adjacent positions (up, left, right, down) match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [upper, left, right, down], [UpperPos, LeftPos, RightPos, DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos, LeftPos, RightPos, DownPos], 
               UpperPos, [LeftPos, RightPos, DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 2: Up, left, right match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [upper, left, right], [UpperPos, LeftPos, RightPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos, LeftPos, RightPos], 
               UpperPos, [LeftPos, RightPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 3: Up, left, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [upper, left, down], [UpperPos, LeftPos, DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos, LeftPos, DownPos], 
               UpperPos, [LeftPos, DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 4: Up, right, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [upper, right, down], [UpperPos, RightPos, DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos, RightPos, DownPos], 
               UpperPos, [RightPos, DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 5: Left, right, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [left, right, down], [LeftPos, RightPos, DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [LeftPos, RightPos, DownPos], 
               InsertPosition, [LeftPos, RightPos, DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 6: Up, left match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [upper, left], [UpperPos, LeftPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos, LeftPos], 
               UpperPos, [LeftPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 7: Up, right match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [upper, right], [UpperPos, RightPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos, RightPos], 
               UpperPos, [RightPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 8: Up, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [upper, down], [UpperPos, DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos, DownPos], 
               UpperPos, [DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 9: Left, right match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [left, right], [LeftPos, RightPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [LeftPos, RightPos], 
               InsertPosition, [LeftPos, RightPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 10: Left, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [left, down], [LeftPos, DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [LeftPos, DownPos], 
               InsertPosition, [LeftPos, DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 11: Right, down match Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, 
                 [right, down], [RightPos, DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [RightPos, DownPos], 
               InsertPosition, [RightPos, DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 12: Only up matches Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, [upper], [UpperPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [UpperPos], 
               UpperPos, [], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 13: Only left matches Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, [left], [LeftPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [LeftPos], 
               InsertPosition, [LeftPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 14: Only right matches Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, [right], [RightPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [RightPos], 
               InsertPosition, [RightPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 15: Only down matches Block
immediateCollisions(Grid, NumColumns, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, [down], [DownPos]),
  processMerge(Grid, NumColumns, InsertPosition, Block, [DownPos], 
               InsertPosition, [DownPos], AccumulatedEffects, FinalEffects, 
               AccumulatedBlocks, FinalBlocks, GridAfterCollisions), !.

% Case 16: No adjacent positions match Block (base case)
immediateCollisions(Grid, _, InsertPosition, Block, AccumulatedEffects, FinalEffects, 
                    AccumulatedBlocks, AccumulatedBlocks, GridAfterInsert) :-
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
buildEffectPayload(Grid, Block, [newBlock(Block)]) :-
    include(number, Grid, Numbers),
    Numbers \= [],
    \+ member(Block, Numbers),
    max_list(Numbers, Max),
    Block > Max, !.
buildEffectPayload(_, _, []).

%-------------------------------------------------------------------------------
createPayloadEffects(Grid, _, Payload, Grid, PayloadEffects):-
  Payload = [], 
  PayloadEffects = [effect(Grid, [])],!.
createPayloadEffects(Grid, NumColumns, Payload, LastGrid, FinalEffects):-
  FirstEffect = effect(Grid, Payload),
  removeSmallestIfNewBlock(Grid, NumColumns, Payload, PayloadEffects),
  extractLastGridInEffectsList(PayloadEffects, LastGrid),
  append([FirstEffect], PayloadEffects, FinalEffects).
%-------------------------------------------------------------------------------
removeSmallestIfNewBlock(_, _, Payload,[]):-
  Payload=[],!.
removeSmallestIfNewBlock(_, _, Payload,[]):-
  Payload==[newBlock(Number)],
   member(Number,[2, 4, 8, 16, 32, 64, 128, 256, 512]),!.
  
removeSmallestIfNewBlock(Grid, NumColumns, Payload,Effects):-
  Payload=[newBlock(1024)],
  removeNumberFromGrid(Grid, NumColumns,2,Effects),!.

removeSmallestIfNewBlock(Grid, NumColumns, Payload,Effects):-
  Payload=[newBlock(2048)],
  removeNumberFromGrid(Grid, NumColumns,4,Effects),!.

removeSmallestIfNewBlock(Grid, NumColumns, Payload,Effects):-
  Payload=[newBlock(4096)],
  removeNumberFromGrid(Grid, NumColumns,8,Effects),!.

removeSmallestIfNewBlock(_, _, Payload,[]):-
  Payload=[newBlock(8192)],!.

removeSmallestIfNewBlock(Grid, NumColumns, Payload,Effects):-
  Payload=[newBlock(number)],
  removeNumberFromGrid(Grid, NumColumns,8,Effects),!.

removeSmallestIfNewBlock(Grid, NumColumns, Payload,Effects):-
  Payload=[newBlock(Number)],
  NumberToRemove is Number // 1024,
  removeNumberFromGrid(Grid, NumColumns,NumberToRemove,Effects),!.
%-------------------------------------------------------------------------------

removeNumberFromGrid(Grid, NumColumns, Number, FinalEffects) :-
  findall(Position, (nth0(Position, Grid, Number), Position < 35), Positions),
  clearPositions(Grid, Positions, ClearedGrid),
  filter_unique_columns(Positions, NumColumns,[], UniqueColumns),
  applyGravityToTheGrid(ClearedGrid, NumColumns, UniqueColumns,[], Effects),
  append([effect(ClearedGrid, [])],Effects, FinalEffects).
% ------------------------------------------------------------------------------
% calculateMergePoints(+ConnectedPositions: list(integer), +Block: number, -Points: number)
%
% Calculates points for merging connected blocks.
% ------------------------------------------------------------------------------
calculateMergePoints(ConnectedPositions, Block, Points) :-
  length(ConnectedPositions, Exponent),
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
% applyGravityToTheGrid(+Grid: list, +NumColumns: integer, +ColumnsToApplyGravity: list, -GravityEffects: list)
%
% Iterates through ColumnsToApplyGravity, applying gravity to each column.
% ------------------------------------------------------------------------------
applyGravityToTheGrid(_, _, [], AccumulatedGravityEffects, AccumulatedGravityEffects) :- !.

applyGravityToTheGrid(Grid, NumColumns, [Column | AccumulatedColumnsToApplyGravity], AccumulatedGravityEffects, FinalGravityEffects) :-
  moveColumnUpToTheTop(Column, NumColumns, Grid, FinalGrid, AccumulatedGravityEffects, NewAccumulatedGravityEffects, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity),
  applyGravityToTheGrid(FinalGrid, NumColumns, NewColumnsToApplyGravity, NewAccumulatedGravityEffects, FinalGravityEffects), !.



%REVEER - INEFICIENTE (COPIA EL TABLERO DOS VECES EN ALGUNOS CASOS)
moveColumnUpToTheTop(Column, NumColumns, Grid, FinalGrid, AccumulatedGravityEffects, FinalAccumulatedGravityEffects, AccumulatedColumnsToApplyGravity, FinalColumnsToApplyGravity) :-
  moveBlocksOfColumnUp(Grid, Column, NumColumns, NewGrid),
  append(AccumulatedGravityEffects, [effect(NewGrid, [])], NewAccumulatedGravityEffects),
  checkMerges(NewGrid, NumColumns, Column, NewAccumulatedGravityEffects, InnnerEffects, InnerGrid, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity),
  length(AccumulatedColumnsToApplyGravity, L1),
  length(NewColumnsToApplyGravity, L2), 
  L2 > L1, !,
  moveColumnUpToTheTop(Column, NumColumns, InnerGrid, FinalGrid, InnnerEffects, FinalAccumulatedGravityEffects, NewColumnsToApplyGravity, FinalColumnsToApplyGravity).

moveColumnUpToTheTop(Column, NumColumns, Grid, InnerGrid, AccumulatedGravityEffects, InnnerEffects, AccumulatedColumnsToApplyGravity, AccumulatedColumnsToApplyGravity) :-
  moveBlocksOfColumnUp(Grid, Column, NumColumns, NewGrid),
  append(AccumulatedGravityEffects, [effect(NewGrid, [])], NewAccumulatedGravityEffects),
  checkMerges(NewGrid, NumColumns, Column, NewAccumulatedGravityEffects, InnnerEffects, InnerGrid, AccumulatedColumnsToApplyGravity, _).

moveBlocksOfColumnUp(Grid, Column, NumColumns, FinalGrid) :-
  extractBlocks(Grid, NumColumns, Column, Blocks),
  insertBlocks(Grid, NumColumns, Blocks, Column, FinalGrid).

extractBlocks(Grid, NumColumns, StartPosition, Blocks) :-
  extractBlocksRecursive(Grid, NumColumns, StartPosition, [], ReversedBlocks),
  reverse(ReversedBlocks, Blocks).

extractBlocksRecursive(_, _, Position, Acc, Acc) :-
  Position >= 35, !.

extractBlocksRecursive(Grid, NumColumns, Position, Acc, Result) :-
  nth0(Position, Grid, Block),
  number(Block), !,
  NewPosition is Position + NumColumns,
  extractBlocksRecursive(Grid, NumColumns, NewPosition, [Block | Acc], Result).

extractBlocksRecursive(Grid, NumColumns, Position, Acc, Result) :-
  NewPosition is Position + NumColumns,
  extractBlocksRecursive(Grid, NumColumns, NewPosition, Acc, Result).

insertBlocks(Grid, _, [], InsertPosition, Grid) :- InsertPosition >= 35, !.

insertBlocks(Grid, NumColumns, [], InsertPosition, FinalGrid) :- 
  insertBlockAtPosition(Grid, InsertPosition, '-', UpdatedGrid), 
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(UpdatedGrid, NumColumns, [], NewInsertPosition, FinalGrid), !.

insertBlocks(Grid, NumColumns, [Block | RestOfBlocks], InsertPosition, FinalGrid) :-
  insertBlockAtPosition(Grid, InsertPosition, Block, UpdatedGrid),
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(UpdatedGrid, NumColumns, RestOfBlocks, NewInsertPosition, FinalGrid), !.

checkMerges(Grid, _, Position, Effects, Effects, Grid, AccumulatedColumnsToApplyGravity, AccumulatedColumnsToApplyGravity) :- 
  Position >= 35, !.

checkMerges(Grid, NumColumns, Position, Effects, NewEffects, FinalGrid, AccumulatedColumnsToApplyGravity, FinalColumnsToApplyGravity) :-
  nth0(Position, Grid, Block),
  number(Block),
  adjacentCollisions(Grid, NumColumns, Position, Effects, EffectsOfBlock, NewGrid, DeletedBlocks),
  filter_unique_columns_start(DeletedBlocks, NumColumns, AccumulatedColumnsToApplyGravity, FilteredRest),
  NextPosition is Position + NumColumns,
  checkMerges(NewGrid, NumColumns, NextPosition, EffectsOfBlock, NewEffects, FinalGrid, FilteredRest, FinalColumnsToApplyGravity), !.

checkMerges(Grid, NumColumns, Position, Effects, NewEffects, FinalGrid, AccumulatedColumnsToApplyGravity, FinalColumnsToApplyGravity) :-
  NextPosition is Position + 35,
  checkMerges(Grid, NumColumns, NextPosition, Effects, NewEffects, FinalGrid, AccumulatedColumnsToApplyGravity, FinalColumnsToApplyGravity), !.

%%% --------------- READAPTAR COMO IMMEDIATECOLISSIONS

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
  insertBlockAtPosition(ClearedGrid, Position, Points, PreliminarGrid),
  buildEffectPayload(Grid, Points, Payload),
  createPayloadEffects(PreliminarGrid, NumColumns, Payload, FinalGrid, PayloadEffects),
  append(CurrentEffects, PayloadEffects, FinalEffects),!.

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
  insertBlockAtPosition(ClearedGrid, Position, Points, PreliminarGrid),
  buildEffectPayload(Grid, Points, Payload),
  createPayloadEffects(PreliminarGrid, NumColumns, Payload, FinalGrid, PayloadEffects),
  append(CurrentEffects, PayloadEffects, FinalEffects),!.

% Case 6: Only left matches Block (provided)
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [LeftAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getLeftAdjacentPosition(Position, NumColumns, LeftAdjacentPosition),
  nth0(LeftAdjacentPosition, Grid, ValueLeftAdjacentPosition),
  number(ValueLeftAdjacentPosition),
  ValueLeftAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [LeftAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, PreliminarGrid),
  buildEffectPayload(Grid, Points, Payload),
  createPayloadEffects(PreliminarGrid, NumColumns, Payload, FinalGrid, PayloadEffects),
  append(CurrentEffects, PayloadEffects, FinalEffects),!.

% Case 7: Only right matches Block (provided)
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [RightAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getRightAdjacentPosition(Position, NumColumns, RightAdjacentPosition),
  nth0(RightAdjacentPosition, Grid, ValueRightAdjacentPosition),
  number(ValueRightAdjacentPosition),
  ValueRightAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [RightAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, PreliminarGrid),
  buildEffectPayload(Grid, Points, Payload),
  createPayloadEffects(PreliminarGrid, NumColumns, Payload, FinalGrid, PayloadEffects),
  append(CurrentEffects, PayloadEffects, FinalEffects),!.

% Case 5: Only up matches Block
adjacentCollisions(Grid, NumColumns, Position, CurrentEffects, FinalEffects, FinalGrid, [UpperAdjacentPosition]) :-
  nth0(Position, Grid, Block),
  getUpperAdjacentPosition(Position, NumColumns, UpperAdjacentPosition),
  nth0(UpperAdjacentPosition, Grid, ValueUpperAdjacentPosition),
  number(ValueUpperAdjacentPosition),
  ValueUpperAdjacentPosition == Block,
  Points is Block * (2 ** 1),
  clearPositions(Grid, [UpperAdjacentPosition], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, Position, Points, PreliminarGrid),
  buildEffectPayload(Grid, Points, Payload),
  createPayloadEffects(PreliminarGrid, NumColumns, Payload, FinalGrid, PayloadEffects),
  append(CurrentEffects, PayloadEffects, FinalEffects),!.

% Case 8: No adjacent matches (provided)
adjacentCollisions(Grid, _, _, CurrentEffects, CurrentEffects, Grid, []).


% ------------------------------------------------------------------------------
% checkAdjacents(+Grid: list, +NumColumns: integer, +Position: integer, +Block: number, 
%                +Directions: list(atom), -Positions: list(integer))
%
% Verifica las posiciones adyacentes en las direcciones especificadas (upper, left, right, down)
% que coinciden con Block. Unifica las posiciones correspondientes en Positions.
% ------------------------------------------------------------------------------
checkAdjacents(Grid, NumColumns, Position, Block, Directions, Positions) :-
  findall(Pos, (
    member(Dir, Directions),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Directions, Len),
  length(Positions, Len). % Asegura que todas las direcciones especificadas coincidan

% ------------------------------------------------------------------------------
% adj_position(+Direction: atom, +Position: integer, +NumColumns: integer, -AdjPos: integer)
%
% Obtiene la posición adyacente en la dirección especificada.
% ------------------------------------------------------------------------------
adj_position(upper, Position, NumColumns, Up) :- getUpperAdjacentPosition(Position, NumColumns, Up).
adj_position(left, Position, NumColumns, Left) :- getLeftAdjacentPosition(Position, NumColumns, Left).
adj_position(right, Position, NumColumns, Right) :- getRightAdjacentPosition(Position, NumColumns, Right).
adj_position(down, Position, NumColumns, Down) :- getDownAdjacentPosition(Position, NumColumns, Down).

% ------------------------------------------------------------------------------
% processMerge(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, 
%              +Matches: list(integer), +NewBlockPosition: integer, +GravityBlocks: list(integer),
%              +AccumulatedEffects: list, -FinalEffects: list, +AccumulatedBlocks: list, 
%              -FinalBlocks: list, -GridAfterCollisions: list)
%
% Procesa la fusión de bloques coincidentes, calcula puntos, limpia posiciones, inserta el nuevo
% bloque, actualiza efectos y bloques para gravedad, y continúa verificando fusiones.
% ------------------------------------------------------------------------------
processMerge(Grid, NumColumns, InsertPosition, Block, Matches, NewBlockPosition, GravityBlocks,
             AccumulatedEffects, FinalEffects, AccumulatedBlocks, FinalBlocks, GridAfterCollisions) :-
  calculateMergePoints(Matches, Block, Points),
  clearPositions(Grid, [InsertPosition | Matches], ClearedGrid),
  insertBlockAtPosition(ClearedGrid, NewBlockPosition, Points, GridAfterInsert),
  buildEffectPayload(Grid, Points, Payload),
  createPayloadEffects(GridAfterInsert, NumColumns, Payload, FinalGrid, PayloadEffects),
  append(AccumulatedEffects, PayloadEffects, UpdatedEffects),
  filter_unique_columns(GravityBlocks, NumColumns, AccumulatedBlocks, UniqueGravityBlocks),
  immediateCollisions(FinalGrid, NumColumns, NewBlockPosition, Points, UpdatedEffects,
                      FinalEffects, UniqueGravityBlocks, FinalBlocks, GridAfterCollisions).


% immediateCollisions(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, 
%                    +AccumulatedEffects: list, -FinalEffects: list, 
%                    +AccumulatedBlocks: list, -FinalBlocks: list, -GridAfterCollisions: list)
%



% Helper para obtener la columna de un bloque
get_column(Position, NumColumns, Column) :-
  Column is Position mod NumColumns.

% ------------------------------------------------------------------------------
% filter_unique_columns(+Blocks: list(integer), +NumColumns: integer, +SeenColumns: list, -FilteredRest: list)
%
% Filters blocks to include only those in unique columns, converting positions to column indices.
% Accumulates unique columns in SeenColumns, appending new ones at the end. Returns SeenColumns
% when the input list is empty, preserving the accumulator.
% ------------------------------------------------------------------------------
filter_unique_columns([], _, SeenColumns, SeenColumns) :- !.

filter_unique_columns([Block|Rest], NumColumns, SeenColumns, FilteredRest) :-
  get_column(Block, NumColumns, Column),
  member(Column, SeenColumns), !,
  filter_unique_columns(Rest, NumColumns, SeenColumns, FilteredRest).

filter_unique_columns([Block|Rest], NumColumns, SeenColumns, FilteredRest) :-
  get_column(Block, NumColumns, Column),
  append(SeenColumns, [Column], NewSeenColumns),
  filter_unique_columns(Rest, NumColumns, NewSeenColumns, FilteredRest), !.

% ------------------------------------------------------------------------------
% filter_unique_columns_start(+Blocks: list(integer), +NumColumns: integer, +SeenColumns: list, -FilteredRest: list)
%
% Filters blocks to include only those in unique columns, converting positions to column indices.
% Ensures no duplicates in SeenColumns by removing existing occurrences and adding new columns
% at the start. Returns SeenColumns when the input list is empty, preserving the accumulator.
% ------------------------------------------------------------------------------
filter_unique_columns_start([], _, SeenColumns, SeenColumns) :- !.

filter_unique_columns_start([Block|Rest], NumColumns, SeenColumns, FilteredRest) :-
  get_column(Block, NumColumns, Column),
  member(Column, SeenColumns), !,
  filter_unique_columns_start(Rest, NumColumns, SeenColumns, FilteredRest).

filter_unique_columns_start([Block|Rest], NumColumns, SeenColumns, FilteredRest) :-
  get_column(Block, NumColumns, Column),
  delete(SeenColumns, Column, CleanedSeen),         % elimina duplicados del resto
  append([Column], CleanedSeen, NewSeenColumns),    % agrega nuevo al inicio
  filter_unique_columns_start(Rest, NumColumns, NewSeenColumns, FilteredRest), !.


% Extracts the grid from the last effect in the effect list. Returns an empty listif the effect list is empty.
% ------------------------------------------------------------------------------
extractLastGridInEffectsList([], []):-!.
extractLastGridInEffectsList([effect(Grid, _) | []], Grid):-!.
extractLastGridInEffectsList([effect(_, _) | Rest], LastGrid) :- 
  extractLastGridInEffectsList(Rest, LastGrid), !.
