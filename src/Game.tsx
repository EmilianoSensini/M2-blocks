import { useEffect, useState, useCallback, useRef } from "react";
import PengineClient from "./services/PengineClient";
import Board from "./components/Board";
import Block from "./components/Block";
import { delay } from "./utils/util";
import { EffectTerm, Grid } from "./types/game";
import EndGameModal from "./components/EndGameModal";
import EliminatedNotice from "./components/EliminatedNotice";

const Game = () => {
  const [pengine, setPengine] = useState<PengineClient | null>(null);
  const [grid, setGrid] = useState<Grid | null>(null);
  const [numOfColumns, setNumOfColumns] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [shootBlock, setShootBlock] = useState<number | null>(null);
  const [nextRandomBlock, setNextRandomBlock] = useState<number | null>(null);
  const [waiting, setWaiting] = useState(false);
  const [maxNumber, setMaxNumber] = useState<number>(0);
  const [previousGrid, setPreviousGrid] = useState<Grid | null>(null);
  const [shotPosition, setShotPosition] = useState<number>(-1);
  const [movedUpColumns, setMovedUpColumns] = useState<number[]>([]);
  const [mergedPositions, setMergedPositions] = useState<number[]>([]);
  const [gameOver, setGameOver] = useState(false);
  const [lastEliminated, setLastEliminated] = useState<number | null>(null);
  const [eliminatedPopup, setEliminatedPopup] = useState<{ value: number; max: number } | null>(null);

  const eliminatedChanged = useRef(false); // Ref para cambio por eliminación especial

  const connectToPenginesServer = useCallback(async () => {
    try {
      const pengineClient = await PengineClient.create();
      setPengine(pengineClient);
    } catch (error) {
      console.error("Error connecting to Pengine server:", error);
    }
  }, []);

  const initGame = useCallback(async () => {
    if (!pengine) return;

    try {
      const queryS =
        "init(Grid, NumOfColumns), initGame(Grid, NumOfColumns), randomBlock(Block), randomBlock(NextRandomBlock)";
      const response = await pengine.query(queryS);

      setGrid(response["Grid"]!);
      setShootBlock(response["Block"]!);
      setNextRandomBlock(response["NextRandomBlock"]!);
      setNumOfColumns(response["NumOfColumns"]!);
    } catch (error) {
      console.error("Error initializing game:", error);
    }
  }, [pengine]);

  const animateEffect = useCallback(
    async (effects: EffectTerm[]) => {
      if (effects.length === 0) {
        setWaiting(false);
        return;
      }

      let lastGrid = grid;
      let lastCombo = -1;
      let pendingElimination: { value: number; max: number } | null = null;

      for (const effect of effects) {
        const [effectGrid, effectInfo, currentCombo, shootMaxNumber, movedUpCols, insertPosition, mergedPos] = effect.args;

        if (currentCombo !== lastCombo && currentCombo > 0) {
          lastCombo = currentCombo;

          const div = document.createElement("div");
          div.textContent = `🔥 x${currentCombo} combo!`;
          div.className =
            "fixed top-32 left-1/2 transform -translate-x-1/2 bg-yellow-400 text-black px-4 py-2 rounded-xl shadow-lg z-50 opacity-0 transition-all duration-200 translate-y-4";
          document.body.appendChild(div);

          void div.offsetHeight;

          div.classList.remove("opacity-0", "translate-y-4");
          div.classList.add("opacity-100", "translate-y-0");

          setTimeout(() => {
            div.classList.remove("opacity-100", "translate-y-0");
            div.classList.add("opacity-0", "-translate-y-4");
            setTimeout(() => document.body.removeChild(div), 200);
          }, 1000);
        }

        setPreviousGrid(lastGrid);
        setGrid(effectGrid);
        lastGrid = effectGrid;

        setScore((prevScore) =>
          prevScore +
          effectInfo.reduce(
            (acc, { functor, args }) => (functor === "newBlock" ? acc + args[0] : acc),
            0
          )
        );

        if (shootMaxNumber > maxNumber) {
          let removed: number | null = null;

          if (shootMaxNumber === 1024 && lastEliminated === null) removed = 2;
          else if (shootMaxNumber === 2048 && lastEliminated === 2) removed = 4;
          else if (shootMaxNumber === 8192 && lastEliminated === 4) removed = 8;
          else if (shootMaxNumber === 16384 && lastEliminated === 8) removed = 16;
          else if (shootMaxNumber > 16384 && lastEliminated !== null) removed = lastEliminated * 2;

          if (removed !== null) {
            pendingElimination = { value: removed, max: shootMaxNumber };
            setLastEliminated(removed);
            eliminatedChanged.current = true; // Usar ref en lugar de state
          }

          setMaxNumber(shootMaxNumber);
        }

        setMovedUpColumns(movedUpCols);
        setShotPosition(insertPosition);
        setMergedPositions(mergedPos);

        await delay(375);
      }

      setWaiting(false);

      if (pendingElimination) {
        setEliminatedPopup(pendingElimination);
      }
    },
    [grid, maxNumber, lastEliminated]
  );

  const restartGame = () => {
    setGrid(null);
    setNumOfColumns(null);
    setScore(0);
    setShootBlock(null);
    setNextRandomBlock(null);
    setWaiting(false);
    setMaxNumber(0);
    setPreviousGrid(null);
    setShotPosition(-1);
    setMovedUpColumns([]);
    setMergedPositions([]);
    setGameOver(false);
    setLastEliminated(null);
    setEliminatedPopup(null);
    eliminatedChanged.current = false;
    initGame();
  };

  const handleLaneClick = useCallback(
    async (lane: number) => {
      if (
        waiting ||
        !pengine ||
        !grid ||
        !numOfColumns ||
        shootBlock === null ||
        nextRandomBlock === null
      )
        return;

      const queryS = `shoot(${lane - 1}, ${shootBlock}, Effects), randomBlock(NextRandomBlock)`;

      try {
        setWaiting(true);
        const response = await pengine.query(queryS);

        if (response) {
          setShootBlock(nextRandomBlock);
          setNextRandomBlock(response["NextRandomBlock"]!);

          await animateEffect(response["Effects"]!);

          if (eliminatedChanged.current) {
            eliminatedChanged.current = false;

            if (nextRandomBlock !== null && response["NextRandomBlock"] !== null) {
              if (nextRandomBlock === 2 && response["NextRandomBlock"] !== 2) {
                setShootBlock(response["NextRandomBlock"]!);
                try {
                  const res = await pengine.query("randomBlock(NextRandomBlock)");
                  if (res?.["NextRandomBlock"]) setNextRandomBlock(res["NextRandomBlock"]);
                } catch (err) {
                  console.error("Error querying nextRandomBlock", err);
                }
              } else if (nextRandomBlock !== 2 && response["NextRandomBlock"] === 2) {
                try {
                  const res = await pengine.query("randomBlock(NextRandomBlock)");
                  if (res?.["NextRandomBlock"]) setNextRandomBlock(res["NextRandomBlock"]);
                } catch (err) {
                  console.error("Error querying nextRandomBlock", err);
                }
              }
            }
          }

          const queryN = `isGridFull(${nextRandomBlock})`;
          const responseN = await pengine.query(queryN);
          if (responseN) {
            setGameOver(true);
          }
        } else {
          setWaiting(false);
        }
      } catch (error) {
        console.error("Error handling lane click:", error);
        setWaiting(false);
      }
    },
    [grid, numOfColumns, shootBlock, nextRandomBlock, waiting, pengine, animateEffect]
  );

  useEffect(() => {
    connectToPenginesServer();
  }, [connectToPenginesServer]);

  useEffect(() => {
    if (pengine) {
      initGame();
    }
  }, [pengine, initGame]);

  if (grid === null || numOfColumns === null || shootBlock === null || nextRandomBlock === null)
    return null;

  return (
    <section className="flex flex-col items-center bg-black min-h-screen">
      <nav className="w-full flex items-center justify-center border-b border-gray-300 h-[15vh]">
        <div className="m-2 text-white text-2xl">{score}</div>
      </nav>

      <main className="w-full h-[53vh] md:h-[70vh]">
        <div className="h-full w-full max-w-full sm-mas-h-[70vh] md:max-w-[60vw] lg:max-w-[30vw] xl:max-w-[25vw] mx-auto">
          <Board
            grid={grid}
            previousGrid={previousGrid}
            numOfColumns={numOfColumns}
            onLaneClick={handleLaneClick}
            shotPosition={shotPosition}
            movedUpColumns={movedUpColumns}
            mergedPositions={mergedPositions}
          />
        </div>
      </main>

      <footer className="w-full relative flex justify-center items-center border-t border-gray-300 h-[15vh]">
        <div className="relative w-[70px] h-[70px] flex border-2 border-white rounded-xl">
          <Block value={shootBlock} position={[0, 0]} />
          <div className="absolute top-1/2 left-full ml-4 -translate-y-1/2 w-[50px] h-[50px] flex border-2 border-white rounded-xl">
            <Block value={nextRandomBlock} position={[0, 0]} />
          </div>
        </div>
      </footer>

      <EliminatedNotice
        visible={eliminatedPopup !== null}
        value={eliminatedPopup?.value ?? 0}
        max={eliminatedPopup?.max ?? 0}
        onClose={() => setEliminatedPopup(null)}
      />

      <EndGameModal visible={gameOver} onRestart={restartGame} />
    </section>
  );
};

export default Game;
