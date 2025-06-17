:- module(proylcc, 
  [  
    randomBlock/1,
    shoot/5
  ]
).

:- dynamic maxGridNumber/1.
:- dynamic currentGrid/1.
:- dynamic gridLength/1.
:- dynamic gridNumColumns/1. 
:- dynamic currentLastUpdatedPositions/1.
:- dynamic currentColumnsToApplyGravity/1.
:- dynamic lastUpdatedPositionsInNextRender/1.
:- dynamic columnsToApplyGravityInNextRender/1.

%REVISAR: LAST UPDATED POSITIONS CONTIENE POSICIONES QUE CONTIENEN POTENCIALMENTE -
%REVISAR QUE NO AFECTE EN NADA

initLists(CurrentLastUpdatedPositions, CurrentColumnsToApplyGravity) :-
  asserta(currentLastUpdatedPositions(CurrentLastUpdatedPositions)), 
  asserta(currentColumnsToApplyGravity(CurrentColumnsToApplyGravity)).

% ------------------------------------------------------------------------------  
% getGameBaseNumber(-Base: number)
%
% Returns the base number used for game operations.
% The base number is defined as 2.
% ------------------------------------------------------------------------------

getGameBaseNumber(2).

%---------------------------------------------------------------------------------

initGame(Grid, NumColumns) :-
  asserta(maxGridNumber(-1)),
  asserta(currentGrid(Grid)),
  length(Grid, Length),
  asserta(gridLength(Length)),
  asserta(gridNumColumns(NumColumns)).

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

shoot(Column, Block, [InitialEffect | Effects]) :-
  insertBlockIntoColumn(Column, Block, InsertedBlock-InsertPosition, InitialEffect),
  updateMaxGridNumber(InsertedBlock),
  processMerge(InsertedBlock-InsertPosition, Effects).

% ------------------------------------------------------------------------------  
% insertBlockIntoColumn(+CurrentColumnPosition: integer, 
%                           +Block: number, -InsertPosition: integer, 
%                           -UpdatedGrid: list(number))
%
% Recursive helper predicate. Scans the column (determined by CurrentColumnPosition) from top to bottom:
% - Inserts if it finds '-'.
% - Merges if at bottom and values match.
% - Fails if index is out of bounds.
% ------------------------------------------------------------------------------

insertBlockIntoColumn(CurrentColumnPosition, Block, Block-InsertPosition, effect(Grid, [])) :-
  currentGrid(Grid),
  gridLength(GridLength),
  CurrentColumnPosition >= GridLength, !,
  InsertPosition is -1.

insertBlockIntoColumn(CurrentColumnPosition, Block, Block-CurrentColumnPosition, effect(UpdatedGrid, [])) :-
  currentGrid(Grid),
  nth0(CurrentColumnPosition, Grid, CurrentBlock),
  CurrentBlock == '-', !,
  insertBlockAtPosition(CurrentColumnPosition, Block),
  currentGrid(UpdatedGrid).

insertBlockIntoColumn(CurrentColumnPosition, Block, NewBlock-CurrentColumnPosition, effect(UpdatedGrid, [])) :-
  gridLength(GridLength),
  gridNumColumns(NumColumns),
  currentGrid(Grid),
  LastRowIndex is GridLength - NumColumns,
  CurrentColumnPosition >= LastRowIndex,
  nth0(CurrentColumnPosition, Grid, CurrentBlock),
  CurrentBlock == Block, !,
  NewBlock is Block * 2,
  insertBlockAtPosition(CurrentColumnPosition, NewBlock),
  currentGrid(UpdatedGrid).

insertBlockIntoColumn(CurrentColumnPosition, Block, InsertedBlock-InsertPosition, EffectAfterInsert) :-
  gridNumColumns(NumColumns),
  NewColumnPosition is CurrentColumnPosition + NumColumns,
  insertBlockIntoColumn(CurrentColumnPosition, Block, InsertedBlock-InsertPosition, EffectAfterInsert).

