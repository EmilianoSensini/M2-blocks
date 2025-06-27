import { useEffect, useState, useCallback, useRef } from "react";
import PengineClient from "./services/PengineClient";
import Board from "./components/Board";
import Block from "./components/Block";
import { delay, formatScore } from "./utils/utils";
import { EffectTerm, Grid } from "./types/game";
import EndGameDialog from "./components/EndGameModal";
import EliminatedNotice from "./components/EliminatedNotice";
import { motion, AnimatePresence } from "framer-motion";
import { useBase } from "./contexts/BaseContext";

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
  const { base } = useBase();

  const [eliminatedPopup, setEliminatedPopup] = useState<{
    value: number;
    max: number;
  } | null>(null);
  const [comboToShow, setComboToShow] = useState<number | null>(null);

  const eliminatedChanged = useRef(false);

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
      const queryS = `init(Grid, NumOfColumns), initGame(Grid, NumOfColumns), setGameBaseNumber(${base}), randomBlock(Block), randomBlock(NextRandomBlock)`;
      const response = await pengine.query(queryS);

      setGrid(response["Grid"]!);
      setShootBlock(response["Block"]!);
      setNextRandomBlock(response["NextRandomBlock"]!);
      setNumOfColumns(response["NumOfColumns"]!);
    } catch (error) {
      console.error("Error initializing game:", error);
    }
  }, [base, pengine]);

  const animateEffect = useCallback(
    async (effects: EffectTerm[]) => {
      if (effects.length === 0) {
        setWaiting(false);
        return;
      }

      let lastGrid = grid;
      let lastCombo = -1;
      let pendingElimination: { value: number; max: number } | null = null;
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

        if (currentCombo !== lastCombo && currentCombo > 2) {
          lastCombo = currentCombo;
          comboDetected = currentCombo;
        }

        setPreviousGrid(lastGrid);
        setGrid(effectGrid);
        lastGrid = effectGrid;

        setScore(
          (prevScore) =>
            prevScore +
            effectInfo.reduce(
              (acc, { functor, args }) =>
                functor === "newBlock" ? acc + args[0] : acc,
              0
            )
        );

        console.log("SMN: " + shootMaxNumber);
        console.log(shootMaxNumber > maxNumber && shootMaxNumber >= base ** 10);

        const exponent = Math.round(Math.log(shootMaxNumber) / Math.log(base));
        console.log("exponent:", exponent);

        if (shootMaxNumber > maxNumber && exponent >= 10) {
          let removed = 0;

          switch (exponent) {
            case 10:
              removed = base;
              break;
            case 11:
            case 12:
              removed = base ** 2;
              break;
            case 13:
              removed = base ** 3;
              break;
            case 14:
              removed = base ** 4;
              break;
            default:
              // Para exponentes mayores a 14
              removed = shootMaxNumber / base ** 10;
              break;
          }

          pendingElimination = { value: removed, max: shootMaxNumber };
          eliminatedChanged.current = true;

          setMaxNumber(shootMaxNumber);
        }

        setMovedUpColumns(movedUpCols);
        setShotPosition(insertPosition);
        setMergedPositions(mergedPos);

        await delay(375);
      }

      setWaiting(false);

      if (comboDetected !== null) {
        setComboToShow(comboDetected);
        await new Promise((resolve) => setTimeout(resolve, 750));
        setComboToShow(null);
      }

      if (pendingElimination) {
        setEliminatedPopup(pendingElimination);
      }
    },
    [grid, maxNumber, base]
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

      const queryS = `shoot(${
        lane - 1
      }, ${shootBlock}, Effects), randomBlock(NextRandomBlock)`;

      try {
        setWaiting(true);
        const response = await pengine.query(queryS);

        if (response) {
          setShootBlock(nextRandomBlock);
          setNextRandomBlock(response["NextRandomBlock"]!);

          await animateEffect(response["Effects"]!);

          if (eliminatedChanged.current) {
            eliminatedChanged.current = false;

            if (
              nextRandomBlock !== null &&
              response["NextRandomBlock"] !== null
            ) {
              if (
                nextRandomBlock === base &&
                response["NextRandomBlock"] !== base
              ) {
                setShootBlock(response["NextRandomBlock"]!);
                try {
                  const res = await pengine.query(
                    "randomBlock(NextRandomBlock)"
                  );
                  if (res?.["NextRandomBlock"])
                    setNextRandomBlock(res["NextRandomBlock"]);
                } catch (err) {
                  console.error("Error querying nextRandomBlock", err);
                }
              } else if (
                nextRandomBlock !== base &&
                response["NextRandomBlock"] === base
              ) {
                try {
                  const res = await pengine.query(
                    "randomBlock(NextRandomBlock)"
                  );
                  if (res?.["NextRandomBlock"])
                    setNextRandomBlock(res["NextRandomBlock"]);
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
    [
      grid,
      numOfColumns,
      shootBlock,
      nextRandomBlock,
      waiting,
      pengine,
      animateEffect,
      base,
    ]
  );

  useEffect(() => {
    connectToPenginesServer();
  }, [connectToPenginesServer]);

  useEffect(() => {
    if (pengine) {
      initGame();
    }
  }, [pengine, initGame]);

  if (
    grid === null ||
    numOfColumns === null ||
    shootBlock === null ||
    nextRandomBlock === null
  )
    return null;

  return (
    <section className="flex flex-col items-center bg-black min-h-screen relative">
      <nav className="w-full flex items-center justify-center border-b border-gray-300 h-[15vh]">
        <div className="m-2 text-white text-2xl" title={score.toLocaleString()}>
          {formatScore(score)}
        </div>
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

      <EndGameDialog visible={gameOver} onRestart={restartGame} />

      <AnimatePresence>
        {comboToShow !== null && <ComboPopup combo={comboToShow} />}
      </AnimatePresence>
    </section>
  );
};

const ComboPopup = ({ combo }: { combo: number }) => {
  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.7, y: 10 }}
      animate={{ opacity: 1, scale: 1, y: 0 }}
      exit={{ opacity: 0, scale: 0.7, y: -10 }}
      transition={{ duration: 0.25, ease: "easeOut" }}
      className="pointer-events-none fixed top-1/2 transform text-white font-extrabold text-2xl select-none drop-shadow-lg"
    >
      ¡Combo x{combo}!
    </motion.div>
  );
};

export default Game;
