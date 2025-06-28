import { 
  PrologTerm 
} from "./prolog";

export type Grid = (number | "-")[];

// Represents a new block created after a merge
export interface NewBlockTerm extends PrologTerm {
  functor: "newBlock";
  args: [number];
}

// Describes an effect caused by a move
export interface EffectTerm extends PrologTerm {
  functor: "effect";
  args: [
    Grid,             // updated grid
    NewBlockTerm[],   // new blocks created
    number,           // combo count
    number,           // max number reached
    number[],         // moved up columns
    number,           // insert position
    number[]          // merged positions
  ];
}

export const DEFAULT_BASE = 2;

export enum ScreenState {
  HOME = "HOME",
  CUSTOM_BASE = "CUSTOM_BASE",
  GAME = "GAME",
}

export interface EliminatedPopup {
  VALUE: number;
  MAX: number;
}

export enum GameStatus {
  WAITING = "WAITING",
  READY = "READY",
  GAME_OVER = "GAME_OVER",
}