% ------------------------------------------------------------------------------  
% insertBlockAtPosition(+Grid: list(number), +CurrentColumnPosition: integer, +Block: number,
%                        -UpdatedGrid: list(number))
%
% Replaces the element at the specified CurrentColumnPosition in the grid with the new block value,
% returning the updated grid.
% ------------------------------------------------------------------------------

insertBlockAtPosition(CurrentColumnPosition, Block) :-
  currentGrid(Grid),
  length(Left, CurrentColumnPosition),
  append(Left, [_ | Right], Grid),
  append(Left, [Block | Right], UpdatedGrid),
  updateCurrentGrid(UpdatedGrid).

% ------------------------------------------------------------------------------
% updateCurrentGrid(+UpdatedGrid: list(number))
%
% Dynamically updates current game grid. 
% ------------------------------------------------------------------------------

updateCurrentGrid(NewCurrentGrid) :-
  retract(currentGrid(_PrevGrid)),
  asserta(currentGrid(NewCurrentGrid)).

% ------------------------------------------------------------------------------  
% updateMaxGridNumber(+NewPossibleMaxGridNumber: number)
%
% Updates the dynamic predicate maxGridNumber/1 with the highest value seen so far.
% If the new block value is greater than the currently stored maximum, replaces it.
% ------------------------------------------------------------------------------

updateMaxGridNumber(NewPossibleMaxGridNumber) :-
  retract(maxGridNumber(CurrentMaxGridNumber)),
  NewMaxGridNumber is max(CurrentMaxGridNumber, NewPossibleMaxGridNumber),
  asserta(maxGridNumber(NewMaxGridNumber)).

% ------------------------------------------------------------------------------
%TODO: REVISAR NOMBRES

updateLastUpdatedPositionsInNextRender(NewLastUpdatedPositionsInNextRender) :-
  retract(lastUpdatedPositionsInNextRender(_PrevLastUpdatedPositionsInNextRender)),
  asserta(lastUpdatedPositionsInNextRender(NewLastUpdatedPositionsInNextRender)).

updateColumnsToApplyGravityInNextRender(NewColumnsToApplyGravityInNextRender) :-
  retract(columnsToApplyGravityInNextRender(_PrevColumnsToApplyGravityInNextRender)),
  asserta(columnsToApplyGravityInNextRender(NewColumnsToApplyGravityInNextRender)).

% ------------------------------------------------------------------------------
% processMerge(+Grid: list(number), +NumColumns: integer, +Block: number, +InsertPosition: integer, +AccumulatedColumnsToApplyGravity: list(number), +AccumulatedEffects: list, -Effects: list)
%
% Processes merges of adjacent blocks with the same value after insertion, updates
% the grid, calculates merge points, and applies gravity to affected columns. Returns
% the list of effects describing the grid state after each operation.
% ------------------------------------------------------------------------------

processMerge(InsertedBlock-InsertPosition, [effect(MergedGrid, [newBlock(Points)]) | Effects]) :-
  currentGrid(Grid),
  gridNumColumns(NumColumns),
  InsertPosition >= 0,
  getMergePosition(InsertPosition, Block, MergePosition-PositionsToMerge),
  PositionsToMerge \== [], !,
  calculateMergePoints(PositionsToMerge, Block, Points),
  clearPositions(PositionsToMerge),
  insertBlockAtPosition(MergePosition, Points),
  currentGrid(MergedGrid),
  PositionsToApplyGravity = [MergePosition | PositionsToMerge],
  getColumnsToApplyGravity(PositionsToApplyGravity, ColumnsToApplyGravity),
  initLists(PositionsToApplyGravity, ColumnsToApplyGravity),
  applyGravity(Effects).

processMerge(_InsertedBlock-_InsertPosition, []).

% ------------------------------------------------------------------------------
% getMergePosition(+Grid: list(number), +NumColumns: integer, +InsertPosition: integer, +Block: number, +LastUpdatedPositions: list(number), -MergePosition-PositionsToMerge: pair)
%
% Identifies the position to merge blocks and the list of adjacent positions with the
% same block value, prioritizing merges based on adjacency count and position.
% ------------------------------------------------------------------------------

