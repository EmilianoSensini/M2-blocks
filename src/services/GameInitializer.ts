import PengineClient from "./PengineClient";

export class GameInitializer {
  constructor(
    private pengineClient: PengineClient | null,
    private base: number,
    private dispatch: (action: any) => void
  ) {}

  async initializeGame(): Promise<void> {
    if (!this.pengineClient) return;

    try {
      const query = `init(Grid, NumOfColumns), initGame(Grid, NumOfColumns), setGameBaseNumber(${this.base}), randomBlock(Block), randomBlock(NextRandomBlock)`;
      const response = await this.pengineClient.query(query);

      this.dispatch({
        type: "SET_INITIAL_STATE",
        payload: {
          grid: response["Grid"],
          numOfColumns: response["NumOfColumns"],
          shootBlock: response["Block"],
          nextRandomBlock: response["NextRandomBlock"],
          gameStatus: "READY",
        },
      });
    } catch (error) {
      console.error("Error initializing game:", error);
    }
  }
}