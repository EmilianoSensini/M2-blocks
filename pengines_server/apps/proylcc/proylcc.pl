:- module(proylcc, 
  [  
    randomBlock/1,
    shoot/3,
    isGridFull/1,
    setGameBaseNumber/1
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
:- dynamic tempGrid/1.
:- dynamic currentCombo/1.
:- dynamic actualMaxMerge/1.
:- dynamic gameBaseNumber/1.



% ------------------------------------------------------------------------------
% setGameBaseNumber(+Base: number)
%
% Sets the base number used for game operations by updating the dynamic fact.
% ------------------------------------------------------------------------------
setGameBaseNumber(Base) :-
  retractall(gameBaseNumber(_)),  % Removes any existing base setting
  asserta(gameBaseNumber(Base)).  % Adds the new base number

%---------------------------------------------------------------------------------
% initGame(+Grid: list, +NumColumns: number)
%
% Initializes the game state by resetting and asserting all necessary dynamic predicates 
% for a fresh start.
%---------------------------------------------------------------------------------

initGame(Grid, NumColumns) :-
  retractall(gameBaseNumber(_)),
  retractall(maxGridNumber(_)),
  retractall(currentGrid(_)),
  retractall(currentLastUpdatedPositions(_)),
  retractall(currentColumnsToApplyGravity(_)),
  retractall(gridNumColumns(_)),
  retractall(gridLength(_)),
  asserta(gameBaseNumber(2)),
  asserta(currentGrid(Grid)),
  findMaxNumberInGrid(Grid, MaxNumber),
  asserta(maxGridNumber(MaxNumber)),
  asserta(currentLastUpdatedPositions([])),
  asserta(currentColumnsToApplyGravity([])),
  asserta(gridNumColumns(NumColumns)),
  length(Grid, Length),
  asserta(gridLength(Length)).

%---------------------------------------------------------------------------------
% findMaxNumberInGrid(+Grid: list, -MaxNumber: number)
%
% Extracts all numbers from Grid and returns the maximum in MaxNumber.
% If no numbers are present, MaxNumber is 0.
%---------------------------------------------------------------------------------


findMaxNumberInGrid(Grid, MaxNumber) :-
    findall(Num, (member(Num, Grid), number(Num)), OnlyGridNumbers),
    OnlyGridNumbers \== [],
    !,
    max_member(MaxNumber, OnlyGridNumbers).

findMaxNumberInGrid(_, 0).

%---------------------------------------------------------------------------------



% ==============================================================================
% SECTION: GENERADOR DE NÚMEROS RANDOM
% ==============================================================================



% ------------------------------------------------------------------------------  
% randomBlock(-Block: number)
%
% Generates a random block based on the maximum value in the grid. Returns the base number 
% if the grid contains no numbers (i.e., only has '-'). Otherwise, selects a random
% block from a calculated power-of-base range using efficient exponentiation.
% ------------------------------------------------------------------------------

randomBlock(Block) :-
  maxGridNumber(0), !,
  gameBaseNumber(Block).

randomBlock(Block) :-
  maxGridNumber(MaxGridNumber),
  randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange),
  generateRandomBlockValue(MinRange, MaxRange, Block).

% ------------------------------------------------------------------------------  
% randomBlockRangeLimits(+MaxGridNumber: number, -MinRange: number, -MaxRange: number)
%
%
% Computes Min and Max range limits for random blocks based on MaxGridNumber,
% using the game's base number and a derived exponent.
% ------------------------------------------------------------------------------

randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange) :-
  gameBaseNumber(Base),
  calculatePowerExponent(Base, MaxGridNumber, Exponent),
  determineRangeLimitsByExponent(Exponent, MinRange, MaxRange).

% ------------------------------------------------------------------------------  
% generateRandomBlockValue(+Start: number, +End: number, -Block: number)
%
% Generates a random block value between Start and End by selecting a random
% exponent within their power range and applying it to the game's base number.
% ------------------------------------------------------------------------------

generateRandomBlockValue(Start, End, Block) :-
  gameBaseNumber(Base),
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

calculatePowerExponent(_, 0, 0) :- !.

calculatePowerExponent(Base, Value, Exponent) :-
  Exponent is integer(log(Value) / log(Base)).

% ------------------------------------------------------------------------------
% determineRangeLimitsByExponent(+Exponent: number, -MinRange: number, -MaxRange: number)
%
% Determines the minimum and maximum range limits based on a given exponent value.
% The base number is retrieved dynamically, and the resulting range is selected 
% using predefined rules.
% ------------------------------------------------------------------------------
determineRangeLimitsByExponent(Exponent, MinRange, MaxRange) :-
  gameBaseNumber(Base),
  Exponent =< 3, !,
  MinRange is Base,
  MaxRange is Base ** min(Exponent, 2).

determineRangeLimitsByExponent(Exponent, MinRange, MaxRange) :-
  gameBaseNumber(Base),
  Exponent =< 6, !,
  MinRange is Base,
  MaxRange is Base ** (Exponent - 1).

determineRangeLimitsByExponent(Exponent, MinRange, MaxRange) :-
  gameBaseNumber(Base),
  Exponent =< 9, !,
  MinRange is Base,
  MaxRange is Base ** 6.

determineRangeLimitsByExponent(Exponent, MinRange, MaxRange) :-
  gameBaseNumber(Base),
  Exponent =< 11, !,
  MinRange is Base ** (Exponent - 8),
  MaxRange is Base ** 6.

determineRangeLimitsByExponent(Exponent, MinRange, MaxRange) :-
  gameBaseNumber(Base),
  member(Exponent, [12, 13]), !,
  gameBaseNumber(Base), 
  MinRange is Base ** 4,
  MaxRange is Base ** 9.

determineRangeLimitsByExponent(Exponent, MinRange, MaxRange) :-
  gameBaseNumber(Base),
  Exponent >= 14,
  MinRange is Base ** (Exponent - 9),
  MaxRange is Base ** (Exponent - 4).

% ==============================================================================
% SECTION: DISPARO 
% ==============================================================================



% ------------------------------------------------------------------------------
% shoot(+Grid: list, +NumColumns: integer, +Column: integer, +Block: number, -Effects: list)
%
% Simulates inserting a block into a specified column of the grid, handling insertion
% and subsequent merges or gravity effects. Returns a list of effects describing the
% grid state after each operation.
% ------------------------------------------------------------------------------

shoot(Column, Block, [InitialEffect | FinalEffects]) :-
  resetComboAndActualMaxMerge(),
  insertBlockIntoColumn(Column, Block, InsertedBlock-InsertPosition, InitialEffect),
  processMerge(InsertedBlock-InsertPosition, Effects),
  removeSmallestBlockIfNeeded(Effects, FinalEffects).

% ------------------------------------------------------------------------------
% resetComboAndActualMaxMerge()
%
% Resets the combo counter and the current maximum merge value to 0 at the beginning
% of a turn or game.
% ------------------------------------------------------------------------------

resetComboAndActualMaxMerge() :-
  retractall(currentCombo(_)),
  asserta(currentCombo(0)),
  retractall(actualMaxMerge(_)),
  asserta(actualMaxMerge(0)).

