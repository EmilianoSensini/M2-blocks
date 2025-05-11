import { 
  PrologTerm 
} from "./prolog";

export type Grid = (number | "-")[];

export interface EffectTerm extends PrologTerm {
  functor: "effect";
  args: [Grid, NewBlockTerm[]];
}

export interface NewBlockTerm extends PrologTerm {
  functor: "newBlock";
  args: [number];
}