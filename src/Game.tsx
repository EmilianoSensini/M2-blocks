import { useEffect, useState, useCallback } from "react";
import PengineClient from "./services/PengineClient";
import Board from "./components/Board";
import Block from "./components/Block";
import { delay } from "./utils/util";
import { EffectTerm, Grid } from "./types/game";
import EndGameModal from "./components/EndGameModal";


const Game = () => {
  const [pengine, setPengine] = useState<PengineClient | null>(null);
  const [grid, setGrid] = useState<Grid | null>(null);
  const [numOfColumns, setNumOfColumns] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [shootBlock, setShootBlock] = useState<number | null>(null);
  const [nextRandomBlock, setNextRandomBlock] = useState<number | null>(null);
  const [waiting, setWaiting] = useState(false);
  const [combo, setCombo] = useState<number>(0);
  const [maxNumber, setMaxNumber] = useState<number>(0);
  const [previousGrid, setPreviousGrid] = useState<Grid | null>(null);
  const [shotPosition, setShotPosition] = useState<number>(-1);
  const [movedUpColumns, setMovedUpColumns] = useState<number[]>([]);
  const [mergedPositions, setMergedPositions] = useState<number[]>([]);
  const [gameOver, setGameOver] = useState(false);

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

      let lastGrid = grid; // ← esta es la clave

      for (const effect of effects) {
        const [effectGrid, effectInfo, currentCombo, maxNumber, movedUpColumns, insertPosition, mergedPositions] = effect.args;

        setPreviousGrid(lastGrid); // Guardar el estado anterior
        setGrid(effectGrid); // Actualizar el grid al nuevo
        lastGrid = effectGrid;        // guardamos esta para la próxima iteración

        // Actualizar el puntaje
        setScore(
          (prevScore) =>
            prevScore +
            effectInfo.reduce(
              (acc, { functor, args }) =>
                functor === "newBlock" ? acc + args[0] : acc,
              0
            )
        );

        // NUEVO: Guardar el combo actual y el número máximo alcanzado
        setCombo(currentCombo);
        setMaxNumber(maxNumber);
        setMovedUpColumns(movedUpColumns);
        setShotPosition(insertPosition);
        setMergedPositions(mergedPositions);

        await delay(375);
      }

      setWaiting(false);
    },
    [grid]
  );

  const restartGame = () => {
    setGrid(null);
    setNumOfColumns(null);
    setScore(0);
    setShootBlock(null);
    setNextRandomBlock(null);
    setWaiting(false);
    setCombo(0);
    setMaxNumber(0);
    setPreviousGrid(null);
    setShotPosition(-1);
    setMovedUpColumns([]);
    setMergedPositions([]);
    setGameOver(false);
    initGame();
  }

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
      //const queryS = `shoot(${lane - 1}, ${shootBlock}, Effects), last(Effects, effect(RGrid,_)), randomBlock(RGrid, NextRandomBlock)`;

      try {
        setWaiting(true);
        const response = await pengine.query(queryS);

        if (response) {
          await animateEffect(response["Effects"]!);
          setShootBlock(nextRandomBlock);
          setNextRandomBlock(response["NextRandomBlock"]!);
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

  console.log("COMBO: " + combo);
  console.log("MAX NUMBER: " + maxNumber);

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

      <EndGameModal visible={gameOver} onRestart={restartGame} />
    </section>
  );
};

export default Game;