% ------------------------------------------------------------------------------  
% insertBlockIntoColumn(+CurrentColumnPosition: integer, +Block: number, -InsertPosition: integer, -UpdatedGrid: list)
%
% Recursive helper predicate. Scans the column (determined by CurrentColumnPosition) from top to bottom:
% - Inserts if it finds '-'.
% - Merges if at bottom and values match.
% - Fails if index is out of bounds.
% ------------------------------------------------------------------------------

% Found an available position in the column and inserted the block there
insertBlockIntoColumn(CurrentColumnPosition, Block, Block-CurrentColumnPosition, effect(UpdatedGrid, [], Combo, MaxMerge, [], CurrentColumnPosition, [])) :-
  currentGrid(Grid),
  gridLength(GridLength),
  CurrentColumnPosition < GridLength,
  nth0(CurrentColumnPosition, Grid, CurrentBlock),
  CurrentBlock == '-', !,
  insertBlockAtPositionInCurrentGrid(CurrentColumnPosition, Block),
  updateMaxGridNumber(Block),
  currentCombo(Combo),
  actualMaxMerge(MaxMerge),
  currentGrid(UpdatedGrid).

% Insert a block into a full column, matching the last block in that column
insertBlockIntoColumn(CurrentColumnPosition, Block, NewBlock-CurrentColumnPosition, effect(UpdatedGrid, [newBlock(NewBlock)], UpdatedCombo, UpdatedActualMaxMerge, [], CurrentColumnPosition, [CurrentColumnPosition])) :-
  currentGrid(Grid),
  gridLength(GridLength),
  gridNumColumns(NumColumns),
  LastRowIndex is GridLength - NumColumns,
  CurrentColumnPosition >= LastRowIndex,
  CurrentColumnPosition < GridLength,
  nth0(CurrentColumnPosition, Grid, CurrentBlock),
  CurrentBlock == Block, !,
  gameBaseNumber(Base),
  NewBlock is Block * Base,
  insertBlockAtPositionInCurrentGrid(CurrentColumnPosition, NewBlock),
  updateGameComboAndMaxMergeAfterMerge(NewBlock, UpdatedCombo, UpdatedActualMaxMerge),
  currentGrid(UpdatedGrid).

% If the position is occupied, proceed to the next one
insertBlockIntoColumn(CurrentColumnPosition, Block, InsertedBlock-InsertPosition, EffectAfterInsert) :-
  gridLength(GridLength),
  gridNumColumns(NumColumns),
  CurrentColumnPosition < GridLength,
  NewColumnPosition is CurrentColumnPosition + NumColumns,
  insertBlockIntoColumn(NewColumnPosition, Block, InsertedBlock-InsertPosition, EffectAfterInsert).

% ------------------------------------------------------------------------------  
% insertBlockAtPositionInCurrentGrid(+Grid: list, +CurrentColumnPosition: integer, +Block: number, -UpdatedGrid: list)
%
% Replaces the element at the specified CurrentColumnPosition in the grid with the new block value,
% returning the updated grid.
% ------------------------------------------------------------------------------

insertBlockAtPositionInCurrentGrid(Position, Block) :-
  currentGrid(Grid),
  length(Left, Position),
  append(Left, [_ | Right], Grid),
  append(Left, [Block | Right], UpdatedGrid),
  updateCurrentGrid(UpdatedGrid).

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

%--------------------------------------------------------------------------------
% incrementComboAndUpdateActualMaxMerge(+Block: number, -UpdatedCombo: integer, -UpdatedActualMaxMerge: integer)
%
% Called after a merge is performed. Increments the combo and updates the max merge.
% Returns both values as arguments, avoiding direct access to dynamic predicates in the caller.
% This simplifies the calling method, reducing it by three lines.
%--------------------------------------------------------------------------------

incrementComboAndUpdateActualMaxMerge(Block, NewCombo, NewActualMaxMerge):-
  incrementCombo(),
  updateActualMaxMerge(Block),
  currentCombo(NewCombo),
  actualMaxMerge(NewActualMaxMerge).

% ------------------------------------------------------------------------------
% updateCurrentGrid(+UpdatedGrid: list)
%
% Dynamically updates current game grid. 
% ------------------------------------------------------------------------------

updateCurrentGrid(NewCurrentGrid) :-
  retractall(currentGrid(_PrevGrid)),
  asserta(currentGrid(NewCurrentGrid)).

% ------------------------------------------------------------------------------
% incrementCombo()
%
% Increases the current combo counter by 1 and updates the dynamic predicate, typically 
% after a successful merge.
% ------------------------------------------------------------------------------

incrementCombo() :-
  retract(currentCombo(CurrentCombo)),
  NewCombo is CurrentCombo + 1,
  asserta(currentCombo(NewCombo)).

% ------------------------------------------------------------------------------
% updateActualMaxMerge(+MaxMerge: number)
%
% Updates the current maximum merge value by comparing it with the new MaxMerge value 
% and keeping the highest one.
% ------------------------------------------------------------------------------

updateActualMaxMerge(MaxMerge) :-
  retract(actualMaxMerge(CurrentActualMaxMerge)),
  NewActualMaxMerge is max(CurrentActualMaxMerge, MaxMerge),
  asserta(actualMaxMerge(NewActualMaxMerge)).



% ==============================================================================
% SECTION: MERGE EFFECTS
% ==============================================================================



% ------------------------------------------------------------------------------
% processMerge(+InsertedBlock: number - InsertPosition: integer, -Effects: list)
%
% Searches for a merge opportunity with the block. If a merge occurs,
% updates the grid, applies gravity to affected columns, and returns a list of
% effects representing the changes triggered by the operation.
% ------------------------------------------------------------------------------

processMerge(InsertedBlock-InsertPosition, Effects) :-
  findMergeOpportunity(InsertPosition, InsertedBlock, MergePosition-PositionsToMerge),
  PositionsToMerge \== [], !,
  executeMerge(InsertedBlock, MergePosition, PositionsToMerge, MergeEffect),
  applyGravityAfterMerge(MergePosition, PositionsToMerge, GravityEffects),
  Effects = [MergeEffect | GravityEffects].

processMerge(_InsertedBlock-_InsertPosition, []).

% ------------------------------------------------------------------------------
% findMergeOpportunity(+InsertPosition, +InsertedBlock, -MergePosition-PositionsToMerge)
%
% Identifies merge opportunities for the inserted block
% ------------------------------------------------------------------------------

findMergeOpportunity(InsertPosition, InsertedBlock, MergePosition-PositionsToMerge) :-
  CurrentlyVisitedPositions = [],
  getMergePosition(CurrentlyVisitedPositions, InsertPosition, InsertedBlock, MergePosition-PositionsToMerge).

% ------------------------------------------------------------------------------
% executeMerge(+InsertedBlock, +MergePosition, +PositionsToMerge, -MergeEffect)
%
% Performs the actual merge operation and creates the merge effect
% ------------------------------------------------------------------------------
executeMerge(InsertedBlock, MergePosition, PositionsToMerge, MergeEffect) :-
  calculateMergePoints(PositionsToMerge, InsertedBlock, Points),
  clearPositions(PositionsToMerge),
  insertBlockAtPositionInCurrentGrid(MergePosition, Points),
  currentGrid(MergedGrid),
  updateGameComboAndMaxMergeAfterMerge(Points, UpdatedCombo, UpdatedActualMaxMerge),
  MergeEffect = effect(MergedGrid, [newBlock(Points)], UpdatedCombo, UpdatedActualMaxMerge, [], -1, [MergePosition]).

