import { 
  useEffect,
  useCallback, 
  useState,
  useMemo
} from "react";
import { 
  AnimatePresence 
} from "framer-motion";
import { 
  useBase 
} from "./contexts/BaseContext";
import { 
  useGameState 
} from "./hooks/useGameState";
import PengineClient from "./services/PengineClient";
import { 
  GameInitializer 
} from "./services/GameInitializer";
import { 
  LaneClickHandler 
} from "./services/LaneClickHandler";
import { 
  AnimationService 
} from "./services/AnimationService";
import Board from "./components/Board";
import Block from "./components/Block";
import EndGameDialog from "./components/EndGameDialog";
import EliminatedBlockDialog from "./components/EliminatedBlockDialog";
import ComboPopUp from "./components/ComboPopUp";
import { 
  formatScore 
} from "./utils";

export default function Game() {
  const { state, dispatch } = useGameState();
  const { base } = useBase();
  const [pengineClient, setPengineClient] = useState<PengineClient | null>(null);

  const animationService = useMemo(
    () => new AnimationService(base, dispatch, () => state),
    [base, dispatch, state]
  );

  const laneClickHandler = useMemo(
    () => new LaneClickHandler(pengineClient, animationService, () => state, dispatch),
    [pengineClient, animationService, dispatch, state]
  );

  const gameInitializer = useMemo(
    () => new GameInitializer(pengineClient, base, dispatch),
    [pengineClient, base, dispatch]
  );

  const connectToPengineServer = useCallback(async () => {
    try {
      const client = await PengineClient.create();
      setPengineClient(client);
    } catch (error) {
      console.error("Error connecting to Pengine server:", error);
    }
  }, []);

  useEffect(() => {
    connectToPengineServer();
  }, [connectToPengineServer]);

  useEffect(() => {
    if (pengineClient) {
      gameInitializer.initializeGame();
    }
  }, [gameInitializer, pengineClient]);

  const handleRestart = () => {
    dispatch({ type: "RESET_GAME" });
    gameInitializer.initializeGame();
  };

  if (
    state.grid === null ||
    state.numOfColumns === null ||
    state.shootBlock === null ||
    state.nextRandomBlock === null
  ) {
    return null;
  }

  return (
    <section className="flex flex-col items-center bg-black min-h-screen relative">
      <nav className="w-full flex items-center justify-center border-b border-gray-300 h-[15vh]">
        <div className="m-2 text-white text-2xl" title={state.score.toLocaleString()}>
          {formatScore(state.score)}
        </div>
      </nav>

      <main className="w-full h-[53vh] md:h-[70vh]">
        <div className="h-full w-full max-w-full sm-mas-h-[70vh] md:max-w-[60vw] lg:max-w-[30vw] xl:max-w-[25vw] mx-auto">
          <Board
            grid={state.grid}
            previousGrid={state.previousGrid}
            numOfColumns={state.numOfColumns}
            onLaneClick={laneClickHandler.handleLaneClick.bind(laneClickHandler)}
            shotPosition={state.shotPosition}
            movedUpColumns={state.movedUpColumns}
            mergedPositions={state.mergedPositions}
          />
        </div>
      </main>

      <footer className="w-full relative flex justify-center items-center border-t border-gray-300 h-[15vh]">
        <div className="relative w-[70px] h-[70px] flex border-2 border-white rounded-xl">
          <Block value={state.shootBlock} position={[0, 0]} />
          <div className="absolute top-1/2 left-full ml-4 -translate-y-1/2 w-[50px] h-[50px] flex border-2 border-white rounded-xl">
            <Block value={state.nextRandomBlock} position={[0, 0]} />
          </div>
        </div>
      </footer>

      <EliminatedBlockDialog
        visible={state.eliminatedPopup !== null}
        value={state.eliminatedPopup?.VALUE ?? 0}
        max={state.eliminatedPopup?.MAX ?? 0}
        onClose={() => dispatch({ type: "SET_ELIMINATED_POPUP", eliminatedPopup: null })}
      />

      <EndGameDialog visible={state.gameOver} onRestart={handleRestart} />

      <AnimatePresence>
        {state.comboToShow !== null && <ComboPopUp combo={state.comboToShow} />}
      </AnimatePresence>
    </section>
  );
}