import { PrologTerm } from '../services/PengineClient';

export type Grid = (number | "-")[];

export interface EffectTerm extends PrologTerm {
  functor: "effect";
  args: [Grid, EffectInfoTerm[]];
}

export type EffectInfoTerm = NewBlockTerm | PrologTerm;

export interface NewBlockTerm extends PrologTerm {
  functor: "newBlock";
  args: [number];
}