% ------------------------------------------------------------------------------
% applyGravityAfterMerge(+MergePosition, +PositionsToMerge, -GravityEffects)
%
% Applies gravity to affected columns after merge and returns gravity effects
% ------------------------------------------------------------------------------
applyGravityAfterMerge(MergePosition, PositionsToMerge, GravityEffects) :-
  PositionsToApplyGravity = [MergePosition | PositionsToMerge],
  getColumnsToApplyGravity(PositionsToApplyGravity, ColumnsToApplyGravity),
  initListsCurrentRender(PositionsToApplyGravity, ColumnsToApplyGravity),
  applyGravity(GravityEffects).

% ------------------------------------------------------------------------------
% getMergePosition(+Grid: list, +NumColumns: integer, +InsertPosition: integer, +Block: number, +LastUpdatedPositions: list(number), -MergePosition-PositionsToMerge: pair)
%
% Identifies the position to merge blocks and the list of adjacent positions with the
% same block value, prioritizing merges based on adjacency count and position.
% ------------------------------------------------------------------------------

getMergePosition(CurrentlyVisitedPositions, InsertPosition, Block, MergePosition-PositionsToMerge) :-
  checkAdjacents(CurrentlyVisitedPositions, InsertPosition, Block, AdjacentPositions),
  checkAdjacentsPossibleMerges(CurrentlyVisitedPositions, InsertPosition-AdjacentPositions, Block, MergePosition-PositionsToMerge).

% ------------------------------------------------------------------------------
% calculateMergePoints(+AdjacentPositions: list(number), +Block: number, -Points: number)
%
% Calculates the points resulting from a merge by multiplying the block value by 2
% raised to the power of the number of adjacent positions.
% ------------------------------------------------------------------------------

calculateMergePoints(AdjacentPositions, Block, Points) :-
  gameBaseNumber(Base),
  length(AdjacentPositions, Exponent),
  Points is Block * (Base ** Exponent).

% ------------------------------------------------------------------------------
% clearPositions(+Grid: list, +Positions: list(number), -ClearedGrid: list)
%
% Clears the specified positions in the grid by setting them to '-', resulting in an
% updated grid.
% ------------------------------------------------------------------------------

clearPositions(Positions) :-
  forall(
    member(Pos, Positions), 
    insertBlockAtPositionInCurrentGrid(Pos, '-')
  ).

% ------------------------------------------------------------------------------
% updateGameComboAndMaxMergeAfterMerge(+Points, -UpdatedCombo, -UpdatedActualMaxMerge)
%
% Updates combo, max merge, and max grid number after a merge
% ------------------------------------------------------------------------------

updateGameComboAndMaxMergeAfterMerge(Points, UpdatedCombo, UpdatedActualMaxMerge) :-
  incrementComboAndUpdateActualMaxMerge(Points, UpdatedCombo, UpdatedActualMaxMerge),
  updateMaxGridNumber(Points).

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
% initListsCurrentRender(+CurrentLastUpdatedPositions: list, +CurrentColumnsToApplyGravity: list)
%
% Resets and initializes the dynamic predicates that track positions and columns involved 
% in the current rendering.
% ------------------------------------------------------------------------------

initListsCurrentRender(CurrentLastUpdatedPositions, CurrentColumnsToApplyGravity) :-
  retractall(currentLastUpdatedPositions(_)),
  retractall(currentColumnsToApplyGravity(_)),
  asserta(currentLastUpdatedPositions(CurrentLastUpdatedPositions)), 
  asserta(currentColumnsToApplyGravity(CurrentColumnsToApplyGravity)).

% ------------------------------------------------------------------------------
% applyGravity(+Grid: list, +NumColumns: integer, +ColumnsToApplyGravity: list(number), +LastUpdatedPositions: list(number), +AccumulatedEffects: list, -FinalEffects: list)
%
% Applies gravity to the specified columns by moving blocks upward, updates the grid,
% and checks for new collisions, accumulating effects for each operation.
% ------------------------------------------------------------------------------

applyGravity(Effects):-
  shouldApplyGravity(), !,
  executeGravityStep(GravityEffects),
  prepareNextRender(),
  applyGravity(RestOfEffects),
  %Uso append y como GravityEffects va a tener 0 o un efecto entonces es eficiente
  append(GravityEffects, RestOfEffects, Effects).
    
applyGravity([]).

% ------------------------------------------------------------------------------
% checkAdjacents(+Grid: list, +NumColumns: integer, +Position: integer, +Block: number, -AdjacentPositions: list(number))
%
% Finds all adjacent positions (up, left, right, down) containing the same block value
% as the specified block at the given position.
% ------------------------------------------------------------------------------

checkAdjacents(CurrentlyVisitedPositions, Position, Block, AdjacentPositions) :-
  currentGrid(Grid),
  findall(Pos, 
    (
      member(Dir, [up, left, right, down]),
      adjPosition(Dir, Position, Pos),
      nth0(Pos, Grid, Value),
      \+ member(Pos, CurrentlyVisitedPositions),
      Value == Block
    ), 
    AdjacentPositions
  ).

% ------------------------------------------------------------------------------
% checkAdjacentsPossibleMerges(+CurrentlyVisitedPositions: list(number), +InsertPosition-AdjacentPositions: pair, +Block: number, -MergePosition-PositionsToMerge: pair)
%
% Evaluates potential merge positions for a given block by analyzing its adjacent cells.
% Determines the most favorable merge target based on the number of equal neighbors.
% Prioritization rules favor: (1) upper positions, (2) recently updated cells, and
% (3) the insert position when ties occur.
% ------------------------------------------------------------------------------

checkAdjacentsPossibleMerges(CurrentlyVisitedPositions, InsertPosition-AdjacentPositions, Block, MergePosition-PositionsToMerge) :-
  calculateAllMergeOptions(CurrentlyVisitedPositions, InsertPosition-AdjacentPositions, Block, PossibleMergeOptions),
  findBestMergeOptions(PossibleMergeOptions, BestOptions),
  selectMergeByPriority(BestOptions, AdjacentPositions, InsertPosition, MergePosition-PositionsToMerge).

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
% shouldApplyGravity()
%
% Succeeds if there are columns pending gravity application, i.e., if the list of 
% currentColumnsToApplyGravity is not empty.
% ------------------------------------------------------------------------------

shouldApplyGravity():-
  currentColumnsToApplyGravity(Columns),
  Columns \== [].

% ------------------------------------------------------------------------------
% executeGravityStep(-Effects: list)
%
% Executes a full gravity cycle: moves blocks up, checks collisions, updates dynamic state,
% and constructs the corresponding effect based on merge results.
% ------------------------------------------------------------------------------

executeGravityStep(Effects):-
  currentColumnsToApplyGravity(CurrentColumnsToApplyGravity),
  moveColumnsUpAndGetEffect(MovedUpGridEffect),
  % Prepare and check collisions
  initListsForNextRender(),
  checkCollisions(CurrentColumnsToApplyGravity, MaxMerge-CumulativeMerges, MergedPositions),
  % Update state
  tempGrid(NewCurrentGrid),
  updateCurrentGrid(NewCurrentGrid),
  % Create effects
  (CumulativeMerges > 0 ->
    updateGameComboAndMaxMergeAfterMerge(MaxMerge, UpdatedCombo, UpdatedActualMaxMerge),
    Effects = [MovedUpGridEffect | [effect(NewCurrentGrid, [newBlock(CumulativeMerges)], UpdatedCombo, UpdatedActualMaxMerge, [], -1, MergedPositions)]]
    ;
    Effects =[MovedUpGridEffect]
  ).

