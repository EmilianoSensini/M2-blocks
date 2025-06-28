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
import { 
  NextPlayVisualizer 
} from "./services/NextPlayVisualizer";

import BackgroundMusic from "./components/BackgroundMusic";
import PauseModal from "./components/PauseModal";

export default function Game() {
  const { state, dispatch } = useGameState();
  const { base } = useBase();
  const [pengineClient, setPengineClient] = useState<PengineClient | null>(null);
  const [showNextBlock, setShowNextBlock] = useState(false);
  const [showNextPlayBooster, setShowNextPlayBooster] = useState(false);
  const [selectedColumnIndex, setSelectedColumnIndex] = useState<number | null>(null);
  const [nextPlayInfo, setNextPlayInfo] = useState<{
    combo: number;
    maxMerge: number;
  } | null>(null);

  const [isPaused, setIsPaused] = useState(false);
  const [isMuted, setIsMuted] = useState(false);

  const toggleNextBlockVisibility = () => {
    setShowNextBlock((prev) => !prev);
  };

  const animationService = useMemo(
    () => new AnimationService(base, dispatch, () => state),
    [base, dispatch, state]
  );

  const laneClickHandler = useMemo(
    () =>
      new LaneClickHandler(
        pengineClient,
        animationService,
        () => state,
        dispatch
      ),
    [pengineClient, animationService, dispatch, state]
  );

  const nextPlayVisualizer = useMemo(
    () =>
      new NextPlayVisualizer(
        pengineClient,
        () => state,
        (action) => {
          if (action.type === "SET_NEXT_PLAY_INFO") {
            setSelectedColumnIndex(action.payload.columnIndex);
            setNextPlayInfo({
              combo: action.payload.combo,
              maxMerge: action.payload.maxMerge,
            });
          }
        }
      ),
    [pengineClient, state]
  );

  const handleColumnClick = async (columnIndex: number) => {
    if (!showNextPlayBooster) return;
    console.log("ENTRE");
    await nextPlayVisualizer.handleColumnSelect(columnIndex);
  };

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
    window.location.reload(); // refrescar la página para volver al menú
  };

  const togglePause = () => {
    setIsPaused((prev) => !prev);
  };

  const toggleMute = () => {
    setIsMuted((prev) => !prev);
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
    <>
      {/* Componente para música de fondo */}
      <BackgroundMusic isMuted={isMuted || isPaused} />

      <section className="flex flex-col items-center bg-black min-h-screen relative">
        <nav className="w-full flex items-center justify-between border-b border-gray-300 h-[15vh] relative px-4">
          <button
            onClick={togglePause}
            aria-label={isPaused ? "Resume game" : "Pause game"}
            className="text-white text-3xl font-bold px-3 py-1 rounded hover:bg-gray-700 transition"
            title={isPaused ? "Resume game" : "Pause game"}
          >
            <span className="inline-block w-2 h-6 bg-white mr-1"></span>
            <span className="inline-block w-2 h-6 bg-white"></span>
          </button>

          <div
            className="fixed left-1/2 py-2 -translate-x-1/2 text-white text-3xl"
            title={state.score.toLocaleString()}
          >
            {formatScore(state.score)}
          </div>

          <div className="flex items-center space-x-2">
            <button
              onClick={() => setShowNextPlayBooster((prev) => !prev)}
              className="px-4 py-2 bg-[#7dff09] text-black rounded font-semibold hover:bg-[#6ee800] transition shadow-lg"
              title={
                showNextPlayBooster
                  ? "Disable Next Plays Visualizer"
                  : "Enable Next Plays Visualizer"
              }
            >
              {showNextPlayBooster
                ? "Disable Next Plays Visualizer"
                : "Enable Next Plays Visualizer"}
            </button>
          </div>
        </nav>

        <main className="w-full h-[53vh] md:h-[70vh]">
          <div className="h-full w-full max-w-full sm-mas-h-[70vh] md:max-w-[60vw] lg:max-w-[30vw] xl:max-w-[25vw] mx-auto">
            <Board
              grid={state.grid}
              previousGrid={state.previousGrid}
              numOfColumns={state.numOfColumns}
              onLaneClick={laneClickHandler.handleLaneClick.bind(
                laneClickHandler
              )}
              onColumnInfoClick={
                showNextPlayBooster ? handleColumnClick : undefined
              }
              shotPosition={state.shotPosition}
              movedUpColumns={state.movedUpColumns}
              mergedPositions={state.mergedPositions}
            />
          </div>
        </main>

        <footer className="w-full relative flex justify-center items-center border-t border-gray-300 h-[15vh]">
          <div className="relative w-[70px] h-[70px] flex border-2 border-white rounded-xl">
            <Block value={state.shootBlock} position={[0, 0]} />

            <div className="absolute top-1/2 left-full ml-4 -translate-y-1/2 w-[50px] h-[50px]">
              <div className="relative w-full h-full">
                <div
                  className="w-full h-full bg-[#6f6f6f] border-2 border-white rounded-xl relative z-0"
                  style={{
                    clipPath:
                      "polygon(0% 0%, 75% 0%, 100% 25%, 100% 100%, 0% 100%)",
                  }}
                >
                  {showNextBlock ? (
                    <Block value={state.nextRandomBlock} position={[0, 0]} />
                  ) : (
                    <span className="text-white text-2xl font-bold flex items-center justify-center w-full h-full">
                      ?
                    </span>
                  )}
                </div>

                <div className="absolute -top-2 -right-2 z-20">
                  <div className="absolute inset-0 w-8 h-8 rounded-full bg-black z-[-1] translate-x-[-3px] translate-y-[-4px]"></div>

                  <button
                    onClick={toggleNextBlockVisibility}
                    className="w-6 h-6 flex items-center justify-center bg-[#03c800] text-white text-sm font-bold rounded-full shadow border-2 border-white"
                    title={
                      showNextBlock ? "Hide next block" : "Show next block"
                    }
                  >
                    {showNextBlock ? "−" : "+"}
                  </button>
                </div>
              </div>
            </div>
          </div>
        </footer>

        <EliminatedBlockDialog
          visible={state.eliminatedPopup !== null}
          value={state.eliminatedPopup?.VALUE ?? 0}
          max={state.eliminatedPopup?.MAX ?? 0}
          onClose={() =>
            dispatch({ type: "SET_ELIMINATED_POPUP", eliminatedPopup: null })
          }
        />

        <EndGameDialog visible={state.gameOver} onRestart={handleRestart} />

        <AnimatePresence>
          {state.comboToShow !== null && (
            <ComboPopUp combo={state.comboToShow} />
          )}
        </AnimatePresence>
      </section>

      {/* Modal pausa */}
      <PauseModal
        visible={isPaused}
        onClose={togglePause}
        onRestart={handleRestart}
        isMuted={isMuted}
        toggleMute={toggleMute}
      />
    </>
  );
}