getMergePosition(InsertPosition, Block, Merge-Position-PositionsToMerge) :-
  currentLastUpdatedPositions(LastUpdatedPositions),
  checkAdjacents(LastUpdatedPositions, InsertPosition, Block, AdjacentPositions),
  checkAdjacentsPossibleMerges(LastUpdatedPositions, InsertPosition-AdjacentPositions, Block, MergePosition-PositionsToMerge).

% ------------------------------------------------------------------------------
% checkAdjacents(+Grid: list(number), +NumColumns: integer, +Position: integer, +Block: number, -AdjacentPositions: list(number))
%
% Finds all adjacent positions (up, left, right, down) containing the same block value
% as the specified block at the given position.
% ------------------------------------------------------------------------------

checkAdjacents(LastUpdatedPositions, Position, Block, AdjacentPositions) :-
  currentGrid(Grid),
  findall(Pos, (
    member(Dir, [up, left, right, down]),
    adjPosition(Dir, Position, Pos),
    nth0(Pos, Grid, Value),
    \+ member(Pos, LastUpdatedPositions),
    Value == Block
  ), AdjacentPositions).

% ------------------------------------------------------------------------------
% adjPosition(+Direction: atom, +Position: integer, -AdjacentPosition: integer)
%
% Determines the adjacent position in the specified direction (up, left, right, down)
% based on the current position in the grid.
% ------------------------------------------------------------------------------

adjPosition(up, Position, Up) :-
  getUpperAdjacentPosition(Position, Up).

adjPosition(left, Position, Left) :- 
  getLeftAdjacentPosition(Position, Left).

adjPosition(right, Position, Right) :- 
  getRightAdjacentPosition(Position, Right).

adjPosition(down, Position, Down) :- 
  getDownAdjacentPosition(Position, Down).

% ------------------------------------------------------------------------------
% getUpperAdjacentPosition(+Position: integer, -Up: integer)
%
% Calculates the position directly above the given position in the same column,
% ensuring it is within the grid bounds.
% ------------------------------------------------------------------------------

getUpperAdjacentPosition(Position, Up) :-
  gridNumColumns(NumColumns),
  Up is Position - NumColumns,
  Up >= 0.

% ------------------------------------------------------------------------------
% getLeftAdjacentPosition(+Position: integer, -Left: integer)
%
% Calculates the position to the left of the given position, ensuring it is not at
% the left edge of the grid.
% ------------------------------------------------------------------------------

getLeftAdjacentPosition(Position, Left) :-
  gridNumColumns(NumColumns),
  Position mod NumColumns =\= 0,
  Left is Position - 1.

% ------------------------------------------------------------------------------
% getRightAdjacentPosition(+Position: integer, -Right: integer)
%
% Calculates the position to the right of the given position, ensuring it is not at
% the right edge of the grid.
% ------------------------------------------------------------------------------

getRightAdjacentPosition(Position, Right) :-
  gridNumColumns(NumColumns),
  (Position + 1) mod NumColumns =\= 0,
  Right is Position + 1.

% ------------------------------------------------------------------------------
% getDownAdjacentPosition(+Position: integer, -Down: integer)
%
% Calculates the position directly below the given position in the same column,
% ensuring it is within the grid bounds.
% ------------------------------------------------------------------------------

getDownAdjacentPosition(Position, Down) :-
  currentGrid(Grid),
  gridNumColumns(NumColumns),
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

checkAdjacentsPossibleMerges(VisitedPositions, InsertPosition-AdjacentPositions, Block, MergePosition-PositionsToMerge) :-
  calculateAllMergeOptions(VisitedPositions, InsertPosition-AdjacentPositions, Block, PossibleMergeOptions),
  findBestMergeOptions(PossibleMergeOptions, BestOptions),
  selectMergeByPriority(BestOptions, AdjacentPositions, InsertPosition, MergePosition-PositionsToMerge).