% ------------------------------------------------------------------------------
% prepareNextRender()
%
% Computes and updates the columns and positions to be considered in the next render phase,
% ensuring the game state is ready for the upcoming gravity step.
% ------------------------------------------------------------------------------

prepareNextRender():-
  columnsToApplyGravityInNextRender(NewCurrentColumnsToApplyGravity),
  lastUpdatedPositionsInNextRender(LastUpdatedPositionsInNextRender),
  updateCurrentColumnsToApplyGravity(NewCurrentColumnsToApplyGravity),
  updateCurrentLastUpdatedPositions(LastUpdatedPositionsInNextRender).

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

%--------------------------------------------------------------------------------
% calculateAllMergeOptions(+VisitedPositions: list(number), +InsertPosition-AdjacentPositions: pair, +Block: number, -PossibleMergeOptions: list(pair))
%
% Calculates all possible merge options by checking adjacent positions
% and counting the number of adjacent blocks that can be merged with the given block.
% The result is a  3-tuple of the form Amount-AdjacentPositions-InsertPosition.
%--------------------------------------------------------------------------------

calculateAllMergeOptions(CurrentlyVisitedPositions, InsertPosition-AdjacentPositions, Block, PossibleMergeOptions) :-
  length(AdjacentPositions, AmountOfAdjacentPositions),
  findall(
      NewAmountOfAdjacentPositions-NewAdjacentPositions-AdjacentPos,
      (
          member(AdjacentPos, AdjacentPositions),
          checkAdjacents(CurrentlyVisitedPositions, AdjacentPos, Block, NewAdjacentPositions),
          length(NewAdjacentPositions, NewAmountOfAdjacentPositions),
          NewAmountOfAdjacentPositions >= AmountOfAdjacentPositions
      ),
      PossibleAdjacentMergePositions
  ),
  append(
      [AmountOfAdjacentPositions-AdjacentPositions-InsertPosition],
      PossibleAdjacentMergePositions,
      PossibleMergeOptions
  ).

%---------------------------------------------------------------------------------
% findBestMergeOptions(+MergeOptions: list(pair), -BestOptions: list(pair))
% Finds the best merge options by selecting the ones with the maximum number of adjacent positions.
%----------------------------------------------------------------------------------

findBestMergeOptions(MergeOptions, BestOptions) :-
  max_member(Amount-_-_, MergeOptions),
  findall(
    Amount-AdjacentPositions-MergePosition, 
    member(Amount-AdjacentPositions-MergePosition, MergeOptions),
    BestOptions
  ).

% ------------------------------------------------------------------------------
% selectMergeByPriority(+BestOptions: list(pair), +AdjacentPositions: list(number), +InsertPosition: integer, +LastUpdatedPositions: list(number), -MergePosition-PositionsToMerge: pair)
%
% Selects the merge position based on priority:
% 1. If there are adjacent positions, selects the upper position if available.
% 2. If no upper position, selects the last updated position if available.  
% 3. If neither, selects the first position from the best options.
%-------------------------------------------------------------------------------

selectMergeByPriority(BestOptions, AdjacentPositions, InsertPosition, UpperPosition-PositionsToMerge) :-
  append(AdjacentPositions, [InsertPosition], AllAvailablePositions),
  selectUpperPosition(BestOptions, AllAvailablePositions, UpperPosition-PositionsToMerge), !.

selectMergeByPriority(BestOptions, _AdjacentPositions, _InsertPosition, MergePosition-PositionsToMerge) :-
  selectLastUpdatedPosition(BestOptions, MergePosition-PositionsToMerge), !.

selectMergeByPriority(BestOptions, _AdjacentPositions, _InsertPosition, MergePosition-PositionsToMerge) :-
  selectFirstPositionInBestOptions(BestOptions, MergePosition-PositionsToMerge).

% ------------------------------------------------------------------------------
% moveColumnsUpAndGetEffect(-Effect: effect)
%
% Applies upward movement to the specified columns and constructs an effect.
% ------------------------------------------------------------------------------

moveColumnsUpAndGetEffect(effect(MovedUpGrid, [], ActualCombo, ActualMaxMerge, CurrentColumnsToApplyGravity, -1, [])) :-
  currentColumnsToApplyGravity(CurrentColumnsToApplyGravity),
  moveColumnsUp(CurrentColumnsToApplyGravity),
  currentGrid(MovedUpGrid),
  currentCombo(ActualCombo),
  actualMaxMerge(ActualMaxMerge).

% ------------------------------------------------------------------------------
% initListsForNextRender()
%
% Clears and initializes temporary state for the next render cycle, storing the current 
% grid snapshot and empty lists for updated positions and columns to apply gravity.
% ------------------------------------------------------------------------------

initListsForNextRender() :-
  currentGrid(Grid),
  retractall(lastUpdatedPositionsInNextRender(_)),
  retractall(columnsToApplyGravityInNextRender(_)),
  retractall(tempGrid(_)),
  asserta(lastUpdatedPositionsInNextRender([])),
  asserta(columnsToApplyGravityInNextRender([])),
  asserta(tempGrid(Grid)).

% ------------------------------------------------------------------------------
% checkCollisions(+ColumnsToApplyGravity: list, -MaxMerge-FinalPoints: pair, -MergedPositions: list)
%
% Calculates total merges and points for the affected columns.
% Returns the highest merge and the merged positions.
% ------------------------------------------------------------------------------

checkCollisions(ColumnsToApplyGravity, MaxMerge-FinalPoints, MergedPositions) :-
  checkCollisionsAux(ColumnsToApplyGravity, MergesAndPoints, MergedPositions),
  pairs_keys_values(MergesAndPoints, Maxes, Points),
  max_list(Maxes, MaxMerge),
  sum_list(Points, FinalPoints).

% ------------------------------------------------------------------------------
% updateCurrentColumnsToApplyGravity(+NewCurrentColumnsToApplyGravity: list)
%
% Replaces the current columns-to-apply-gravity list with a new one.
% ------------------------------------------------------------------------------

updateCurrentColumnsToApplyGravity(NewCurrentColumnsToApplyGravity) :-
  retractall(currentColumnsToApplyGravity(_PrevCurrentColumnsToApplyGravity)),
  asserta(currentColumnsToApplyGravity(NewCurrentColumnsToApplyGravity)).

% ------------------------------------------------------------------------------
% updateCurrentLastUpdatedPositions(+NewLastUpdatedPositions: list)
%
% Replaces the current list of last updated positions with a new one.
% ------------------------------------------------------------------------------

updateCurrentLastUpdatedPositions(NewLastUpdatedPositions) :-
  retractall(currentLastUpdatedPositions(_PrevLastUpdatedPositions)),
  asserta(currentLastUpdatedPositions(NewLastUpdatedPositions)).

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
  gridNumColumns(NumColumns),
  gridLength(GridLength),
  Down is Position + NumColumns,
  Down < GridLength.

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
  currentGrid(Grid),
  include(isGridPositionWithNumber(Grid), LastUpdatedPositions, FilteredList),
  member(Position, FilteredList),
  member(_Amount-PositionsToMerge-Position, BestOptions).

  isGridPositionWithNumber(Grid, Pos) :-
  nth0(Pos, Grid, Block),
  number(Block).

