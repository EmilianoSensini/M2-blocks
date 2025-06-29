import { 
  GameState 
} from "../hooks/useGameState";
import { 
  QueryBindings 
} from "../types/query";
import PengineClient from "./PengineClient";

export class NextPlayVisualizer {
  private cachedShootBlock: number | null = null;
  private cachedComboData: Array<{ combo: number; maxMerge: number }> | null = null;

  constructor(
    private pengineClient: PengineClient | null,
    private getState: () => GameState,
    private dispatch: (action: any) => void,
  ) {}

  async fetchNextPlayInfo(): Promise<Array<{ combo: number; maxMerge: number }> | null> {
    if (!this.pengineClient) return null;

    const state = this.getState();
    const { shootBlock } = state;
    if (shootBlock === null) return null;

    if (this.cachedShootBlock === shootBlock && this.cachedComboData) {
      return this.cachedComboData;
    }

    const query = `hintShoot(${shootBlock}, ComboAndMaxMergeInColumns)`;

    try {
      const result = await this.pengineClient.query(query);
      if (this.isValidNextPlayResult(result)) {
        const rawData = result.ComboAndMaxMergeInColumns;

        const parsedData = rawData.map((term: any) => {
          const [combo, maxMerge] = term.args;
          return { combo, maxMerge };
        });

        this.cachedShootBlock = shootBlock;
        this.cachedComboData = parsedData;

        return parsedData;
      }
    } catch (err) {
      console.error("Error fetching next plays info:", err);
    }

    return null;
  }

  private isValidNextPlayResult(result: QueryBindings | false): result is QueryBindings & {
    ComboAndMaxMergeInColumns: { functor: string; args: [number, number] }[];
  } {
    return (
      result &&
      Array.isArray(result.ComboAndMaxMergeInColumns) &&
      result.ComboAndMaxMergeInColumns.every(
        (item: any) =>
          typeof item === "object" &&
          item.functor === "-" &&
          Array.isArray(item.args) &&
          item.args.length === 2 &&
          typeof item.args[0] === "number" &&
          typeof item.args[1] === "number"
      )
    );
  }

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

  clearCache() {
    this.cachedShootBlock = null;
    this.cachedComboData = null;
  }
}
