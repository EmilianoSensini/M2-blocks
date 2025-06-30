import { 
  delay 
} from "../utils";
import {
  EffectTerm, 
  EliminatedPopup 
} from "../types/game";
import { 
  GameState 
} from "../hooks/useGameState";

const MIN_POSSIBLE_COMBO = 2;

export class AnimationService {
  constructor(
    private base: number,
    private dispatch: (action: any) => void,
    private getState: () => GameState,
  ) {}

  async animateEffect(effects: EffectTerm[]): Promise<EliminatedPopup | null> {
    if (effects.length === 0) {
      this.dispatch({ type: "SET_ANIMATION_STATE", payload: { gameStatus: "READY" } });
      return null;
    }

    let lastGrid = this.getState().grid;
    let lastCombo = -1;
    let pendingElimination: EliminatedPopup | null = null;
    let comboDetected: number | null = null;

    for (const effect of effects) {
      const [
        effectGrid,
        effectInfo,
        currentCombo,
        shootMaxNumber,
        movedUpCols,
        insertPosition,
        mergedPos,
      ] = effect.args;

      if (currentCombo !== lastCombo && currentCombo > MIN_POSSIBLE_COMBO) {
        lastCombo = currentCombo;
        comboDetected = currentCombo;
      }

      this.dispatch({
        type: "SET_GRID",
        grid: effectGrid,
        previousGrid: lastGrid,
      });
      lastGrid = effectGrid;

      const scoreDelta = effectInfo.reduce(
        (acc, { functor, args }) => (functor === "newBlock" ? acc + args[0] : acc),
        0
      );
      this.dispatch({ type: "INCREMENT_SCORE", scoreDelta });

      const exponent = Math.round(Math.log(shootMaxNumber) / Math.log(this.base));
      if (shootMaxNumber > this.getState().maxNumber && exponent >= 10) {
        let removed = 0;
        switch (exponent) {
          case 10:
            removed = this.base;
            break;
          case 11:
            removed = this.base ** 2;
            break;
          case 12:
            removed = this.base ** 3;
            break;
          case 13:
            this.dispatch({
              type: "SET_ANIMATION_STATE",
              payload: { maxNumber: shootMaxNumber },
            });
            break;
          case 14:
            removed = this.base ** 4;
            break;
          default:
            removed = shootMaxNumber / this.base ** 10;
            break;
        }

        if (exponent !== 13) {
          pendingElimination = { VALUE: removed, MAX: shootMaxNumber };
          this.dispatch({ type: "SET_REMOVED", removed });
          this.dispatch({
            type: "SET_ANIMATION_STATE",
            payload: { maxNumber: shootMaxNumber },
          });
        }
      }

      this.dispatch({
        type: "SET_ANIMATION_STATE",
        payload: {
          movedUpColumns: movedUpCols,
          shotPosition: insertPosition,
          mergedPositions: mergedPos,
        },
      });

      await delay(375);
    }

    this.dispatch({ type: "SET_ANIMATION_STATE", payload: { gameStatus: "READY" } });

    if (comboDetected !== null) {
      this.dispatch({ type: "SET_COMBO", combo: comboDetected });
      await delay(750);
      this.dispatch({ type: "SET_COMBO", combo: null });
    }

    if (pendingElimination) {
      this.dispatch({ type: "SET_ELIMINATED_POPUP", eliminatedPopup: pendingElimination });
    }

    return pendingElimination;
  }
}