% ------------------------------------------------------------------------------
% selectFirstPositionInBestOptions(+BestOptions: list(pair), -MergePosition-PositionsToMerge: pair)
% Selects any valid position from the best options, ensuring that the position is part of the best options.
%--------------------------------------------------------------------------------

selectFirstPositionInBestOptions(BestOptions, MergePosition-PositionsToMerge) :-
  member(_Amount-PositionsToMerge-MergePosition, BestOptions).

% ------------------------------------------------------------------------------
% moveColumnsUp(+Grid: list, +NumColumns: integer, +ColumnsToMoveUp: list(number), -FinalGrid: list)
%
% Moves all blocks in the specified columns upward to fill empty spaces, processing
% each column individually and updating the grid.
% ------------------------------------------------------------------------------

moveColumnsUp(Columns) :-
  forall(
    member(Col, Columns), 
    moveColumnUpToTheTop(Col)
  ).

% ------------------------------------------------------------------------------
% checkCollisionsAux(+Columns: list, -MergeInfo: list, -FinalMergedPositions: list)
%
% Recursively checks block collisions for a list of columns, collects the maximum merge value 
% and points for each, and accumulates all merged positions.
% ------------------------------------------------------------------------------

checkCollisionsAux([], [], []).

checkCollisionsAux([Column | Rest], [MaxMerge-Points | Result], FinalMergedPositions) :-
  updateCurrentColumnsToApplyGravity(Rest),
  checkColumnBlocksCollisions(Column, MaxMerge-Points, [], InnerMergedPositions),
  checkCollisionsAux(Rest, Result, MergedPositions),
  append(InnerMergedPositions, MergedPositions, FinalMergedPositions).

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
% moveColumnUpToTheTop(+Grid: list, +NumColumns: integer, +Column: integer, -FinalGrid: list)
%
% Moves all blocks in a single column upward, filling empty spaces at the bottom with
% '-', resulting in an updated grid.
% ------------------------------------------------------------------------------

moveColumnUpToTheTop(Column) :-
  getColumnBlocks(Column, Blocks),
  insertBlocks(Column, Blocks).

% ------------------------------------------------------------------------------
% checkColumnBlocksCollisions(+OriginalGrid: list, +AccumulatedGrid: list, +NumColumns: integer, +Position: integer, +CurrentColumnsToApplyGravity: list(number), +AccumulatedColumnsToApplyGravity: list(number), -NewColumnsToApplyGravity: list(number), -FinalGrid: list, +LastUpdatedPositions: list(number), +AccumulatedUpdatedPositions: list(number), -NewUpdatedPositions: list(number))
%
% Checks for collisions in a single column, processing merges for blocks with the
% same value, updating the grid, and accumulating new columns and positions affected.
% ------------------------------------------------------------------------------

% Case: position is out of grid bounds
checkColumnBlocksCollisions(Column, 0-0, AccumulatedMergedPositions, AccumulatedMergedPositions) :-  
  gridLength(GridLength),
  Column >= GridLength, !.

% Case: block already visited
checkColumnBlocksCollisions(Column, MaxMerge-FinalPoints, AccumulatedMergedPositions, FinalMergedPositions) :-
  currentGrid(CurrentGrid),
  lastUpdatedPositionsInNextRender(LastUpdatedPositionsInNextRender),
  gridNumColumns(NumColumns),
  nth0(Column, CurrentGrid, Block),
  number(Block), 
  member(Column, LastUpdatedPositionsInNextRender), !,
  NextPosition is Column + NumColumns,
  checkColumnBlocksCollisions(NextPosition, MaxMerge-FinalPoints, AccumulatedMergedPositions, FinalMergedPositions).

% Case: process current block
checkColumnBlocksCollisions(Column, FinalMaxMerge-FinalPoints, AccumulatedMergedPositions, FinalMergedPositions) :- 
  currentGrid(CurrentGrid),
  gridNumColumns(NumColumns),
  nth0(Column, CurrentGrid, Block),
  number(Block), !,
  processBlockAtPosition(Column, Block, CurrentMaxMerge-Points, AccumulatedMergedPositions, UpdatedAccumulatedMergedPositions),
  NextPosition is Column + NumColumns,
  checkColumnBlocksCollisions(NextPosition, RestMaxMerge-RestPoints, UpdatedAccumulatedMergedPositions, FinalMergedPositions),
  FinalPoints is Points + RestPoints,
  FinalMaxMerge is max(CurrentMaxMerge, RestMaxMerge).

% Case: end of column reached (encountered '-')
checkColumnBlocksCollisions(Column, MaxMerge-FinalPoints, AccumulatedMergedPositions, FinalMergedPositions) :-
  gridLength(GridLength),
  NextPosition is Column + GridLength,
  checkColumnBlocksCollisions(NextPosition, MaxMerge-FinalPoints, AccumulatedMergedPositions, FinalMergedPositions).

% ------------------------------------------------------------------------------
% getColumnBlocks(+CurrentPosition: number, -Blocks: list)
%
% Retrieves the list of numeric blocks in a column starting from CurrentPosition, scanning
% downward by column steps, and stopping when a non-number or out-of-bound cell is found.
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
% insertBlocks(+InsertPosition: number, +Blocks: list)
%
% Inserts a list of blocks into the grid column-wise starting at InsertPosition. 
% Fills empty spaces with '-' if the block list is exhausted before reaching the grid's bottom.
% ------------------------------------------------------------------------------

insertBlocks(InsertPosition, _Blocks) :- 
  gridLength(GridLength),
  InsertPosition >= GridLength, !.

insertBlocks(InsertPosition, []) :- 
  gridNumColumns(NumColumns),
  insertBlockAtPositionInCurrentGrid(InsertPosition, '-'),
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(NewInsertPosition, []).

insertBlocks(InsertPosition, [Block | RestOfBlocks]) :-
  gridNumColumns(NumColumns),
  insertBlockAtPositionInCurrentGrid(InsertPosition, Block),
  NewInsertPosition is InsertPosition + NumColumns,
  insertBlocks(NewInsertPosition, RestOfBlocks).

% ------------------------------------------------------------------------------
% processBlockAtPosition(+Position: integer, +Block: number, -MaxMerge-Points: pair)
%
% Processes a block at the specified position, checking for possible merges with
% adjacent blocks of the same value. If merges are found, performs them and updates
% the grid and state lists accordingly. Returns the maximum merge value and points
% ------------------------------------------------------------------------------

processBlockAtPosition(Position, Block, MaxMerge-Points, AccumulatedMergedPositions, FinalMergedPositions) :-
lastUpdatedPositionsInNextRender(LastUpdatedPositionsInNextRender),
getMergePosition(LastUpdatedPositionsInNextRender, Position, Block, MergePosition-PositionsToMerge),
PositionsToMerge \== [], !,
append(AccumulatedMergedPositions, [MergePosition], FinalMergedPositions),
performMerge(Block, MergePosition, PositionsToMerge, MaxMerge-Points).

processBlockAtPosition(_, _, 0-0, AccumulatedMergedPositions, AccumulatedMergedPositions).

