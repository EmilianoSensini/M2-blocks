import { 
  PrologTerm 
} from "./prolog";

export type Grid = (number | "-")[];

export interface EffectTerm extends PrologTerm {
  functor: "effect";
  args: [Grid, NewBlockTerm[], number, number, number[], number, number[]]; // [Grid, Blocks, CurrentCombo, MaxNumber, MovedUpColumns, InsertPosition, MergedPositions]
}

export interface NewBlockTerm extends PrologTerm {
  functor: "newBlock";
  args: [number];
}

export const DEFAULT_BASE = 2;

export enum ScreenState {
  HOME = "HOME",
  CUSTOM_BASE = "CUSTOM_BASE",
  GAME = "GAME",
}