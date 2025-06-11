:- module(proylcc, 
  [  
    randomBlock/2,
    shoot/5
  ]
).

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
% shoot(+Grid: list(number), +NumColumns: integer, +Column: integer, +Block: number, -Effects: list)
%
% Simulates inserting a block into a specified column of the grid. Returns a list of
% effects describing the grid state after insertion and any subsequent merges or
% gravity effects.
% ------------------------------------------------------------------------------

shoot(Grid, NumColumns, Column, Block, Effects) :-
  insertBlockIntoColumn(Grid, NumColumns, Column, Block, InsertPosition, UpdatedGrid), !,
  buildEffectPayload(Grid, Block, Payload),
  AccumulatedEffects = [effect(UpdatedGrid, Payload)],
  AccumulatedColumnsToApplyGravity = [],
  processMerge(UpdatedGrid, NumColumns, Block, InsertPosition, AccumulatedColumnsToApplyGravity, AccumulatedEffects, Effects).

% An alternative case occurs when the column is full, where the block shot is identical to the last block in the column.

shoot(Grid, NumColumns, Column, Block, Effects) :-
  insertBlockIntoFullColumn(Grid, NumColumns, Column, Block, InsertPosition, NewBlock, UpdatedGrid),
  buildEffectPayload(UpdatedGrid, NewBlock, Payload),
  AccumulatedEffects = [effect(UpdatedGrid, Payload)],
  AccumulatedColumnsToApplyGravity = [],
  processMerge(UpdatedGrid, NumColumns, NewBlock, InsertPosition, AccumulatedColumnsToApplyGravity, AccumulatedEffects, Effects).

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
% getAvailablePosition(+Grid: list(number), +NumColumns: integer, +CurrentPosition: integer, -InsertPosition: integer)
%
% Finds the first available (empty, '-') position in the specified column.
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
% insertBlockAtPosition(+Grid: list, +Position: integer, +NewElement: any, -UpdatedGrid: list)
%
% Inserts NewElement at the specified Position in the grid.
% ------------------------------------------------------------------------------

insertBlockAtPosition(Grid, Position, NewElement, UpdatedGrid) :-
  length(Left, Position),
  append(Left, [_ | Right], Grid),
  append(Left, [NewElement | Right], UpdatedGrid).

% ------------------------------------------------------------------------------
% buildEffectPayload(+Grid: list, +Block: number, -Payload: list)
%
% Constructs the payload for an effect.
% ------------------------------------------------------------------------------

buildEffectPayload(Grid, Block, [newBlock(Block)]) :-
  include(number, Grid, Numbers),
  max_list(Numbers, Max),
  Block > Max, !.

buildEffectPayload(_, _, []).

%----------------------------------------------------------------------------------------------------------------
% insertBlockIntoFullColumn(+Grid: list, +NumColumns: integer, +Column: integer, +Block: number, -InsertPosition: integer, -NewBlock: number, -UpdatedGrid: list)
%
% Inserts a block into a full column by doubling the last block in that column.
% If the column is full, it finds the last position in the column, doubles the block, 
% and inserts the new block at that position. Returns the updated grid.
%-----------------------------------------------------------------------------------------------------------------

insertBlockIntoFullColumn(Grid, NumColumns, Column, Block, InsertPosition, NewBlock, UpdatedGrid):-
  isFullColumn(Grid, NumColumns, Column),
  LastPositionInColumn is Column + (6 * NumColumns),
  nth0(LastPositionInColumn, Grid, Block),
  InsertPosition is LastPositionInColumn,
  NewBlock is Block * 2,
  insertBlockAtPosition(Grid, LastPositionInColumn, NewBlock, UpdatedGrid).

%----------------------------------------------------------------------------------------------------------------
% isFullColumn(+Grid: list, +NumColumns: integer, +Column: integer)
%
% Checks if a column in the grid is full. A column is considered full if it contains
% at least 7 blocks (not counting empty positions, represented by '-').
%----------------------------------------------------------------------------------------------------------------

isFullColumn(Grid, NumColumns, Column):-
  findall(Position, (between(0, 6, Row), Position is Row * NumColumns + Column, nth0(Position, Grid, Block), Block \= '-'), Positions),
  length(Positions, Length),
  Length >= 7.