% ------------------------------------------------------------------------------
% performMerge(+Block: number, +MergePosition: integer, +PositionsToMerge: list(number), -MaxMerge-Points: pair)
%
% Performs the merge operation by calculating the merge points, updating the temporary grid,
% and updating the state lists for the merge. Returns the maximum merge value and points.
% ------------------------------------------------------------------------------

performMerge(Block, MergePosition, PositionsToMerge, MergePoints-MergePoints) :-
  calculateMergePoints(PositionsToMerge, Block, MergePoints),
  updateTempGridForMerge(MergePosition, PositionsToMerge, MergePoints),
  updateStateListsForMerge(MergePosition, PositionsToMerge).

% ------------------------------------------------------------------------------
% updateTempGridForMerge(+MergePosition: integer, +PositionsToMerge: list(number), +MergePoints: number)
%
% Updates the temporary grid by clearing the positions to merge and inserting the merged block
% at the merge position. This prepares the grid for the next render.
% ------------------------------------------------------------------------------

updateTempGridForMerge(MergePosition, PositionsToMerge, MergePoints) :-
  clearTempPositions(PositionsToMerge),
  insertBlockAtPositionInTempGrid(MergePosition, MergePoints).

% ------------------------------------------------------------------------------
% updateStateListsForMerge(+MergePosition: integer, +PositionsToMerge: list(number))
%
% Updates the state lists for the merge operation by updating the last updated positions
% and the columns that need gravity applied after the merge. This ensures that the
% grid state is correctly reflected in the next render.
% ------------------------------------------------------------------------------

updateStateListsForMerge(MergePosition, PositionsToMerge) :-
% Update positions that were modified
  updateLastUpdatedPositionsForMerge(MergePosition, PositionsToMerge),
% Update columns affected by gravity
  updateColumnsForGravityAfterMerge(MergePosition, PositionsToMerge).

%------------------------------------------------------------------------------
% clearTempPositions(+Positions: list)
%
% Replaces each position in the temp grid with a '-' symbol, effectively clearing those cells.
%------------------------------------------------------------------------------

clearTempPositions(Positions) :-
  forall(
    member(Pos, Positions), 
    insertBlockAtPositionInTempGrid(Pos, '-')
  ).

%------------------------------------------------------------------------------
% insertBlockAtPositionInTempGrid(+Position: number, +Block: any)
%
% Inserts a block at a specific position within the temp grid by rebuilding the list 
% with the new value and updating the dynamic predicate accordingly.
%------------------------------------------------------------------------------

insertBlockAtPositionInTempGrid(Position, Block) :-
  tempGrid(TempGrid),
  length(Left, Position),
  append(Left, [_ | Right], TempGrid),
  append(Left, [Block | Right], UpdatedTempGrid),
  updateTempGrid(UpdatedTempGrid).

%------------------------------------------------------------------------------
% updateLastUpdatedPositionsForMerge(+MergePosition: number, +PositionsToMerge: list)
%
% Updates the list of positions considered for rendering after a merge by unifying the current 
% last updated positions with new ones derived from the recent merge.
%------------------------------------------------------------------------------

updateLastUpdatedPositionsForMerge(MergePosition, PositionsToMerge) :-
  lastUpdatedPositionsInNextRender(CurrentLastUpdated),
  PositionsToApplyGravity = [MergePosition | PositionsToMerge],
  ord_union(CurrentLastUpdated, PositionsToApplyGravity, UpdatedLastUpdated),
  updateLastUpdatedPositionsInNextRender(UpdatedLastUpdated).

%------------------------------------------------------------------------------
% updateColumnsForGravityAfterMerge(+MergePosition: number, +PositionsToMerge: list)
%
% Updates the list of columns that should have gravity applied in the next render cycle, 
% based on the positions affected by a merge.
%------------------------------------------------------------------------------

updateColumnsForGravityAfterMerge(MergePosition, PositionsToMerge) :-
  columnsToApplyGravityInNextRender(CurrentColumns),
  PositionsToApplyGravity = [MergePosition | PositionsToMerge],
  getColumnsToApplyGravity(PositionsToApplyGravity, NewColumns),
  ord_union(CurrentColumns, NewColumns, UpdatedColumns),
  updateColumnsToApplyGravityInNextRender(UpdatedColumns).

%------------------------------------------------------------------------------
% updateTempGrid(+NewTempGrid: list)
%
% Replaces the current temporary grid with a new one by updating the dynamic predicate tempGrid/1.
%------------------------------------------------------------------------------

updateTempGrid(NewTempGrid) :-
  retractall(tempGrid(_TempGrid)),
  asserta(tempGrid(NewTempGrid)).

%------------------------------------------------------------------------------
% updateLastUpdatedPositionsInNextRender(+NewLastUpdatedPositionsInNextRender: list)
%
% Replaces the list of last updated positions for the next render cycle with a new one,
% updating the corresponding dynamic predicate.
%------------------------------------------------------------------------------

updateLastUpdatedPositionsInNextRender(NewLastUpdatedPositionsInNextRender) :-
  retractall(lastUpdatedPositionsInNextRender(_PrevLastUpdatedPositionsInNextRender)),
  asserta(lastUpdatedPositionsInNextRender(NewLastUpdatedPositionsInNextRender)).

%------------------------------------------------------------------------------
% updateColumnsToApplyGravityInNextRender(+NewColumnsToApplyGravityInNextRender: list)
%
% Replaces the list of columns to apply gravity in the next render cycle with a new one,
% updating the corresponding dynamic predicate.
%------------------------------------------------------------------------------

updateColumnsToApplyGravityInNextRender(NewColumnsToApplyGravityInNextRender) :-
  retractall(columnsToApplyGravityInNextRender(_PrevColumnsToApplyGravityInNextRender)),
  asserta(columnsToApplyGravityInNextRender(NewColumnsToApplyGravityInNextRender)).



% ==============================================================================
% SECTION: SMALLEST BLOCK CLEANING
% ==============================================================================



% ------------------------------------------------------------------------------
% removeSmallestBlockIfNeeded(+Effects: list, -FinalEffects: list)
%
% Determines whether a smallest block needs to be removed based on the current MaxMerge, 
% applies the removal if necessary, and appends the result to the original Effects list.
% ------------------------------------------------------------------------------

removeSmallestBlockIfNeeded(Effects, FinalEffects) :-
  actualMaxMerge(ActualMaxMerge),
  maxGridNumber(MaxGridNumber),
  ActualMaxMerge =:= MaxGridNumber, !,
  removeSmallestAcordingToMaxMerge(ActualMaxMerge, EffectsAfterRemoveSmallest),
  appendIfNotEmpty(Effects, EffectsAfterRemoveSmallest, FinalEffects).

removeSmallestBlockIfNeeded(Effects, Effects).
% ------------------------------------------------------------------------------
% removeSmallestAcordingToMaxMerge(+MaxBlock: number, -Effects: list)
%
% Removes the smallest block according to the maximum merge value, updating the grid
% and applying gravity effects. The block to remove is determined based on the
% maximum block value in the grid.
% ------------------------------------------------------------------------------

removeSmallestAcordingToMaxMerge(MaxMerge, Effects) :-
  gameBaseNumber(Base),
  calculatePowerExponent(Base, MaxMerge, Exponent),
  removeSmallestByExponent(Exponent, Effects).

removeSmallestByExponent(Exponent, []) :-
  Exponent =< 9, !.

