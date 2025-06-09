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
  processMerge(UpdatedGrid, NumColumns, Column, Block, InsertPosition, AccumulatedEffects, Effects).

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

getAvailablePosition(_, _, CurrentPosition, -1) :- 
  CurrentPosition >= 35, !.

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
  append(Left, [NewElement | Right], UpdatedGrid), !.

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

%-----------------------------------------------------------------------------------------------------------------

processMerge(UpdatedGrid, NumColumns, Column, Block, InsertPosition, AccumulatedEffects, Effects) :-
  checkAdjacents(UpdatedGrid, NumColumns, InsertPosition, Block, Directions, PossibleAdjacentCollisions),
  length(PossibleAdjacentCollisions, AmountOfPossibleMerges), 
  checkAdjacentsPossibleMerges(UpdatedGrid, NumColumns, InsertPosition-AmountOfPossibleMerges, Block, PossibleAdjacentCollisions, MergePosition).
  % CONTINUAR

%---------------------------------------------------------------------------------------------------------------------

checkAdjacents(Grid, NumColumns, Position, Block, [up, right, left], Positions) :-
  findall(Pos, (
    member(Dir, [up, right, left]),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Positions, 3), !.

checkAdjacents(Grid, NumColumns, Position, Block, [up, left], Positions) :-
  findall(Pos, (
    member(Dir, [up, left]),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Positions, 2), !.

checkAdjacents(Grid, NumColumns, Position, Block, [up, right], Positions) :-
  findall(Pos, (
    member(Dir, [up, right]),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Positions, 2), !.

checkAdjacents(Grid, NumColumns, Position, Block, [left, right], Positions) :-
  findall(Pos, (
    member(Dir, [left, right]),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Positions, 2), !.

checkAdjacents(Grid, NumColumns, Position, Block, [up], Positions) :-
  findall(Pos, (
    member(Dir, [up]),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Positions, 1), !.

checkAdjacents(Grid, NumColumns, Position, Block, [left], Positions) :-
  findall(Pos, (
    member(Dir, [left]),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Positions, 1), !.

checkAdjacents(Grid, NumColumns, Position, Block, [right], Positions) :-
  findall(Pos, (
    member(Dir, [right]),
    adj_position(Dir, Position, NumColumns, Pos),
    nth0(Pos, Grid, Value),
    Value == Block
  ), Positions),
  length(Positions, 1), !.

checkAdjacents(_, _, _, _, [], []).

% ------------------------------------------------------------------------------
% adj_position(+Direction: atom, +Position: integer, +NumColumns: integer, -AdjPos: integer)
%
% Obtiene la posición adyacente en la dirección especificada.
% ------------------------------------------------------------------------------

adj_position(up, Position, NumColumns, Up) :- 
  getUpperAdjacentPosition(Position, NumColumns, Up).

adj_position(left, Position, NumColumns, Left) :- 
  getLeftAdjacentPosition(Position, NumColumns, Left).

adj_position(right, Position, NumColumns, Right) :- 
  getRightAdjacentPosition(Position, NumColumns, Right).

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

checkAdjacentsPossibleMerges(UpdatedGrid, NumColumns, InsertPosition-CurrentAmountOfPossibleMerges, Block, AdjacentPositions, MergePosition).
  findall(AdjacentPos-AmountOfPossibleMerges, (
    member(AdjacentPos, AdjacentPositions),
    checkAdjacents(UpdatedGrid, NumColumns, AdjacentPos, Block, Directions, PossibleAdjacentCollisions),
    length(PossibleAdjacentCollisions, AmountOfPossibleMerges),
    AmountOfPossibleMerges > CurrentAmountOfPossibleMerges
    ), PossibleMergePositions).
  (
    PossibleMergePositions == [] -> MergePosition = InsertPosition
  ; 
    max_member(Pos-Amount, _-Amount, PossibleMergePositions),
    MergePosition = Pos
  ).