%--------------------------------------------------------------------------------
% calculateAllMergeOptions(+VisitedPositions: list(number), +InsertPosition-AdjacentPositions: pair, +Block: number, -PossibleMergeOptions: list(pair))
% Calculates all possible merge options by checking adjacent positions
% and counting the number of adjacent blocks that can be merged with the given block.
% The result is a  3-tuple of the form Amount-AdjacentPositions-InsertPosition.
%--------------------------------------------------------------------------------

calculateAllMergeOptions(VisitedPositions, InsertPosition-AdjacentPositions, Block, PossibleMergeOptions) :-
  length(AdjacentPositions, AmountOfAdjacentPositions),
  findall(NewAmountOfAdjacentPositions-NewAdjacentPositions-AdjacentPos, (
    member(AdjacentPos, AdjacentPositions),
    checkAdjacents(VisitedPositions, AdjacentPos, Block, NewAdjacentPositions),
    length(NewAdjacentPositions, NewAmountOfAdjacentPositions),
    NewAmountOfAdjacentPositions >= AmountOfAdjacentPositions
  ), PossibleAdjacentMergePositions),
  append([AmountOfAdjacentPositions-AdjacentPositions-InsertPosition], PossibleAdjacentMergePositions, PossibleMergeOptions).

%---------------------------------------------------------------------------------
% findBestMergeOptions(+MergeOptions: list(pair), -BestOptions: list(pair))
% Finds the best merge options by selecting the ones with the maximum number of adjacent positions.
%----------------------------------------------------------------------------------

findBestMergeOptions(MergeOptions, BestOptions) :-
  max_member(Amount-_AdjacentPositions-_InsertPosition, MergeOptions),
  findall(
    Amount-_AdjacentPositions-_InsertPosition, 
    member(Amount-_AdjacentPositions-_InsertPosition, MergeOptions
  ), BestOptions).

% ------------------------------------------------------------------------------
% selectMergeByPriority(+BestOptions: list(pair), +AdjacentPositions: list(number), +InsertPosition: integer, +LastUpdatedPositions: list(number), -MergePosition-PositionsToMerge: pair)
%
% Selects the merge position based on priority:
% 1. If there are adjacent positions, selects the upper position if available.
% 2. If no upper position, selects the last updated position if available.  
% 3. If neither, selects any valid position from the best options.
%-------------------------------------------------------------------------------

selectMergeByPriority(BestOptions, AdjacentPositions, InsertPosition, UpperPosition-PositionsToMerge) :-
  append(AdjacentPositions, [InsertPosition], AllAvailablePositions),
  selectUpperPosition(BestOptions, AllAvailablePositions, UpperPosition-PositionsToMerge), !.

selectMergeByPriority(BestOptions, _AdjacentPositions, _InsertPosition, MergePosition-PositionsToMerge) :-
  selectLastUpdatedPosition(BestOptions, MergePosition-PositionsToMerge), !.

selectMergeByPriority(BestOptions, _AdjacentPositions, _InsertPosition, _LastUpdatedPositions, MergePosition-PositionsToMerge) :-
  selectFirstPositionInBestOptions(BestOptions, MergePosition-PositionsToMerge).

% ------------------------------------------------------------------------------
% selectUpperPosition(+BestOptions: list(pair), +AllAvailablePositions: list(number), -UpperPosition-PositionsToMerge: pair)
%
% Selects the upper position from the best options if it exists, ensuring that
% the upper position is adjacent to the positions to merge.
%-------------------------------------------------------------------------------

selectUpperPosition(BestOptions, AllAvailablePositions, UpperPosition-PositionsToMerge) :-
  getUpperPosition(AllAvailablePositions, AllAvailablePositions, UpperPosition),
  member(_Amount-PositionsToMerge-UpperPosition, BestOptions).

% ------------------------------------------------------------------------------
% selectLastUpdatedPosition(+BestOptions: list(pair), +LastUpdatedPositions: list(number), -Position-PositionsToMerge: pair)
% Selects the last updated position from the best options if it exists, ensuring that 
% the position is in the list of last updated positions and is part of the best options.
%-------------------------------------------------------------------------------

