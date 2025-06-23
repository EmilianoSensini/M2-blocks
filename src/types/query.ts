import { 
  EffectTerm, 
  Grid 
} from "./game";

export interface QueryCallbackData {
  resolve: (stg: any) => void;
  reject: (stg: any) => void;
}

export interface QueryCallbacks {

  /**
 * This interface represents a collection of `QueryCallbackData` objects, 
 * where each object is indexed by a dynamically assigned number (`key: number`).
 * The `[]` syntax allows for the creation of key-value pairs dynamically, meaning 
 * that the keys are not predefined and can be added as needed during runtime.
 */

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
