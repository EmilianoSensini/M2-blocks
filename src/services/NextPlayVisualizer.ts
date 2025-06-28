import PengineClient from "./PengineClient";
import { 
  GameState 
} from "../hooks/useGameState";
import { 
  QueryBindings 
} from "../types/query";

export class NextPlayVisualizer {
  constructor(
    private pengineClient: PengineClient | null,
    private getState: () => GameState,
    private dispatch: (action: any) => void,
  ) {}

  /**
   * Query Prolog predicate hintShoot with current shoot block.
   * Returns array of { combo, maxMerge } for each column.
   */
  async fetchNextPlayInfo(): Promise<Array<{ combo: number; maxMerge: number }> | null> {
    if (!this.pengineClient) {
      return null;
    }

    const state = this.getState();
    const { shootBlock } = state;
    if (shootBlock === null) return null;

    console.log("SB: " + shootBlock);

    // Query your Prolog predicate hintShoot(Block, ComboAndMaxMergeInColumns)
    const query = `hintShoot(${shootBlock}, ComboAndMaxMergeInColumns)`;

    try {
      const result = await this.pengineClient.query(query);
      console.log("R: " + result);
      if (this.isValidNextPlayResult(result)) {
        console.log(result);
        // Result.ComboAndMaxMergeInColumns assumed to be list of pairs [Combo, MaxMerge]
        return result.ComboAndMaxMergeInColumns.map(
          ([combo, maxMerge]: [number, number]) => ({
            combo,
            maxMerge,
          })
        );
      }
    } catch (err) {
      console.error("Error fetching next plays info:", err);
    }

    return null;
  }

  private isValidNextPlayResult(result: QueryBindings | false): result is QueryBindings & { ComboAndMaxMergeInColumns: [number, number][] } {
    return result && Array.isArray(result.ComboAndMaxMergeInColumns);
  }

  /**
   * Handle user click on column to show next play info.
   */
  async handleColumnSelect(columnIndex: number) {
    const nextPlays = await this.fetchNextPlayInfo();
    if (!nextPlays) return;

    const info = nextPlays[columnIndex];
    if (!info) return;

    this.dispatch({
      type: "SET_NEXT_PLAY_INFO",
      payload: {
        columnIndex,
        combo: info.combo,
        maxMerge: info.maxMerge,
      },
    });
  }
}