%-----------------------------------------------------------------------------------------------------------------

processMerge(Grid, NumColumns, Block, InsertPosition, AccumulatedColumnsToApplyGravity, AccumulatedEffects, Effects) :-
  LastMergedPositions = [],
  getMergePosition(Grid, NumColumns, InsertPosition, Block, LastMergedPositions, MergePosition-PositionsToMerge),
  calculateMergePoints(PositionsToMerge, Block, Points),
  clearPositions(Grid, PositionsToMerge, ClearedGrid),
  insertBlockAtPosition(ClearedGrid, MergePosition, Points, MergedGrid),
  append(AccumulatedEffects, [effect(MergedGrid, [])], InnerEffects),
  (   PositionsToMerge \== [] ->
      append([MergePosition], PositionsToMerge, PositionsToApplyGravity),
      getColumnsToApplyGravity(PositionsToApplyGravity, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity),
      applyGravity(MergedGrid, NumColumns, ColumnsToApplyGravity, [MergePosition], InnerEffects, Effects)
  ;   Effects = InnerEffects
  ).

%---------------------------------------------------------------------------------------------------------------------

getMergePosition(Grid, NumColumns, InsertPosition, Block, LastMergedPositions, MergePosition-PositionsToMerge) :-
  checkAdjacents(Grid, NumColumns, InsertPosition, Block, AdjacentPositions),
  checkAdjacentsPossibleMerges(Grid, NumColumns, InsertPosition-AdjacentPositions, Block, LastMergedPositions, MergePosition-PositionsToMerge).

%---------------------------------------------------------------------------------------------------------------------

