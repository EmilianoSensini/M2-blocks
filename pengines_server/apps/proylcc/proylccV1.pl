:- module(proylcc, 
  [  
    randomBlock/2,
    shoot/5
  ]
).

:- dynamic max_block_value/1.

% ------------------------------------------------------------------------------
% getGameBaseNumber(-Base: number)
%
% Returns the base number used for game operations, such as generating block options
% and calculating new block values after merges. The base number is defined as 2.
% ------------------------------------------------------------------------------

getGameBaseNumber(2).

% ------------------------------------------------------------------------------
% randomBlock(+Grid: list(number), -Block: number)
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
% Finds the maximum number in a non-empty list of numbers by calling findMaxNumber/3.
% ------------------------------------------------------------------------------

maxNumber([Head | Tail], MaxValue) :- 
  findMaxNumber(Tail, Head, MaxValue).

% ------------------------------------------------------------------------------
% findMaxNumber(+Remaining: list(number), +CurrentMax: number, -MaxValue: number)
%
% Recursively finds the maximum number in a list by comparing each element with the
% current maximum, updating it if a larger element is found.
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
% Determines the minimum and maximum range limits for generating random blocks based
% on the grid's maximum value, using predefined rules for specific maximum values or
% calculated ranges for others.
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

% -------------------------------------------------------------------------------
% upperRangeDivisor(-Factor: number)
%
% Returns the factor by which the grid's maximum value is divided to calculate
% the upper limit of the random block generation range.
% (2^4 = 16)
% -------------------------------------------------------------------------------
upperRangeDivisor(Factor) :-
  Factor is 2 ** 4.

% -------------------------------------------------------------------------------
% lowerRangeDivisor(-Factor: number)
%
% Returns the factor by which the upper range limit is divided to calculate
% the lower limit of the random block generation range.
% (2^5 = 32)
% -------------------------------------------------------------------------------
lowerRangeDivisor(Factor) :-
  Factor is 2 ** 5.

% -------------------------------------------------------------------------------
% calculateMaxRangeLimit(+GridMax: number, -MaxRange: number)
%
% Calculates the upper range limit for random block generation by dividing the
% grid's maximum value by the upper range divisor.
% -------------------------------------------------------------------------------
calculateMaxRangeLimit(GridMax, MaxRange) :- 
  upperRangeDivisor(Divisor),
  MaxRange is GridMax // Divisor.

% -------------------------------------------------------------------------------
% calculateMinRangeLimit(+MaxRange: number, -MinRange: number)
%
% Calculates the lower range limit for random block generation by dividing the
% maximum range limit by the lower range divisor.
% -------------------------------------------------------------------------------
calculateMinRangeLimit(MaxRange, MinRange) :- 
  lowerRangeDivisor(Divisor),
  MinRange is MaxRange // Divisor.

% ------------------------------------------------------------------------------
% generateBlockOptions(+Start: number, +End: number, -BlockOptions: list(number))
%
% Generates a list of powers of two from Start to End, inclusive, to be used as
% possible block values for random selection.
% ------------------------------------------------------------------------------

generateBlockOptions(Start, End, []) :- 
  Start > End, !.

generateBlockOptions(Start, End, [Start | Rest]) :-
  getGameBaseNumber(Base),
  Next is Start * Base,
  generateBlockOptions(Next, End, Rest).

% ------------------------------------------------------------------------------
% shoot(+Grid: list(number), +NumColumns: integer, +Column: integer, +Block: number, -Effects: list)
%
% Simulates inserting a block into a specified column of the grid, handling insertion
% and subsequent merges or gravity effects. Returns a list of effects describing the
% grid state after each operation.
% ------------------------------------------------------------------------------

shoot(Grid, NumColumns, Column, Block, Effects) :-
  insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertPosition, UpdatedGrid), !,
  Payload = [],
  AccumulatedEffects = [effect(UpdatedGrid, Payload)],
  AccumulatedColumnsToApplyGravity = [],
  processMerge(UpdatedGrid, NumColumns, Block, InsertPosition, AccumulatedColumnsToApplyGravity, AccumulatedEffects, Effects).

% An alternative case occurs when the column is full, where the block shot is identical to the last block in the column.

shoot(Grid, NumColumns, Column, Block, Effects) :-
  insertBlockIntoFullColumn(Grid, NumColumns, Column, Block, InsertPosition, NewBlock, UpdatedGrid),
  Payload = [],
  AccumulatedEffects = [effect(UpdatedGrid, Payload)],
  AccumulatedColumnsToApplyGravity = [],
  processMerge(UpdatedGrid, NumColumns, NewBlock, InsertPosition, AccumulatedColumnsToApplyGravity, AccumulatedEffects, Effects).

% ------------------------------------------------------------------------------
% insertBlockIntoColumn(+Grid: list(number), +NumColumns: integer, +Column: integer, +Block: number, -InsertPosition: integer, -UpdatedGrid: list(number))
%
% Inserts a block into the first available position in the specified column, returning
% the insertion position and the updated grid. Fails if the column is full.
% ------------------------------------------------------------------------------

insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertPosition, UpdatedGrid) :-
  getAvailablePosition(Grid, NumColumns, Column, InsertPosition),
  InsertPosition >= 0,
  insertBlockAtPosition(Grid, InsertPosition, Block, UpdatedGrid).

% ------------------------------------------------------------------------------
% getAvailablePosition(+Grid: list(number), +NumColumns: integer, +CurrentPosition: integer, -InsertPosition: integer)
%
% Finds the first empty position ('-') in the specified column, returning its index.
% Returns -1 if no empty position is found (i.e., the column is full).
% ------------------------------------------------------------------------------

getAvailablePosition(Grid, _, CurrentPosition, -1) :- 
  length(Grid, L),
  CurrentPosition >= L, !.

getAvailablePosition(Grid, _, CurrentPosition, InsertPosition) :-
  nth0(CurrentPosition, Grid, CurrentBlock),
  CurrentBlock == '-',
  InsertPosition is CurrentPosition, !.

getAvailablePosition(Grid, NumColumns, CurrentPosition, InsertPosition) :-
  NextPosition is CurrentPosition + NumColumns,
  getAvailablePosition(Grid, NumColumns, NextPosition, InsertPosition).

% ------------------------------------------------------------------------------
% insertBlockAtPosition(+Grid: list(number), +Position: integer, +NewElement: any, -UpdatedGrid: list(number))
%
% Inserts a new element at the specified position in the grid, replacing the existing
% element and returning the updated grid.
% ------------------------------------------------------------------------------

insertBlockAtPosition(Grid, Position, NewElement, UpdatedGrid) :-
  length(Left, Position),
  append(Left, [_ | Right], Grid),
  append(Left, [NewElement | Right], UpdatedGrid).

% ------------------------------------------------------------------------------
% buildEffectPayload(+Grid: list(number), +Block: number, -Payload: list)
%
% Constructs a payload for an effect, including the new block if it is greater than
% the current maximum value in the grid; otherwise, returns an empty payload.
% ------------------------------------------------------------------------------

buildEffectPayload(_, Block, [newBlock(Block)]).

% ------------------------------------------------------------------------------
% insertBlockIntoFullColumn(+Grid: list(number), +NumColumns: integer, +Column: integer, +Block: number, -InsertPosition: integer, -NewBlock: number, -UpdatedGrid: list(number))
%
% Inserts a block into a full column by doubling the last block in that column if it
% matches the input block. Returns the insertion position, the new block value, and
% the updated grid.
% ------------------------------------------------------------------------------

insertBlockIntoFullColumn(Grid, NumColumns, Column, Block, InsertPosition, NewBlock, UpdatedGrid) :-
  getGameBaseNumber(Base),
  isFullColumn(Grid, NumColumns, Column),
  length(Grid, L),
  Rows is L // NumColumns,
  LastRowIndex is Rows - 1,
  LastPositionInColumn is Column + (LastRowIndex * NumColumns),
  nth0(LastPositionInColumn, Grid, Block),
  InsertPosition is LastPositionInColumn,
  NewBlock is Block * Base,
  insertBlockAtPosition(Grid, LastPositionInColumn, NewBlock, UpdatedGrid).

% ------------------------------------------------------------------------------
% isFullColumn(+Grid: list(number), +NumColumns: integer, +Column: integer)
%
% Checks if a column is full by verifying if it contains at least 7 non-empty blocks.
% Returns true if the column is full, false otherwise.
% ------------------------------------------------------------------------------

isFullColumn(Grid, NumColumns, Column):-
  length(Grid, L),
  Rows is L // NumColumns,
  LastRowIndex is Rows - 1,
  findall(Position,
    (between(0, LastRowIndex, Row),
    Position is Column + (Row * NumColumns),
    nth0(Position, Grid, Block),
    Block \== '-'),
    Positions),
  length(Positions, Length),
  Length >= Rows.


% ------------------------------------------------------------------------------
% processMerge(+Grid: list(number), +NumColumns: integer, +Block: number, +InsertPosition: integer, +AccumulatedColumnsToApplyGravity: list(number), +AccumulatedEffects: list, -Effects: list)
%
% Processes merges of adjacent blocks with the same value after insertion, updates
% the grid, calculates merge points, and applies gravity to affected columns. Returns
% the list of effects describing the grid state after each operation.
% ------------------------------------------------------------------------------

processMerge(Grid, NumColumns, Block, InsertPosition, AccumulatedColumnsToApplyGravity, AccumulatedEffects, Effects) :-
  LastUpdatedPositions = [],
  getMergePosition([], Grid, NumColumns, InsertPosition, Block, LastUpdatedPositions, MergePosition-PositionsToMerge),
  calculateMergePoints(PositionsToMerge, Block, Points),
  clearPositions(Grid, PositionsToMerge, ClearedGrid),
  insertBlockAtPosition(ClearedGrid, MergePosition, Points, MergedGrid),
  (   PositionsToMerge \== [] ->
      buildEffectPayload(MergedGrid, Points, Payload),
      append(AccumulatedEffects, [effect(MergedGrid, Payload)], InnerEffects),
      append([MergePosition], PositionsToMerge, PositionsToApplyGravity),
      getColumnsToApplyGravity(PositionsToApplyGravity, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity),
      applyGravity(MergedGrid, NumColumns, ColumnsToApplyGravity, [MergePosition | PositionsToApplyGravity], InnerEffects, Effects)
  ;   Effects = AccumulatedEffects
  ).
  