selectLastUpdatedPosition(BestOptions, Position-PositionsToMerge) :-
  currentLastUpdatedPositions(LastUpdatedPositions),
  member(Position, LastUpdatedPositions),
  member(_Amount-PositionsToMerge-Position, BestOptions).

% ------------------------------------------------------------------------------
% selectFirstPositionInBestOptions(+BestOptions: list(pair), -MergePosition-PositionsToMerge: pair)
% Selects any valid position from the best options, ensuring that the position is part of the best options.
%--------------------------------------------------------------------------------

selectFirstPositionInBestOptions(BestOptions, MergePosition-PositionsToMerge) :-
  member(_Amount-PositionsToMerge-MergePosition, BestOptions).

%--------------------------------------------------------------------------------
% getUpperPosition(+Adjacents: list(number), +Rest: list(number), -UpperPos: integer)
% Finds the upper position in the list of adjacent positions. If no upper position
% is found, returns -1.
%--------------------------------------------------------------------------------

getUpperPosition([], _Adjacents, -1).

getUpperPosition([Position | _RestOfPositions], Adjacents, Position) :-
  gridNumColumns(NumColumns),
  ExpectedBelow is Position + NumColumns,
  member(ExpectedBelow, Adjacents), !.

getUpperPosition([_Position | Rest], Adjacents, UpperPos) :-
  getUpperPosition(Rest, Adjacents, UpperPos).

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
% clearPositions(+Grid: list(number), +Positions: list(number), -ClearedGrid: list(number))
%
% Clears the specified positions in the grid by setting them to '-', resulting in an
% updated grid.
% ------------------------------------------------------------------------------

clearPositions(Positions) :-
  forall(member(Pos, Positions), insertBlockAtPosition(Pos, '-')).

%TODO revisar estos metodos para utilizar los dinamicos, y ver si se pueden optimizar.
%Antes de borrar el parametro grid hay que ver si se 
% ------------------------------------------------------------------------------
% removeSmallestIfIsANewBlock(+Grid: list(number), +NumColumns: integer, +MaxMerge: number, +AccumulatedEffects: list, -FinalEffects: list, -NewGrid: list)
% Checks if the maximum merge value is a new block (greater than the current max grid number).
% If it is a new block, removes the smallest block from the grid and applies gravity.
% If it is not a new block, returns the accumulated effects and the original grid.
% ------------------------------------------------------------------------------

removeSmallestIfIsANewBlock(MaxMerge, AccumulatedEffects, FinalEffects, NewGrid) :-
  isANewBlock(MaxMerge), !,
  removeSmallest(MaxMerge, AccumulatedEffects, FinalEffects, NewGrid).

removeSmallestIfIsANewBlock(_MaxMerge, AccumulatedEffects, AccumulatedEffects, Grid):-
  currentGrid(Grid).

%--------------------------------------------------------------------------------
% isANewBlock(+Block: number)
% Checks if the block is a new block by comparing it with the current maximum grid number.
%--------------------------------------------------------------------------------

isANewBlock(Block) :-
  maxGridNumber(CurrentMax),
  Block > CurrentMax.

%--------------------------------------------------------------------------------

removeSmallest(MaxBlock, AccumulatedEffects, AccumulatedEffects, Grid) :-
  member(MaxBlock,[2, 4, 8, 16, 32, 64, 128, 256, 512]), !,
  currentGrid(Grid).
  
removeSmallest(MaxBlock, AccumulatedEffects, FinalEffects, LastGrid) :-
  MaxBlock is 1024,
  BlockToRemove is 2,
  removeNumberFromGrid(BlockToRemove, AccumulatedEffects, FinalEffects, LastGrid), !.

removeSmallest(MaxBlock, AccumulatedEffects, FinalEffects,LastGrid) :-
  MaxBlock is 2048,
  BlockToRemove is 4,
  removeNumberFromGrid(BlockToRemove, AccumulatedEffects, FinalEffects, LastGrid), !.

