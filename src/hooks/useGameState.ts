import { 
  useReducer, 
  useRef 
} from "react";
import { 
  Grid, 
  EliminatedPopup, 
  GameStatus 
} from "../types/game";

export interface GameState {
  grid: Grid | null;
  numOfColumns: number | null;
  score: number;
  shootBlock: number | null;
  nextRandomBlock: number | null;
  gameStatus: GameStatus;
  maxNumber: number;
  previousGrid: Grid | null;
  shotPosition: number;
  movedUpColumns: number[];
  mergedPositions: number[];
  gameOver: boolean;
  eliminatedPopup: EliminatedPopup | null;
  comboToShow: number | null;
  removed: number | null;
}

type GameAction =
  | { type: "SET_INITIAL_STATE"; payload: Partial<GameState> }
  | { type: "SET_GRID"; grid: Grid; previousGrid: Grid }
  | { type: "INCREMENT_SCORE"; scoreDelta: number }
  | { type: "SET_BLOCKS"; shootBlock: number; nextRandomBlock: number }
  | { type: "SET_ANIMATION_STATE"; payload: Partial<GameState> }
  | { type: "SET_GAME_OVER"; gameOver: boolean }
  | { type: "SET_ELIMINATED_POPUP"; eliminatedPopup: EliminatedPopup | null }
  | { type: "SET_COMBO"; combo: number | null }
  | { type: "SET_REMOVED"; removed: number }
  | { type: "RESET_GAME" };

const initialState: GameState = {
  grid: null,
  numOfColumns: null,
  score: 0,
  shootBlock: null,
  nextRandomBlock: null,
  gameStatus: GameStatus.WAITING,
  maxNumber: 0,
  previousGrid: null,
  shotPosition: -1,
  movedUpColumns: [],
  mergedPositions: [],
  gameOver: false,
  eliminatedPopup: null,
  comboToShow: null,
  removed: null,
};

const gameReducer = (state: GameState, action: GameAction): GameState => {
  switch (action.type) {
    case "SET_INITIAL_STATE":
      return { ...state, ...action.payload };
    case "SET_GRID":
      return { ...state, grid: action.grid, previousGrid: action.previousGrid };
    case "INCREMENT_SCORE":
      return { ...state, score: state.score + action.scoreDelta };
    case "SET_BLOCKS":
      return {
        ...state,
        shootBlock: action.shootBlock,
        nextRandomBlock: action.nextRandomBlock,
      };
    case "SET_ANIMATION_STATE":
      return { ...state, ...action.payload };
    case "SET_GAME_OVER":
      return { ...state, gameOver: action.gameOver };
    case "SET_ELIMINATED_POPUP":
      return { ...state, eliminatedPopup: action.eliminatedPopup };
    case "SET_COMBO":
      return { ...state, comboToShow: action.combo };
    case "SET_REMOVED":
      return { ...state, removed: action.removed };
    case "RESET_GAME":
      return { ...initialState, gameStatus: GameStatus.WAITING };
    default:
      return state;
  }
};

export const useGameState = () => {
  const [state, dispatch] = useReducer(gameReducer, initialState);
  const eliminatedChanged = useRef<boolean>(false);

  return { state, dispatch, eliminatedChanged };
};