% ------------------------------------------------------------------------------
% getMergePosition(+Grid: list(number), +NumColumns: integer, +InsertPosition: integer, +Block: number, +LastUpdatedPositions: list(number), -MergePosition-PositionsToMerge: pair)
%
% Identifies the position to merge blocks and the list of adjacent positions with the
% same block value, prioritizing merges based on adjacency count and position.
% ------------------------------------------------------------------------------

getMergePosition(AccVisitedPositions, Grid, NumColumns, InsertPosition, Block, LastUpdatedPositions, MergePosition-PositionsToMerge) :-
  checkAdjacents(AccVisitedPositions, Grid, NumColumns, InsertPosition, Block, AdjacentPositions),
  checkAdjacentsPossibleMerges(AccVisitedPositions, Grid, NumColumns, InsertPosition-AdjacentPositions, Block, LastUpdatedPositions, MergePosition-PositionsToMerge).

% ------------------------------------------------------------------------------
% checkAdjacents(+Grid: list(number), +NumColumns: integer, +Position: integer, +Block: number, -AdjacentPositions: list(number))
%
% Finds all adjacent positions (up, left, right, down) containing the same block value
% as the specified block at the given position.
% ------------------------------------------------------------------------------

checkAdjacents(AccVisitedPositions, Grid, NumColumns, Position, Block, AdjacentPositions) :-
  findall(Pos, (
    member(Dir, [up, left, right, down]),
    adjPosition(Grid, Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    \+ member(Pos, AccVisitedPositions),
    Value == Block
  ), AdjacentPositions).

% ------------------------------------------------------------------------------
% adjPosition(+Grid: list(number), +Direction: atom, +Position: integer, +NumColumns: integer, -AdjPos: integer)
%
% Calculates the adjacent position in the specified direction (up, left, right, down)
% from the given position, ensuring the position is valid within the grid.
% ------------------------------------------------------------------------------

adjPosition(_, up, Position, NumColumns, Up) :- 
  getUpperAdjacentPosition(Position, NumColumns, Up).

adjPosition(_, left, Position, NumColumns, Left) :- 
  getLeftAdjacentPosition(Position, NumColumns, Left).

adjPosition(_, right, Position, NumColumns, Right) :- 
  getRightAdjacentPosition(Position, NumColumns, Right).

adjPosition(Grid, down, Position, NumColumns, Down) :- 
  getDownAdjacentPosition(Grid, Position, NumColumns, Down).

% ------------------------------------------------------------------------------
% getUpperAdjacentPosition(+Position: integer, +NumColumns: integer, -Up: integer)
%
% Calculates the position directly above the given position in the same column,
% ensuring it is within the grid bounds.
% ------------------------------------------------------------------------------

getUpperAdjacentPosition(Position, NumColumns, Up) :-
  Up is Position - NumColumns,
  Up >= 0.

% ------------------------------------------------------------------------------
% getLeftAdjacentPosition(+Position: integer, +NumColumns: integer, -Left: integer)
%
% Calculates the position to the left of the given position, ensuring it is not at
% the left edge of the grid.
% ------------------------------------------------------------------------------

getLeftAdjacentPosition(Position, NumColumns, Left) :-
  Position mod NumColumns =\= 0,
  Left is Position - 1.

% ------------------------------------------------------------------------------
% getRightAdjacentPosition(+Position: integer, +NumColumns: integer, -Right: integer)
%
% Calculates the position to the right of the given position, ensuring it is not at
% the right edge of the grid.
% ------------------------------------------------------------------------------

getRightAdjacentPosition(Position, NumColumns, Right) :-
  (Position + 1) mod NumColumns =\= 0,
  Right is Position + 1.

% ------------------------------------------------------------------------------
% getDownAdjacentPosition(+Grid: list(number), +Position: integer, +NumColumns: integer, -Down: integer)
%
% Calculates the position directly below the given position in the same column,
% ensuring it is within the grid bounds.
% ------------------------------------------------------------------------------

getDownAdjacentPosition(Grid, Position, NumColumns, Down) :-
  length(Grid, Length),
  Down is Position + NumColumns,
  Down < Length.

% ------------------------------------------------------------------------------
% checkAdjacentsPossibleMerges(+Grid: list(number), +NumColumns: integer, +InsertPosition-AdjacentPositions: pair, +Block: number, +LastUpdatedPositions: list(number), -MergePosition-PositionsToMerge: pair)
%
% Evaluates possible merge positions by comparing the number of adjacent blocks.
% Prioritizes the position with the most adjacent blocks. If multiple positions have
% the same number of adjacent blocks, prioritizes: (1) the upper position if available,
% (2) the last updated position, or (3) the current insertion position.
% ------------------------------------------------------------------------------

checkAdjacentsPossibleMerges(AccVisitedPositions, Grid, NumColumns, InsertPosition-AdjacentPositions, Block, LastUpdatedPositions, MergePosition-PositionsToMerge) :-
  length(AdjacentPositions, AmountOfAdjacentPositions),
  findall(NewAmountOfAdjacentPositions-NewAdjacentPositions-AdjacentPos, (
    member(AdjacentPos, AdjacentPositions),
    checkAdjacents(AccVisitedPositions, Grid, NumColumns, AdjacentPos, Block, NewAdjacentPositions),
    length(NewAdjacentPositions, NewAmountOfAdjacentPositions),
    NewAmountOfAdjacentPositions >= AmountOfAdjacentPositions
    ), PossibleMergePositions),
  append([AmountOfAdjacentPositions-AdjacentPositions-InsertPosition], PossibleMergePositions, NewPossibleMergePositions),
  max_member(Amount-_-_, NewPossibleMergePositions),
  append(AdjacentPositions, [InsertPosition], Adjacents),
  (   getUpperPosition(Adjacents, Adjacents, NumColumns, UpperPosition), member(Amount-PosToMerge-UpperPosition, NewPossibleMergePositions) ->
      MergePosition = UpperPosition,
      PositionsToMerge = PosToMerge
  ;   (   member(Pos, LastUpdatedPositions), member(Amount-PosToMerge-Pos, NewPossibleMergePositions) ->
          MergePosition = Pos,
          PositionsToMerge = PosToMerge
      ;   member(Amount-PosToMerge-MergePos, NewPossibleMergePositions),
          MergePosition = MergePos,
          PositionsToMerge = PosToMerge
      )
  ).

% ------------------------------------------------------------------------------
% getUpperAdjacentPos(+AdjacentPositions: list(number), +NumColumns: integer, -UpperPos: integer)
%
% Recibe una lista de posiciones adyacentes y devuelve la que está por encima de otra
% (es decir, la menor en sentido vertical) si existe. Si no hay ninguna que esté
% encima (según el layout de la grilla de NumColumns columnas), devuelve -1.
% ------------------------------------------------------------------------------

getUpperPosition([], _, _, -1).  % Base case: no hay adyacente superior.

getUpperPosition([Pos | _], Adjacents, NumColumns, Pos) :-
  % Verificamos si hay una posición en Rest tal que sea Pos + NumColumns,
  % lo que implicaría que Pos está arriba de ella.
  member(Down, Adjacents),
  Down =:= Pos + NumColumns, !.

getUpperPosition([_ | Rest], Adjacents, NumColumns, UpperPos) :-
  getUpperPosition(Rest, Adjacents, NumColumns, UpperPos).

% ------------------------------------------------------------------------------
% clearPositions(+Grid: list(number), +Positions: list(number), -ClearedGrid: list(number))
%
% Clears the specified positions in the grid by setting them to '-', resulting in an
% updated grid.
% ------------------------------------------------------------------------------

clearPositions(Grid, [], Grid).

clearPositions(Grid, [Position | Rest], FinalGrid) :-
  insertBlockAtPosition(Grid, Position, '-', TempGrid),
  clearPositions(TempGrid, Rest, FinalGrid).

% ------------------------------------------------------------------------------
% calculateMergePoints(+AdjacentPositions: list(number), +Block: number, -Points: number)
%
% Calculates the points resulting from a merge by multiplying the block value by 2
% raised to the power of the number of adjacent positions.
% ------------------------------------------------------------------------------

calculateMergePoints(AdjacentPositions, Block, Points) :-
  getGameBaseNumber(Base),
  length(AdjacentPositions, Exponent),
  Points is Block * (Base ** Exponent).

% ------------------------------------------------------------------------------
% getColumnsToApplyGravity(+PositionsToMerge: list(number), +NumColumns: integer, +AccumulatedColumnsToApplyGravity: list(number), -ColumnsToApplyGravity: list(number))
%
% Determines the columns affected by a merge that require gravity to be applied,
% filtering out duplicates and previously processed columns.
% ------------------------------------------------------------------------------

getColumnsToApplyGravity(PositionsToMerge, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity) :-
  filterPositionsByColumn(PositionsToMerge, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity).

% ------------------------------------------------------------------------------
% filterPositionsByColumn(+Positions: list(number), +NumColumns: integer, +SeenColumns: list(number), -FilteredColumns: list(number))
%
% Filters positions by their column index, ensuring each column is included only once
% in the list of columns to apply gravity.
% ------------------------------------------------------------------------------

filterPositionsByColumn([], _, SeenColumns, SeenColumns).

filterPositionsByColumn([Block | Rest], NumColumns, SeenColumns, FilteredRest) :-
  getColumn(Block, NumColumns, Column),
  member(Column, SeenColumns), !,
  filterPositionsByColumn(Rest, NumColumns, SeenColumns, FilteredRest).

filterPositionsByColumn([Block | Rest], NumColumns, SeenColumns, FilteredRest) :-
  getColumn(Block, NumColumns, Column),
  append(SeenColumns, [Column], NewSeenColumns),
  filterPositionsByColumn(Rest, NumColumns, NewSeenColumns, FilteredRest).

% ------------------------------------------------------------------------------
% get_column(+Position: integer, +NumColumns: integer, -Column: integer)
%
% Calculates the column index of a given position in the grid using modulo operation.
% -----------------------------------------------------------------------------

getColumn(Position, NumColumns, Column) :-
  Column is Position mod NumColumns.

% ------------------------------------------------------------------------------
% applyGravity(+Grid: list(number), +NumColumns: integer, +ColumnsToApplyGravity: list(number), +LastUpdatedPositions: list(number), +AccumulatedEffects: list, -FinalEffects: list)
%
% Applies gravity to the specified columns by moving blocks upward, updates the grid,
% and checks for new collisions, accumulating effects for each operation.
% ------------------------------------------------------------------------------

applyGravity(_, _, [], _, AccumulatedEffects, AccumulatedEffects).

applyGravity(Grid, NumColumns, ColumnsToApplyGravity, LastUpdatedPositions, AccumulatedEffects, FinalEffects) :-
  moveColumnsUp(Grid, NumColumns, ColumnsToApplyGravity, InnerGrid),
  append(AccumulatedEffects, [effect(InnerGrid, [])], InnerEffects),
  AccumulatedNewColumnsToApplyGravity = [],
  AccumulatedUpdatedPositions = [],
  checkCollisions([], _, InnerGrid, InnerGrid, NumColumns, ColumnsToApplyGravity, AccumulatedNewColumnsToApplyGravity, LastUpdatedPositions, AccumulatedUpdatedPositions, NewColumnsToApplyGravity, GridAfterMovingColumnsUp, NewUpdatedPositions, MaxMerge-CumulativeMerges),  
  buildEffectPayload(GridAfterMovingColumnsUp, CumulativeMerges, Payload),
  append(InnerEffects, [effect(GridAfterMovingColumnsUp, Payload)], NewInnerEffects),
  removeSmallestIfIsANewBlock(GridAfterMovingColumnsUp, InnerGrid, NumColumns, MaxMerge, NewInnerEffects, NewAccumulatedEffects, NewGrid),
  applyGravity(NewGrid, NumColumns, NewColumnsToApplyGravity, NewUpdatedPositions, NewAccumulatedEffects, FinalEffects).


% ------------------------------------------------------------------------------
% moveColumnsUp(+Grid: list(number), +NumColumns: integer, +ColumnsToMoveUp: list(number), -FinalGrid: list(number))
%
% Moves all blocks in the specified columns upward to fill empty spaces, processing
% each column individually and updating the grid.
% ------------------------------------------------------------------------------

moveColumnsUp(Grid, _, [], Grid).

moveColumnsUp(Grid, NumColumns, [ColumnToMoveUp | RestOfColumnsToMoveUp], FinalGrid) :-
  moveColumnUpToTheTop(Grid, NumColumns, ColumnToMoveUp, InnerGrid), 
  moveColumnsUp(InnerGrid, NumColumns, RestOfColumnsToMoveUp, FinalGrid).

% ------------------------------------------------------------------------------
% moveColumnUpToTheTop(+Grid: list(number), +NumColumns: integer, +Column: integer, -FinalGrid: list(number))
%
% Moves all blocks in a single column upward, filling empty spaces at the bottom with
% '-', resulting in an updated grid.
% ------------------------------------------------------------------------------

moveColumnUpToTheTop(Grid, NumColumns, Column, FinalGrid) :-
  getColumnBlocks(Grid, NumColumns, Column, Blocks),
  insertBlocks(Grid, NumColumns, Column, Blocks, FinalGrid).

% ------------------------------------------------------------------------------
% getColumnBlocks(+Grid: list(number), +NumColumns: integer, +StartPosition: integer, -Blocks: list(number))
%
% Extracts all non-empty blocks from a specified column, preserving their order for
% reinsertion at the top of the column.
% ------------------------------------------------------------------------------

getColumnBlocks(Grid, NumColumns, StartPosition, Blocks) :-
  extractColumnBlocksRecursive(Grid, NumColumns, StartPosition, [], ReversedBlocks),
  reverse(ReversedBlocks, Blocks).

% ------------------------------------------------------------------------------
% extractColumnBlocksRecursive(+Grid: list(number), +NumColumns: integer, +Position: integer, +Acc: list(number), -Result: list(number))
%
% Recursively extracts non-empty blocks from a column, accumulating them in reverse
% order for later reversal.
% ------------------------------------------------------------------------------

extractColumnBlocksRecursive(Grid, _, Position, Acc, Acc) :-
  length(Grid, L),
  Position >= L, !.

extractColumnBlocksRecursive(Grid, NumColumns, Position, Acc, Result) :-
  nth0(Position, Grid, Block),
  number(Block), !,
  NewPosition is Position + NumColumns,
  extractColumnBlocksRecursive(Grid, NumColumns, NewPosition, [Block | Acc], Result).

extractColumnBlocksRecursive(Grid, NumColumns, Position, Acc, Result) :-
  NewPosition is Position + NumColumns,
  extractColumnBlocksRecursive(Grid, NumColumns, NewPosition, Acc, Result).

% ------------------------------------------------------------------------------
% insertBlocks(+Grid: list(number), +NumColumns: integer, +InsertPosition: integer, +Blocks: list(number), -FinalGrid: list(number))
%
% Inserts a list of blocks into a column starting at the specified position, filling
% remaining positions with '-' if necessary.
% ------------------------------------------------------------------------------

insertBlocks(Grid, _, InsertPosition, _, Grid) :- 
  length(Grid, L),
  InsertPosition >= L, !.

insertBlocks(Grid, NumColumns, InsertPosition, [], FinalGrid) :- 
  insertBlockAtPosition(Grid, InsertPosition, '-', UpdatedGrid), 
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(UpdatedGrid, NumColumns, NewInsertPosition, [], FinalGrid), !.

insertBlocks(Grid, NumColumns, InsertPosition, [Block | RestOfBlocks], FinalGrid) :-
  insertBlockAtPosition(Grid, InsertPosition, Block, UpdatedGrid),
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(UpdatedGrid, NumColumns, NewInsertPosition, RestOfBlocks, FinalGrid), !.

% ------------------------------------------------------------------------------
% checkCollisions(+OriginalGrid: list(number), +AccumulatedGrid: list(number), +NumColumns: integer, +ColumnsToApplyGravity: list(number), +AccumulatedNewColumnsToApplyGravity: list(number), +LastUpdatedPositions: list(number), +AccumulatedUpdatedPositions: list(number), -FinalNewColumnsToApplyGravity: list(number), -FinalGrid: list(number), -NewUpdatedPositions: list(number))
%
% Checks for collisions in the specified columns, processing merges and updating the
% grid and affected columns for further gravity application.
% ------------------------------------------------------------------------------

checkCollisions(AccVisitedPositions, AccVisitedPositions, _, AccumulatedGrid, _, [], AccumulatedNewColumnsToApplyGravity, _, AccumulatedUpdatedPositions, AccumulatedNewColumnsToApplyGravity, AccumulatedGrid, AccumulatedUpdatedPositions, 0-0).

checkCollisions(AccVisitedPositions, FinalAccumulatedVisitedPositions, OriginalGrid, AccumulatedGrid, NumColumns, [ColumnToApplyGravity | RestOfColumnsToApplyGravity], AccumulatedNewColumnsToApplyGravity, LastUpdatedPositions, AccumulatedUpdatedPositions, FinalNewColumnsToApplyGravity, FinalGrid, NewUpdatedPositions, FinalMaxMerge-FinalCumulativeMerges) :-
  checkColumnBlocksCollisions(AccVisitedPositions, InnerAccumulatedVisitedPositions, OriginalGrid, AccumulatedGrid, NumColumns, ColumnToApplyGravity, RestOfColumnsToApplyGravity, AccumulatedNewColumnsToApplyGravity, InnerNewColumnsToApplyGravity, InnerGrid, LastUpdatedPositions, AccumulatedUpdatedPositions, InnerUpdatedPositions, MaxMergeInColumn-CumulativeMergesInColumn),
  checkCollisions(InnerAccumulatedVisitedPositions, FinalAccumulatedVisitedPositions, OriginalGrid, InnerGrid, NumColumns, RestOfColumnsToApplyGravity, InnerNewColumnsToApplyGravity, LastUpdatedPositions, InnerUpdatedPositions, FinalNewColumnsToApplyGravity, FinalGrid, NewUpdatedPositions, MaxMerge-CumulativeMerges),
  FinalMaxMerge is max(MaxMergeInColumn, MaxMerge),
  FinalCumulativeMerges is CumulativeMergesInColumn + CumulativeMerges.

getMergePoints(_, [], Acc, Acc).

getMergePoints(Grid, [Position | RestOfPositions], Acc, Res) :-
  nth0(Position, Grid, Points),
  number(Points), !,
  NewAcc is Acc + Points,
  getMergePoints(Grid, RestOfPositions, NewAcc, Res).

getMergePoints(Grid, [_ | RestOfPositions], Acc, Res) :-
  getMergePoints(Grid, RestOfPositions, Acc, Res).

% ------------------------------------------------------------------------------
% checkColumnBlocksCollisions(+OriginalGrid: list(number), +AccumulatedGrid: list(number), +NumColumns: integer, +Position: integer, +CurrentColumnsToApplyGravity: list(number), +AccumulatedColumnsToApplyGravity: list(number), -NewColumnsToApplyGravity: list(number), -FinalGrid: list(number), +LastUpdatedPositions: list(number), +AccumulatedUpdatedPositions: list(number), -NewUpdatedPositions: list(number))
%
% Checks for collisions in a single column, processing merges for blocks with the
% same value, updating the grid, and accumulating new columns and positions affected.
% ------------------------------------------------------------------------------

checkColumnBlocksCollisions(AccVisitedPositions, AccVisitedPositions, OriginalGrid, AccumulatedGrid, _, Position, _, AccumulatedColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, AccumulatedGrid, _, AccumulatedUpdatedPositions, AccumulatedUpdatedPositions, 0-0) :-  
  length(OriginalGrid, L),
  Position >= L, !.

checkColumnBlocksCollisions(AccVisitedPositions, FinalVisitedPositions, OriginalGrid, AccumulatedGrid, NumColumns, Position, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastUpdatedPositions, AccumulatedUpdatedPositions, NewUpdatedPositions, MaxMerge-FinalPoints) :-
  nth0(Position, OriginalGrid, Block),
  number(Block), 
  member(Position, AccVisitedPositions), !,
  NextPosition is Position + NumColumns,
  checkColumnBlocksCollisions(AccVisitedPositions, FinalVisitedPositions, OriginalGrid, AccumulatedGrid, NumColumns, NextPosition, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastUpdatedPositions, AccumulatedUpdatedPositions, NewUpdatedPositions, MaxMerge-FinalPoints).

checkColumnBlocksCollisions(AccVisitedPositions, FinalVisitedPositions, OriginalGrid, AccumulatedGrid, NumColumns, Position, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastUpdatedPositions, AccumulatedUpdatedPositions, NewUpdatedPositions, FinalMaxMerge-FinalPoints) :-  
  nth0(Position, OriginalGrid, Block),
  number(Block), !,
  getMergePosition(AccVisitedPositions, OriginalGrid, NumColumns, Position, Block, LastUpdatedPositions, MergePosition-PositionsToMerge),
  calculateMergePoints(PositionsToMerge, Block, MergePoints),
  clearPositions(AccumulatedGrid, PositionsToMerge, ClearedGrid),
  length(PositionsToMerge, L),
  insertBlockAtPosition(ClearedGrid, MergePosition, MergePoints, NewAccumulatedGrid),
  (   L > 0 ->
      PositionsToApplyGravity = [MergePosition | PositionsToMerge],
      append(AccVisitedPositions, PositionsToApplyGravity, NewAccVisitedPositions),
      append(AccumulatedUpdatedPositions, PositionsToApplyGravity, InnerAccumulatedUpdatedPositions),
      sort(InnerAccumulatedUpdatedPositions, NewAccumulatedUpdatedPositions),
      Points is MergePoints,
      getColumnsToApplyGravity(PositionsToApplyGravity, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity),
      exclude({CurrentColumnsToApplyGravity}/[X]>>member(X, CurrentColumnsToApplyGravity), ColumnsToApplyGravity, FilteredRest),
      append(CurrentColumnsToApplyGravity, FilteredRest, NewAccumulatedColumnsToApplyGravity)
  ;   NewAccumulatedColumnsToApplyGravity = AccumulatedColumnsToApplyGravity,
      NewAccumulatedUpdatedPositions = AccumulatedUpdatedPositions,
      NewAccVisitedPositions = AccVisitedPositions,
      Points is 0
  ),
  NextPosition is Position + NumColumns,
  checkColumnBlocksCollisions(NewAccVisitedPositions, FinalVisitedPositions, OriginalGrid, NewAccumulatedGrid, NumColumns, NextPosition, CurrentColumnsToApplyGravity, NewAccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastUpdatedPositions, NewAccumulatedUpdatedPositions, NewUpdatedPositions, InnerMaxMerge-InnerPoints),
  FinalPoints is Points + InnerPoints,
  FinalMaxMerge is max(InnerMaxMerge, MergePoints).

checkColumnBlocksCollisions(AccVisitedPositions, FinalVisitedPositions, OriginalGrid, AccumulatedGrid, NumColumns, Position, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastUpdatedPositions, AccumulatedUpdatedPositions, NewUpdatedPositions, MaxMerge-FinalPoints) :-  
  length(OriginalGrid, L),
  NextPosition is Position + L,
  checkColumnBlocksCollisions(AccVisitedPositions, FinalVisitedPositions, OriginalGrid, AccumulatedGrid, NumColumns, NextPosition, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastUpdatedPositions, AccumulatedUpdatedPositions, NewUpdatedPositions, MaxMerge-FinalPoints).

% ------------------------------------------------------------------------------
% createEffectsBasedInPayload(+Grid: list(number), +NumColumns: integer, +Payload: list, +AccumulatedEffects: list, -Grid: list(number), -FinalEffects: list)
% Creates an effect payload based on the grid and payload provided. If the payload is empty,
% it appends an effect indicating no changes. If the payload indicates a new block, it
% removes the smallest block from the grid, updates the effects list, and returns the final grid state.
% ------------------------------------------------------------------------------

createEffectsBasedInPayload(Grid, NumColumns, Points, AccumulatedEffects,FinalEffects, LastGrid):-
  removeSmallest(Grid, NumColumns, Points, AccumulatedEffects, FinalEffects, LastGrid), !.

% ------------------------------------------------------------------------------
% removeSmallestIfIsANewBlock(+Grid: list(number), +GridBeforeMerge: list(number), +MaxMerge: integer, +AccumulatedEffects: list, -FinalEffects: list, -NewGrid: list(number))
% Checks that the last merge was a new block, then removes the smallest block if is neccessary.
% ------------------------------------------------------------------------------

removeSmallestIfIsANewBlock(Grid, GridBeforeMerge, NumColumns, MaxMerge, AccumulatedEffects, FinalEffects, NewGrid) :-
  isANewBlock(GridBeforeMerge, MaxMerge),!,
  removeSmallest(Grid, NumColumns, MaxMerge, AccumulatedEffects, FinalEffects, NewGrid).

removeSmallestIfIsANewBlock(Grid, _, _, _, AccumulatedEffects, AccumulatedEffects, Grid).

%--------------------------------------------------------------------------------
% isANewBlock(+Grid: list(number), +Block: number)
% Checks if the block being inserted is a new block, meaning it is greater than
% the maximum number currently in the grid. Returns true if it is a new block.
%--------------------------------------------------------------------------------

isANewBlock(Grid, Block) :-
  include(number, Grid, Numbers),
  max_list(Numbers, Max),
  Block > Max.

%-------------------------------------------------------------------------------
% removeSmallest(+Grid: list(number), +NumColumns: integer, +Payload: list, +AccumulatedEffects: list, -FinalEffects: list, -LastGrid: list)
% Checks if the payload indicates a new block creation. If so, it removes the smallest 
% block from the grid, updates the effects list, and returns the final grid state.
%-------------------------------------------------------------------------------

removeSmallest(Grid, _, Points, AccumulatedEffects, AccumulatedEffects, Grid):-
  member(Points,[2, 4, 8, 16, 32, 64, 128, 256, 512]),!.
  
removeSmallest(Grid, NumColumns, Points, AccumulatedEffects, FinalEffects,LastGrid):-
  Points is 1024,
  removeNumberFromGrid(Grid, NumColumns,2, AccumulatedEffects, FinalEffects, LastGrid),!.

removeSmallest(Grid, NumColumns, Points, AccumulatedEffects, FinalEffects,LastGrid):-
  Points is 2048,
  removeNumberFromGrid(Grid, NumColumns,4, AccumulatedEffects, FinalEffects, LastGrid),!.

removeSmallest(Grid, NumColumns, Points, AccumulatedEffects, FinalEffects,LastGrid):-
  Points is 4096,
  removeNumberFromGrid(Grid, NumColumns,8, AccumulatedEffects, FinalEffects, LastGrid),!.

removeSmallest(Grid, _, Points, AccumulatedEffects, AccumulatedEffects, Grid):-
  Points is 8192,!.

removeSmallest(Grid, NumColumns, Points, AccumulatedEffects, FinalEffects,LastGrid):-
  NumberToRemove is Points // 1024,
  removeNumberFromGrid(Grid, NumColumns, NumberToRemove, AccumulatedEffects, FinalEffects, LastGrid),!.
%-------------------------------------------------------------------------------
% removeNumberFromGrid(+Grid: list(number), +NumColumns: integer, +Number: number, +AccumulatedEffects: list, -FinalEffects: list, -LastGrid: list)
% Removes the specified number from the grid, clears its positions, applies gravity
% to the affected columns, and updates the effects list. The LastGrid is extracted
%-------------------------------------------------------------------------------
removeNumberFromGrid(Grid, NumColumns, Number, AccumulatedEffects, FinalEffects, LastGrid) :-
  length(Grid, Length),
  findall(Position, (nth0(Position, Grid, Number), Position < Length ), Positions),
  clearPositions(Grid, Positions, ClearedGrid),
  AccumulatedColumnsToApplyGravity = [],
  getColumnsToApplyGravity(Positions, NumColumns, AccumulatedColumnsToApplyGravity, UniqueColumns),
  LastUpdatedPositions = [],
  append(AccumulatedEffects,[effect(ClearedGrid, [])], NewAccumulatedEffects),
  applyGravity(ClearedGrid, NumColumns, UniqueColumns, LastUpdatedPositions, NewAccumulatedEffects, FinalEffects),
  extractLastGridInEffectsList(FinalEffects, LastGrid).

%-------------------------------------------------------------------------------
% extractLastGridInEffectsList(+Effects: list(effect), -LastGrid: list)
% Extracts the grid from the last effect in the effect list. Returns an empty listif the effect list is empty.
% ------------------------------------------------------------------------------Ñ

extractLastGridInEffectsList([], []):-!.

extractLastGridInEffectsList([effect(Grid, _) | []], Grid):-!.

extractLastGridInEffectsList([effect(_, _) | Rest], LastGrid) :- 
  extractLastGridInEffectsList(Rest, LastGrid), !.