removeSmallestByExponent(10, Effects) :-
  gameBaseNumber(Base),
  BlockToRemove is Base,
  removeNumberFromGridAndApplyGravity(BlockToRemove, Effects), !.

removeSmallestByExponent(11, Effects) :-
  gameBaseNumber(Base),
  BlockToRemove is Base ** 2,
  removeNumberFromGridAndApplyGravity(BlockToRemove, Effects), !.

removeSmallestByExponent(12, Effects) :-
  gameBaseNumber(Base),
  BlockToRemove is Base ** 3,
  removeNumberFromGridAndApplyGravity(BlockToRemove, Effects), !.

removeSmallestByExponent(13, []) :- !.

removeSmallestByExponent(Exponent, Effects) :-
  Exponent >= 14,
  gameBaseNumber(Base),
  BlockToRemove is Base ** (Exponent - 10),
  removeNumberFromGridAndApplyGravity(BlockToRemove, Effects).

%--------------------------------------------------------------------------------
% appendIfNotEmpty(+L1: list, +L2: list, -Result: list)
%
% Appends two lists if the first list is not empty. If the first list is empty
% it simply returns the second list.
%--------------------------------------------------------------------------------

appendIfNotEmpty(L1, L2, Result) :- 
  L2 \== [], !,
  append(L1, L2, Result).

appendIfNotEmpty(L, [], L).

%-------------------------------------------------------------------------------
% removeNumberFromGridAndApplyGravity(+Number: number,-FinalEffects: list, )
%
% Removes the specified number from the grid, clears its positions, applies gravity
% to the affected columns, and updates the effects list.
%-------------------------------------------------------------------------------

removeNumberFromGridAndApplyGravity(Number, []) :-
    findPositionsToClear(Number, []), !. 

removeNumberFromGridAndApplyGravity(Number, FinalEffects) :-
    findPositionsToClear(Number, PositionsToClear),
    PositionsToClear \= [],
    processGridClearingAndGravity(PositionsToClear, FinalEffects).

%-------------------------------------------------------------------------------
% findPositionsToClear(+Number: number, -PositionsToClear: list)
%
% Gathers all positions in the current grid that contain numeric blocks less than or equal
% to the given Number. These positions are candidates for clearing.
%-------------------------------------------------------------------------------

findPositionsToClear(Number, PositionsToClear) :-
  currentGrid(Grid),
  gridLength(Length), 
  findall(Position, 
    (
      nth0(Position, Grid, Value), 
      Position < Length,
      number(Value),
      Value =< Number
      ), PositionsToClear).

%-------------------------------------------------------------------------------
% processGridClearingAndGravity(+PositionsToClear: list, -FinalEffects: list)
%
% Executes the full clearing and gravity logic:
% 1. Clears the specified positions.
% 2. Identifies the affected columns.
% 3. Generates the effect for the grid-clearing event.
% 4. Applies gravity to affected columns.
% 5. Combines all effects into a single FinalEffects list.
%-------------------------------------------------------------------------------

processGridClearingAndGravity(PositionsToClear, FinalEffects) :-
  clearPositions(PositionsToClear),
  getColumnsToApplyGravity(PositionsToClear, UniqueColumnsToApplyGravity),
  createClearGridEffect(ClearGridEffect),
  applyGravityToColumns(UniqueColumnsToApplyGravity, GravityEffects),
  Effects = [ClearGridEffect | GravityEffects],
  removeSmallestBlockIfNeeded(Effects, FinalEffects).

%-------------------------------------------------------------------------------
% createClearGridEffect(-ClearGridEffect: effect)
%
% Constructs an effect that captures the state of the grid after positions were cleared,
% along with the current combo and max merge values.
%-------------------------------------------------------------------------------

createClearGridEffect(ClearGridEffect) :-
  currentGrid(GridAfterClearing),
  currentCombo(ActualCombo),
  actualMaxMerge(ActualMaxMerge),
  ClearGridEffect = effect(GridAfterClearing, [], ActualCombo, ActualMaxMerge, [], -1, []).

%-------------------------------------------------------------------------------
% applyGravityToColumns(+UniqueColumnsToApplyGravity: list, -GravityEffects: list)
%
% Adds the specified columns to the gravity queue and delegates to applyGravity/1 to generate
% the resulting visual or logical effects of gravity being applied.
%-------------------------------------------------------------------------------

applyGravityToColumns(UniqueColumnsToApplyGravity, GravityEffects) :-
  addCurrentColumnsToApplyGravity(UniqueColumnsToApplyGravity),
  applyGravity(GravityEffects).


% ------------------------------------------------------------------------------  
% addCurrentColumnsToApplyGravity(+UniqueColumnsToApplyGravity: list(number))
%
% Adds unique columns to the list of current columns to apply gravity.
% If the columns already exist, they are not added again to avoid duplicates.
% ------------------------------------------------------------------------------

addCurrentColumnsToApplyGravity(UniqueColumnsToApplyGravity):-
  currentColumnsToApplyGravity(CurrentColumnsToApplyGravity),
  append(CurrentColumnsToApplyGravity, UniqueColumnsToApplyGravity, NewColumnsToApplyGravity),
  list_to_set(NewColumnsToApplyGravity, UniqueNewColumnsToApplyGravity),
  updateCurrentColumnsToApplyGravity(UniqueNewColumnsToApplyGravity).

%---------------------------------------------------------------------------------



% ==============================================================================
% SECTION: HINT SHOOT
% ==============================================================================



% ------------------------------------------------------------------------------
% hintShoot(+Block: any, -ComboAndMaxMergeInColumns: list)
%
% Calculates, for each column, the potential Combo and MaxMerge values if the given Block 
% were shot there during the current move. Returns a list of Combo-MaxMerge pairs, one per column.
% ------------------------------------------------------------------------------
/*
hintShoot(_,[0-0, 1-1, 2-2, 3-3, 4-4]).
*/

hintShoot(Block, ComboAndMaxMergeInColumns):-
  hintShootAux(0, Block, ComboAndMaxMergeInColumns).

% ------------------------------------------------------------------------------
% hintShootAux(+ActualColumn: number, +Block: any, -Results: list)
%
% Recursively computes, for each column starting at ActualColumn, the expected Combo and 
% MaxMerge results if the given Block were dropped there. Stops when all columns are evaluated.
% ------------------------------------------------------------------------------

hintShootAux(ActualColumn, Block, [ComboInColumn-MaxMergeInColumn|Rest]):-
  gridNumColumns(NumColumns),
  ActualColumn < NumColumns, !,
  hintShootInColumn(ActualColumn, Block, ComboInColumn-MaxMergeInColumn),
  NextColumn is ActualColumn + 1,
  hintShootAux(NextColumn, Block, Rest).

hintShootAux(ActualColumn, _, []):-
  gridNumColumns(NumColumns),
  ActualColumn >= NumColumns, !.

% ------------------------------------------------------------------------------
% hintShootInColumn(+Column: integer, +Block: number, -Combo: integer, -MaxMerge: integer)
%
% Provides a hint for shooting a block into a specified column, simulating the
% insertion and calculating the resulting combo and maximum merge without modifying
% the actual game state. Returns the combo and maximum merge values as output parameters.
%-- ------------------------------------------------------------------------------