checkAdjacents(Grid, NumColumns, Position, Block, AdjacentPositions) :-
  findall(Pos, (
    member(Dir, [up, left, right, down]),
    adj_position(Grid, Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), AdjacentPositions).

% ------------------------------------------------------------------------------
% adj_position(+Direction: atom, +Position: integer, +NumColumns: integer, -AdjPos: integer)
%
% Obtiene la posición adyacente en la dirección especificada.
% ------------------------------------------------------------------------------

adj_position(_, up, Position, NumColumns, Up) :- 
  getUpperAdjacentPosition(Position, NumColumns, Up).

adj_position(_, left, Position, NumColumns, Left) :- 
  getLeftAdjacentPosition(Position, NumColumns, Left).

adj_position(_, right, Position, NumColumns, Right) :- 
  getRightAdjacentPosition(Position, NumColumns, Right).

adj_position(Grid, down, Position, NumColumns, Down) :- 
  getDownAdjacentPosition(Grid, Position, NumColumns, Down).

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

%----------------------------------------------------------------------------------------------------------------

getDownAdjacentPosition(Grid, Position, NumColumns, Down) :-
  length(Grid, L),
  Down is Position + NumColumns,
  Down < L.

%----------------------------------------------------------------------------------------------------------------

checkAdjacentsPossibleMerges(UpdatedGrid, NumColumns, InsertPosition-AdjacentPositions, Block, LastMergedPositions, MergePosition-PositionsToMerge) :-
  length(AdjacentPositions, AmountOfAdjacentPositions),
  findall(NewAmountOfAdjacentPositions-NewAdjacentPositions-AdjacentPos, (
    member(AdjacentPos, AdjacentPositions),
    checkAdjacents(UpdatedGrid, NumColumns, AdjacentPos, Block, NewAdjacentPositions),
    length(NewAdjacentPositions, NewAmountOfAdjacentPositions),
    NewAmountOfAdjacentPositions >= AmountOfAdjacentPositions
    ), PossibleMergePositions),
  append([AmountOfAdjacentPositions-AdjacentPositions-InsertPosition], PossibleMergePositions, NewPossibleMergePositions),
  max_member(Amount-_-_, NewPossibleMergePositions),
  (   getUpperAdjacentPosition(InsertPosition, NumColumns, UpperPosition), member(Amount-PosToMerge-UpperPosition, NewPossibleMergePositions) ->
      MergePosition = UpperPosition,
      PositionsToMerge = PosToMerge
  ;   (   member(Pos, LastMergedPositions), member(Amount-PosToMerge-Pos, NewPossibleMergePositions) ->
          MergePosition = Pos,
          PositionsToMerge = PosToMerge
      ;   member(Amount-PosToMerge-MergePos, NewPossibleMergePositions),
          MergePosition = MergePos,
          PositionsToMerge = PosToMerge
      )
  ).

%------------------------------------------------------------------------------------------------------------------

clearPositions(Grid, [], Grid).

clearPositions(Grid, [Position | Rest], FinalGrid) :-
  insertBlockAtPosition(Grid, Position, '-', TempGrid),
  clearPositions(TempGrid, Rest, FinalGrid).

%------------------------------------------------------------------------------------------------------------------

calculateMergePoints(AdjacentPositions, Block, Points) :-
  length(AdjacentPositions, Exponent),
  Points is Block * (2 ** Exponent).

%------------------------------------------------------------------------------------------------------------------
  
getColumnsToApplyGravity(PositionsToMerge, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity) :-
  filterPositionsByColumn(PositionsToMerge, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity).

%------------------------------------------------------------------------------------------------------------------

filterPositionsByColumn([], _, SeenColumns, SeenColumns).

filterPositionsByColumn([Block | Rest], NumColumns, SeenColumns, FilteredRest) :-
  get_column(Block, NumColumns, Column),
  member(Column, SeenColumns), !,
  filterPositionsByColumn(Rest, NumColumns, SeenColumns, FilteredRest).

filterPositionsByColumn([Block | Rest], NumColumns, SeenColumns, FilteredRest) :-
  get_column(Block, NumColumns, Column),
  append(SeenColumns, [Column], NewSeenColumns),
  filterPositionsByColumn(Rest, NumColumns, NewSeenColumns, FilteredRest).

%------------------------------------------------------------------------------------------------------------------

get_column(Position, NumColumns, Column) :-
  Column is Position mod NumColumns.

%------------------------------------------------------------------------------------------------------------------

applyGravity(_, _, [], _, AccumulatedEffects, AccumulatedEffects).

applyGravity(Grid, NumColumns, ColumnsToApplyGravity, LastMergedPositions, AccumulatedEffects, FinalEffects) :-
  moveColumnsUp(Grid, NumColumns, ColumnsToApplyGravity, InnerGrid),
  append(AccumulatedEffects, [effect(InnerGrid, [])], InnerEffects),
  AccumulatedNewColumnsToApplyGravity = [],
  AccumulatedNewMergedPositions = ColumnsToApplyGravity,
  checkCollisions(InnerGrid, InnerGrid, NumColumns, ColumnsToApplyGravity, AccumulatedNewColumnsToApplyGravity, NewColumnsToApplyGravity, GridAfterMovingColumnsUp, LastMergedPositions, AccumulatedNewMergedPositions, NewMergedPositions),
  append(InnerEffects, [effect(GridAfterMovingColumnsUp, [])], NewAccumulatedEffects),
  applyGravity(GridAfterMovingColumnsUp, NumColumns, NewColumnsToApplyGravity, NewMergedPositions, NewAccumulatedEffects, FinalEffects).

%------------------------------------------------------------------------------------------------------------------

moveColumnsUp(Grid, _, [], Grid).

moveColumnsUp(Grid, NumColumns, [ColumnToMoveUp | RestOfColumnsToMoveUp], FinalGrid) :-
  moveColumnUpToTheTop(Grid, NumColumns, ColumnToMoveUp, InnerGrid), 
  moveColumnsUp(InnerGrid, NumColumns, RestOfColumnsToMoveUp, FinalGrid).

%------------------------------------------------------------------------------------------------------------------

moveColumnUpToTheTop(Grid, NumColumns, Column, FinalGrid) :-
  getColumnBlocks(Grid, NumColumns, Column, Blocks),
  insertBlocks(Grid, NumColumns, Column, Blocks, FinalGrid).

%------------------------------------------------------------------------------------------------------------------

getColumnBlocks(Grid, NumColumns, StartPosition, Blocks) :-
  extractColumnBlocksRecursive(Grid, NumColumns, StartPosition, [], ReversedBlocks),
  reverse(ReversedBlocks, Blocks).

%------------------------------------------------------------------------------------------------------------------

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

%------------------------------------------------------------------------------------------------------------------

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

%------------------------------------------------------------------------------------------------------------------

checkCollisions(_, AccumulatedGrid, _, [], AccumulatedNewColumnsToApplyGravity, AccumulatedNewColumnsToApplyGravity, AccumulatedGrid, _, AccumulatedNewMergedPositions, AccumulatedNewMergedPositions).

checkCollisions(OriginalGrid, AccumulatedGrid, NumColumns, [ColumnToApplyGravity | RestOfColumnsToApplyGravity], AccumulatedNewColumnsToApplyGravity, FinalNewColumnsToApplyGravity, FinalGrid, LastMergedPositions, AccumulatedNewMergedPositions, NewMergedPositions) :-
  checkColumnBlocksCollisions(OriginalGrid, AccumulatedGrid, NumColumns, ColumnToApplyGravity, RestOfColumnsToApplyGravity, AccumulatedNewColumnsToApplyGravity, InnerNewColumnsToApplyGravity, InnerGrid, LastMergedPositions, AccumulatedNewMergedPositions, InnerMergedPositions),
  checkCollisions(OriginalGrid, InnerGrid, NumColumns, RestOfColumnsToApplyGravity, InnerNewColumnsToApplyGravity, FinalNewColumnsToApplyGravity, FinalGrid, LastMergedPositions, InnerMergedPositions, NewMergedPositions).

%------------------------------------------------------------------------------------------------------------------

checkColumnBlocksCollisions(OriginalGrid, AccumulatedGrid, _, Position, _, AccumulatedColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, AccumulatedGrid, _, AccumulatedMergedPositions, AccumulatedMergedPositions) :-
  length(OriginalGrid, L),
  Position >= L, !.

checkColumnBlocksCollisions(OriginalGrid, AccumulatedGrid, NumColumns, Position, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastMergedPositions, AccumulatedNewMergedPositions, FinalMergedPositions) :-
  nth0(Position, OriginalGrid, Block),
  number(Block), !,
  getMergePosition(OriginalGrid, NumColumns, Position, Block, LastMergedPositions, MergePosition-PositionsToMerge),
  calculateMergePoints(PositionsToMerge, Block, Points),
  clearPositions(AccumulatedGrid, PositionsToMerge, ClearedGrid),
  insertBlockAtPosition(ClearedGrid, MergePosition, Points, NewAccumulatedGrid),
  (   PositionsToMerge \== [] ->
      append([MergePosition], PositionsToMerge, PositionsToApplyGravity),
      append(AccumulatedNewMergedPositions, [MergePosition], InnerMergedPositions),
      sort(InnerMergedPositions, NewAccumulatedMergedPositions),
      getColumnsToApplyGravity(PositionsToApplyGravity, NumColumns, AccumulatedColumnsToApplyGravity, ColumnsToApplyGravity),
      exclude({CurrentColumnsToApplyGravity}/[X]>>member(X, CurrentColumnsToApplyGravity), ColumnsToApplyGravity, FilteredColumnsToApplyGravity),
      append(AccumulatedColumnsToApplyGravity, FilteredColumnsToApplyGravity, TempColumns),
      sort(TempColumns, NewAccumulatedColumnsToApplyGravity)
  ;   NewAccumulatedColumnsToApplyGravity = AccumulatedColumnsToApplyGravity,
      NewAccumulatedMergedPositions = AccumulatedNewMergedPositions
  ),
  NextPosition is Position + NumColumns,
  checkColumnBlocksCollisions(OriginalGrid, NewAccumulatedGrid, NumColumns, NextPosition, CurrentColumnsToApplyGravity, NewAccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastMergedPositions, NewAccumulatedMergedPositions, FinalMergedPositions).

checkColumnBlocksCollisions(OriginalGrid, AccumulatedGrid, NumColumns, Position, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastMergedPositions, AccumulatedNewMergedPositions, FinalMergedPositions) :-
  length(OriginalGrid, L),
  NextPosition is Position + L,
  checkColumnBlocksCollisions(OriginalGrid, AccumulatedGrid, NumColumns, NextPosition, CurrentColumnsToApplyGravity, AccumulatedColumnsToApplyGravity, NewColumnsToApplyGravity, FinalGrid, LastMergedPositions, AccumulatedNewMergedPositions, FinalMergedPositions).