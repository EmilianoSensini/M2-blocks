import { 
  useEffect, 
  useCallback, 
  useState, 
  useMemo 
} from "react";
import { 
  AnimatePresence, 
  motion 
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
import ComboPopUp from "./components/ComboPopUp";
import { 
  formatScore 
} from "./utils";
import { 
  NextPlayVisualizer 
} from "./services/NextPlayVisualizer";
import BackgroundMusic from "./components/BackgroundMusic";
import PauseModal from "./components/PauseModal";
import DialogsHandler from "./components/DialogsHandler";

export default function Game() {
  const { state, dispatch } = useGameState();
  const { base } = useBase();
  const [pengineClient, setPengineClient] = useState<PengineClient | null>(null);
  const [showNextBlock, setShowNextBlock] = useState(false);
  const [showNextPlayBooster, setShowNextPlayBooster] = useState(false);
  const [, setSelectedColumnIndex] = useState<number | null>(null);
  const [nextPlayInfo, setNextPlayInfo] = useState<{
    combo: number;
    maxMerge: number;
  } | null>(null);
  const [isPaused, setIsPaused] = useState(false);
  const [isMuted, setIsMuted] = useState(false);
  const [volume, setVolume] = useState(0.25);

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

  const handleRestart = () => {
    window.location.reload();
  };

  const togglePause = () => {
    setIsPaused((prev) => !prev);
  };

  const toggleMute = () => {
    setIsMuted((prev) => !prev);
  };

  useEffect(() => {
    connectToPengineServer();
  }, [connectToPengineServer]);

  useEffect(() => {
    if (pengineClient) {
      gameInitializer.initializeGame();
    }
  }, [gameInitializer, pengineClient]);

  useEffect(() => {
    if (nextPlayVisualizer) {
      nextPlayVisualizer.clearCache();
    }
  }, [nextPlayVisualizer, state.grid]);

  useEffect(() => {
    if (nextPlayInfo) {
      const timeout = setTimeout(() => {
        setNextPlayInfo(null);
      }, 2500);

      return () => clearTimeout(timeout);
    }
  }, [nextPlayInfo]);

  if (
    !state.grid ||
    !state.numOfColumns ||
    !state.shootBlock ||
    !state.nextRandomBlock
  )
    return null;

  return (
    <>
      <BackgroundMusic isMuted={isMuted || isPaused} volume={volume} />
      <section className="flex flex-col items-center bg-black min-h-screen relative">
        <nav className="w-full flex sm:flex-row flex-col sm:items-center sm:justify-between items-center justify-center gap-20 lg:gap-0 border-b border-gray-300 px-4 h-[25vh] sm:h-[15vh]">
          <motion.button
            whileTap={{ scale: 0.9, transition: { duration: 0.05 } }}
            onClick={togglePause}
            className="text-white text-3xl font-bold px-3 py-1 rounded hover:bg-gray-700 transition"
          >
            <span className="inline-block w-2 h-6 bg-white mr-1"></span>
            <span className="inline-block w-2 h-6 bg-white"></span>
          </motion.button>

          <div className="fixed left-1/2 py-2 -translate-x-1/2 text-white text-3xl">
            {formatScore(state.score)}
          </div>

          <motion.button
            whileTap={{ scale: 0.95 }}
            onClick={() => setShowNextPlayBooster((prev) => !prev)}
            className={`w-[240px] md:w-[240px] px-4 py-2 rounded font-semibold transition shadow-lg ${
              showNextPlayBooster
                ? "bg-[#ff1a1a] text-white hover:bg-[#ff0000]"
                : "bg-[#7dff09] text-black hover:bg-[#6ee800]"
            }`}
          >
            {showNextPlayBooster
              ? "Disable Next Play Booster"
              : "Enable Next Play Booster"}
          </motion.button>
        </nav>

        <main className="w-full h-[53vh] md:h-[70vh]">
          <div className="h-full w-full max-w-full md:max-w-[60vw] lg:max-w-[30vw] xl:max-w-[25vw] mx-auto">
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
                  <motion.button
                    whileTap={{ scale: 0.95 }}
                    onClick={toggleNextBlockVisibility}
                    className={`w-6 h-6 flex items-center justify-center text-white text-xl font-bold rounded-full shadow border-2 border-white ${
                      showNextBlock
                        ? "bg-[#ff1a1a] hover:bg-[#ff0000]"
                        : "bg-[#03c800] hover:bg-[#03b100]"
                    }`}
                    title={
                      showNextBlock ? "Hide next block" : "Show next block"
                    }
                  >
                    {showNextBlock ? "−" : "+"}
                  </motion.button>
                </div>
              </div>
            </div>
          </div>
        </footer>

        <DialogsHandler
          visible={state.eliminatedPopup !== null}
          max={state.eliminatedPopup?.MAX ?? 0}
          eliminated={state.eliminatedPopup?.VALUE ?? 0}
          onFinish={() =>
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

      <AnimatePresence>
        {nextPlayInfo && (
          <div className="fixed bottom-4 md:bottom-auto md:top-24 w-full flex justify-center z-50 pointer-events-none">
            <motion.div
              key="nextPlayInfo"
              initial={{ opacity: 0, y: -20, scale: 0.95 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              exit={{ opacity: 0, y: -20, scale: 0.95 }}
              transition={{ duration: 0.3, ease: "easeOut" }}
              className="bg-[#ffe400] text-black px-6 py-3 mr-6 rounded-2xl shadow-2xl font-semibold text-lg border border-neutral-600 pointer-events-auto"
            >
              Combo: <span className="font-bold">{nextPlayInfo.combo}</span>,
              Max block:{" "}
              <span className="font-bold">{nextPlayInfo.maxMerge}</span>
            </motion.div>
          </div>
        )}
      </AnimatePresence>

      <PauseModal
        visible={isPaused}
        onClose={togglePause}
        onRestart={handleRestart}
        isMuted={isMuted}
        toggleMute={toggleMute}
        volume={volume}
        setVolume={setVolume}
      />
    </>
  );
}
