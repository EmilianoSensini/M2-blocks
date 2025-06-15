:- module(proylcc, 
  [  
    randomBlock/1,
    shoot/5
  ]
).

:- dynamic maxGridNumber/1.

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
% grid contains no numbers (i.e., is empty or only has '-'). Otherwise, selects a random
% block from a calculated power-of-two range using efficient exponentiation.
% ------------------------------------------------------------------------------

randomBlock(Block) :-
  maxGridNumber(MaxGridNumber),
  randomBlockRangeLimits(MaxGridNumber, MinRange, MaxRange),
  generateRandomBlockValue(MinRange, MaxRange, Block), !.

randomBlock(2).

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
  random_between(StartExponent, EndExponent, RandExponent),
  Block is Base ** RandExponent.

% ------------------------------------------------------------------------------  
% calculatePowerExponent(+Base: number, +Value: number, -Exponent: number)
%
% Computes the integer exponent such that Base^Exponent = Value.
% Assumes that Value is an exact power of Base.
% ------------------------------------------------------------------------------

calculatePowerExponent(Base, Value, Exponent) :-
  Exponent is integer(log(Value) / log(Base)).