hintShootInColumn(Column, Block, Combo-MaxMerge) :-
  ExistingPredicates = [maxGridNumber, currentGrid, gridLength, gridNumColumns, 
             currentLastUpdatedPositions, currentColumnsToApplyGravity,
             lastUpdatedPositionsInNextRender, columnsToApplyGravityInNextRender,
             tempGrid, currentCombo, actualMaxMerge, gameBaseNumber],       
  storeExistingDynamicPredicates(ExistingPredicates, Context),
  ( shoot(Column, Block, Effects) ->
    getComboAndMaxMerge(Effects, Combo, MaxMerge),
    restoreDynamicPredicates(Context)
    ;  
    Combo is 0,
    MaxMerge is 0,
    restoreDynamicPredicates(Context)
  ).
% ------------------------------------------------------------------------------
% storeExistingDynamicPredicates(+PredicateNames: list, -Context: list)
%
% For each predicate name in the list, attempts to call it dynamically and, if successful, 
% stores its current value in Context as a PredicateName-Value pair.
% ------------------------------------------------------------------------------

storeExistingDynamicPredicates([PredicateName|Rest], Context) :-
  callDynamicPredicate(PredicateName, Value), !,
  storeExistingDynamicPredicates(Rest, RestContext),
  Context = [PredicateName-Value|RestContext].

storeExistingDynamicPredicates([_|Rest], Context) :-
  % If it doesn't exist or fails, continue with the rest.
    storeExistingDynamicPredicates(Rest, Context).

storeExistingDynamicPredicates([], []).

% ------------------------------------------------------------------------------
% getComboAndMaxMerge(+Effects: list, -Combo: number, -MaxMerge: number)
%
% Extracts the Combo and MaxMerge values from the last effect in the Effects list. 
% Defaults to 0 if the list is empty.
% ------------------------------------------------------------------------------

getComboAndMaxMerge(Effects, Combo, MaxMerge) :-
  last(Effects, effect(_, _, Combo, MaxMerge, _, _, _)), !.

getComboAndMaxMerge([], 0, 0).

% ------------------------------------------------------------------------------
% restoreDynamicPredicates(+ExistingPredicates: list, +Context: list)
%
% Restores the state of dynamic predicates:
% - First, retracts all clauses of the given predicate names, regardless of their current values.
% - Then, reconstructs and asserts each predicate with its corresponding stored value from Context.
% ------------------------------------------------------------------------------

restoreDynamicPredicates(Context) :-
  retractallDynamicPredicates(),
  forall(member(PredicateName-Value, Context), assertaDynamicPredicate(PredicateName, Value)).
  
  

% ------------------------------------------------------------------------------
% callDynamicPredicate(+PredicateName: atom, -Value: term)
%
% Calls a dynamic predicate by name and retrieves its value.
% Maps predicate names to their corresponding dynamic predicates to avoid
% sandbox restrictions that prevent dynamic predicate construction.
% Fails if the predicate has no defined facts.
% ------------------------------------------------------------------------------

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = maxGridNumber, !,
  maxGridNumber(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentGrid, !,
  currentGrid(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = gridLength, !,
  gridLength(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = gridNumColumns, !,
  gridNumColumns(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentLastUpdatedPositions, !,
  currentLastUpdatedPositions(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentColumnsToApplyGravity, !,
  currentColumnsToApplyGravity(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = lastUpdatedPositionsInNextRender, !,
  lastUpdatedPositionsInNextRender(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = columnsToApplyGravityInNextRender, !,
  columnsToApplyGravityInNextRender(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = tempGrid, !,
  tempGrid(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentCombo, !,
  currentCombo(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = actualMaxMerge, !,
  actualMaxMerge(Value).

callDynamicPredicate(PredicateName, Value) :-
  PredicateName = gameBaseNumber, !,
  gameBaseNumber(Value).

% ------------------------------------------------------------------------------
% retractallDynamicPredicates
%
% Removes all facts from all dynamic predicates used in the system.
% Clears the current state by retracting all clauses for each dynamic predicate.
% ------------------------------------------------------------------------------

retractallDynamicPredicates() :-
  retractall(maxGridNumber(_)),
  retractall(currentGrid(_)),
  retractall(gridLength(_)),
  retractall(gridNumColumns(_)),
  retractall(currentLastUpdatedPositions(_)),
  retractall(currentColumnsToApplyGravity(_)),
  retractall(lastUpdatedPositionsInNextRender(_)),
  retractall(columnsToApplyGravityInNextRender(_)),
  retractall(tempGrid(_)),
  retractall(currentCombo(_)),
  retractall(actualMaxMerge(_)),
  retractall(gameBaseNumber(_)).

% ------------------------------------------------------------------------------
% assertaDynamicPredicate(+PredicateName: atom, +Value: term)
%
% Asserts a dynamic predicate with the given value.
% Maps predicate names to their corresponding assert operations to avoid
% sandbox restrictions that prevent dynamic predicate construction.
% Uses asserta/1 to add facts at the beginning of the clause database.
% ------------------------------------------------------------------------------

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = maxGridNumber, !,
  asserta(maxGridNumber(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentGrid, !,
  asserta(currentGrid(Value)).
 
assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = gridLength, !,
  asserta(gridLength(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = gridNumColumns, !,
  asserta(gridNumColumns(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentLastUpdatedPositions, !,
  asserta(currentLastUpdatedPositions(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentColumnsToApplyGravity, !,
  asserta(currentColumnsToApplyGravity(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = lastUpdatedPositionsInNextRender, !,
  asserta(lastUpdatedPositionsInNextRender(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = columnsToApplyGravityInNextRender, !,
  asserta(columnsToApplyGravityInNextRender(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = tempGrid, !,
  asserta(tempGrid(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = currentCombo, !,
  asserta(currentCombo(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = actualMaxMerge, !,
  asserta(actualMaxMerge(Value)).

assertaDynamicPredicate(PredicateName, Value) :-
  PredicateName = gameBaseNumber, !,
  asserta(gameBaseNumber(Value)).
% ------------------------------------------------------------------------------



% ==============================================================================
% SECTION: DETECT FULL GRID
% ==============================================================================



% ------------------------------------------------------------------------------
% isGridFull(+ShootBlock: any)
%
% Checks whether the grid is full by examining the last row starting at StartIndex. 
% Delegates the actual evaluation to checkLastRow/3 with the block to be shot and 
% current grid state.
% ------------------------------------------------------------------------------

isGridFull(ShootBlock) :-
  currentGrid(Grid),
  gridNumColumns(NumOfColumns),
  gridLength(GridLength),
  StartIndex is GridLength - NumOfColumns,
  checkLastRow(StartIndex, ShootBlock, Grid).

% ------------------------------------------------------------------------------
% checkLastRow(+Index: number, +ShootBlock: any, +Grid: list)
%
% Recursively checks from the given Index to the end of the grid's last row to determine 
% if there’s space to insert ShootBlock. Continues scanning while numeric blocks differ 
% from ShootBlock. Terminates when the grid boundary is reached.
% ------------------------------------------------------------------------------

checkLastRow(Index, _ShootBlock, _Grid) :-
  gridLength(GridLength),
  Index == GridLength, !.

checkLastRow(Index, ShootBlock, Grid) :-
  nth0(Index, Grid, Block),
  number(Block),
  Block \== ShootBlock,
  NextIndex is Index + 1,
  checkLastRow(NextIndex, ShootBlock, Grid).

