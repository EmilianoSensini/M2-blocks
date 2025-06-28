import { 
  EffectTerm, 
  Grid 
} from "./game";

export interface QueryCallbackData {
  resolve: (stg: any) => void;
  reject: (stg: any) => void;
}

export interface QueryCallbacks {
  [key: number]: QueryCallbackData;
}

export enum QuerySuccess {
  SUCCESS = 1,
  FAILURE = 0,
}

type QuerySuccessValue = QuerySuccess.SUCCESS | QuerySuccess.FAILURE;

export interface QueryBindings {
  Grid?: Grid;
  Block?: number;
  NextRandomBlock?: number;
  NumOfColumns?: number;
  Effects?: EffectTerm[];
  InsertPosition?: number;
  ComboAndMaxMergeInColumns?: number[]
}

export interface RawQueryResponse extends QueryBindings {
  QueryId: number;
  Success: QuerySuccessValue;
  Error: string;
}

export interface PengineResponse {
  data: RawQueryResponse[];
  more: boolean;
}