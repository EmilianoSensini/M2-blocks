import PengineClient from "./PengineClient";
import { AnimationService } from "./AnimationService";
import { GameState } from "../hooks/useGameState";
import { QueryBindings } from "../types/query";
import { EffectTerm, EliminatedPopup } from "../types/game";

export class LaneClickHandler {
  constructor(
    private pengineClient: PengineClient | null,
    private animationService: AnimationService,
    private getState: () => GameState,
    private dispatch: (action: any) => void,
  ) {}

  async handleLaneClick(lane: number): Promise<void> {
    const { grid, numOfColumns, shootBlock, nextRandomBlock, gameStatus } = this.getState();
    if (
      gameStatus === "WAITING" ||
      !this.pengineClient ||
      !grid ||
      !numOfColumns ||
      shootBlock === null ||
      nextRandomBlock === null
    ) {
      return;
    }

    const query = `shoot(${lane - 1}, ${shootBlock}, Effects), randomBlock(NextRandomBlock)`;
    try {
      this.dispatch({ type: "SET_ANIMATION_STATE", payload: { gameStatus: "WAITING" } });
      const shotQueryResult = await this.pengineClient.query(query);

      if (this.isValidShotQueryResult(shotQueryResult)) {
        this.dispatch({
          type: "SET_BLOCKS",
          shootBlock: nextRandomBlock,
          nextRandomBlock: shotQueryResult.NextRandomBlock,
        });

        const eliminated: EliminatedPopup | null = await this.animationService.animateEffect(shotQueryResult.Effects);

        if (eliminated !== null) {
          const removed = eliminated.VALUE;

          if (nextRandomBlock !== null && shotQueryResult.NextRandomBlock !== null) {
            if (
              nextRandomBlock <= removed &&
              shotQueryResult.NextRandomBlock > removed
            ) {
              this.dispatch({
                type: "SET_BLOCKS",
                shootBlock: shotQueryResult.NextRandomBlock,
                nextRandomBlock: shotQueryResult.NextRandomBlock,
              });

              try {
                const nextBlockQueryResult = await this.pengineClient.query("randomBlock(NextRandomBlock)");
                if (this.isValidNextBlockQueryResult(nextBlockQueryResult)) {
                  this.dispatch({
                    type: "SET_BLOCKS",
                    shootBlock: shotQueryResult.NextRandomBlock,
                    nextRandomBlock: nextBlockQueryResult.NextRandomBlock,
                  });
                }
              } catch (err) {
                console.error("Error querying next random block:", err);
              }
            } else if (
              nextRandomBlock > removed &&
              shotQueryResult.NextRandomBlock <= removed
            ) {
              try {
                const nextBlockQueryResult = await this.pengineClient.query("randomBlock(NextRandomBlock)");
                if (this.isValidNextBlockQueryResult(nextBlockQueryResult)) {
                  this.dispatch({
                    type: "SET_BLOCKS",
                    shootBlock: nextRandomBlock,
                    nextRandomBlock: nextBlockQueryResult.NextRandomBlock,
                  });
                }
              } catch (err) {
                console.error("Error querying next random block:", err);
              }
            }
          }
        }

        const gridFullQuery = `isGridFull(${nextRandomBlock})`;
        const gridFullQueryResult = await this.pengineClient.query(gridFullQuery);
        if (gridFullQueryResult) {
          this.dispatch({ type: "SET_GAME_OVER", gameOver: true });
        }
      } else {
        this.dispatch({ type: "SET_ANIMATION_STATE", payload: { gameStatus: "READY" } });
      }
    } catch (error) {
      console.error("Error handling lane click:", error);
      this.dispatch({ type: "SET_ANIMATION_STATE", payload: { gameStatus: "READY" } });
    }
  }

  private isValidShotQueryResult(result: QueryBindings | false): result is QueryBindings & {
    Effects: EffectTerm[];
    NextRandomBlock: number;
  } {
    return result && Array.isArray(result.Effects) && typeof result.NextRandomBlock === "number";
  }

  private isValidNextBlockQueryResult(result: QueryBindings | false): result is QueryBindings & {
    NextRandomBlock: number;
  } {
    return result && typeof result.NextRandomBlock === "number";
  }
}