removeSmallest(MaxBlock, AccumulatedEffects, FinalEffects,LastGrid) :-
  MaxBlock is 4096,
  BlockToRemove is 8,
  removeNumberFromGrid(BlockToRemove, AccumulatedEffects, FinalEffects, LastGrid), !.

removeSmallest(MaxBlock, AccumulatedEffects, AccumulatedEffects, Grid) :-
  MaxBlock is 8192, !,
  currentGrid(Grid).

removeSmallest(MaxBlock, AccumulatedEffects, FinalEffects, LastGrid) :-
  getGameBaseNumber(Base),
  BlockDivisor is Base ** 10,
  BlockToRemove is MaxBlock // BlockDivisor,
  removeNumberFromGrid(BlockToRemove, AccumulatedEffects, FinalEffects, LastGrid), !.

%-------------------------------------------------------------------------------
% removeNumberFromGrid(+Grid: list(number), +NumColumns: integer, +Number: number, +AccumulatedEffects: list, -FinalEffects: list, -LastGrid: list)
% Removes the specified number from the grid, clears its positions, applies gravity
% to the affected columns, and updates the effects list. The LastGrid is extracted
%-------------------------------------------------------------------------------

removeNumberFromGrid(Number, AccumulatedEffects, FinalEffects, LastGrid) :-
  currentGrid(Grid),
  gridLength(Length),
  findall(Position, (nth0(Position, Grid, Number), Position < Length ), Positions),
  clearPositions(Positions),
  currentGrid(ClearedGrid),
  AccumulatedColumnsToApplyGravity = [],
  getColumnsToApplyGravity(Positions, NumColumns, AccumulatedColumnsToApplyGravity, UniqueColumns),
  LastUpdatedPositions = [],
  append(AccumulatedEffects,[effect(ClearedGrid, [])], NewAccumulatedEffects),
  applyGravity(UniqueColumns, LastUpdatedPositions, NewAccumulatedEffects, FinalEffects),
  %TODO hay que ver si hace falta el parametro lastGrid, ahora con el predicado dinamico currentGrid
  %Hay que ver si se puede sacar el acomulatedEffects.
  extractLastGridInEffectsList(FinalEffects, LastGrid).

%-------------------------------------------------------------------------------
% extractLastGridInEffectsList(+Effects: list(effect), -LastGrid: list)
% Extracts the grid from the last effect in the effect list. Returns an empty listif the effect list is empty.
% ------------------------------------------------------------------------------Ñ

extractLastGridInEffectsList([], []) :- !.

extractLastGridInEffectsList([effect(Grid, _) | []], Grid) :- !.

extractLastGridInEffectsList([effect(_, _) | Rest], LastGrid) :- 
  extractLastGridInEffectsList(Rest, LastGrid), !.

% ------------------------------------------------------------------------------  
% getColumnsToApplyGravity(+PositionsToMerge: list(number), -ColumnsToApplyGravity: list(number))
%
% Given a list of positions, computes the corresponding column indices and
% returns the unique ones (no duplicates).
% ------------------------------------------------------------------------------

getColumnsToApplyGravity(PositionsToMerge, UniqueColumns) :-
  maplist(getColumn, PositionsToMerge, AllColumns),
  list_to_set(AllColumns, UniqueColumns).

% ------------------------------------------------------------------------------  
% getColumn(+Position: integer, -Column: integer)
%
% Calculates the column index of a given position in the grid using modulo.
% Requires gridNumColumns/1 to be defined dynamically elsewhere.
% ------------------------------------------------------------------------------

getColumn(Position, Column) :-
  gridNumColumns(NumColumns),
  Column is Position mod NumColumns.

% ------------------------------------------------------------------------------
% applyGravity(+Grid: list(number), +NumColumns: integer, +ColumnsToApplyGravity: list(number), +LastUpdatedPositions: list(number), +AccumulatedEffects: list, -FinalEffects: list)
%
% Applies gravity to the specified columns by moving blocks upward, updates the grid,
% and checks for new collisions, accumulating effects for each operation.
% ------------------------------------------------------------------------------

applyGravity([effect(MovedUpGrid, []) | Effects]) :-
  currentColumnsToApplyGravity(CurrentColumnsToApplyGravity),
  CurrentColumnsToApplyGravity \== [], !,
  moveColumnsUp(ColumnsToApplyGravity),
  currentGrid(MovedUpGrid),
  updateColumnsToApplyGravityInNextRender([]),
  updateLastUpdatedPositionsInNextRender([]),
  checkCollisions([], _, MovedUpGrid, MovedUpGrid, NumColumns, ColumnsToApplyGravity, AccumulatedNewColumnsToApplyGravity, LastUpdatedPositions, AccumulatedUpdatedPositions, NewColumnsToApplyGravity, GridAfterMovingColumnsUp, NewUpdatedPositions, MaxMerge-CumulativeMerges),  
  Effects = [effect(GridAfterMovingColumnsUp, [newBlock(CumulativeMerges)]) | RestOfEffects],
  %removeSmallestIfIsANewBlock(GridAfterMovingColumnsUp, MovedUpGrid, NumColumns, MaxMerge, RestOfEffects, NewAccumulatedEffects, NewGrid),
  applyGravity(FinalEffects).

applyGravity([]).

% ------------------------------------------------------------------------------
% moveColumnsUp(+Grid: list(number), +NumColumns: integer, +ColumnsToMoveUp: list(number), -FinalGrid: list(number))
%
% Moves all blocks in the specified columns upward to fill empty spaces, processing
% each column individually and updating the grid.
% ------------------------------------------------------------------------------

moveColumnsUp(Columns) :-
  forall(member(Col, Columns), moveColumnUpToTheTop(Col)).

% ------------------------------------------------------------------------------
% moveColumnUpToTheTop(+Grid: list(number), +NumColumns: integer, +Column: integer, -FinalGrid: list(number))
%
% Moves all blocks in a single column upward, filling empty spaces at the bottom with
% '-', resulting in an updated grid.
% ------------------------------------------------------------------------------

moveColumnUpToTheTop(Column) :-
  getColumnBlocks(Column, Blocks),
  insertBlocks(Column, Blocks).

% ------------------------------------------------------------------------------
% extractColumnBlocksRecursive(+Grid: list(number), +NumColumns: integer, +Position: integer, +Acc: list(number), -Result: list(number))
%
% Recursively extracts non-empty blocks from a column, accumulating them in reverse
% order for later reversal.
% ------------------------------------------------------------------------------

getColumnBlocks(CurrentPosition, []) :-
  gridLength(GridLength),
  CurrentPosition >= GridLength, !.

getColumnBlocks(CurrentPosition, [Block | Blocks]) :-
  currentGrid(Grid),
  gridNumColumns(NumColumns),
  nth0(CurrentPosition, Grid, Block),
  number(Block), !,
  NewPosition is CurrentPosition + NumColumns,
  getColumnBlocks(NewPosition, Blocks).

getColumnBlocks(CurrentPosition, Blocks) :-
  gridNumColumns(NumColumns),
  NewPosition is CurrentPosition + NumColumns,
  getColumnBlocks(NewPosition, Blocks).

% ------------------------------------------------------------------------------
% insertBlocks(+Grid: list(number), +NumColumns: integer, +InsertPosition: integer, +Blocks: list(number), -FinalGrid: list(number))
%
% Inserts a list of blocks into a column starting at the specified position, filling
% remaining positions with '-' if necessary.
% ------------------------------------------------------------------------------

insertBlocks(InsertPosition, _Blocks) :- 
  gridLength(GridLength),
  InsertPosition >= GridLength, !.

insertBlocks(InsertPosition, []) :- 
  gridNumColumns(NumColumns),
  insertBlockAtPosition(InsertPosition, '-'),
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(NewInsertPosition, []).

insertBlocks(InsertPosition, [Block | RestOfBlocks]) :-
  gridNumColumns(NumColumns),
  insertBlockAtPosition(InsertPosition, Block),
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(NewInsertPosition, RestOfBlocks).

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