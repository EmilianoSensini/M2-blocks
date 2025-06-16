import { useEffect, useState, useCallback } from "react";
import PengineClient from "./services/PengineClient";
import Board from "./components/Board";
import Block from "./components/Block";
import { delay } from "./utils/util";
import { EffectTerm, Grid } from "./types/game";

const Game = () => {
  const [pengine, setPengine] = useState<PengineClient | null>(null);
  const [grid, setGrid] = useState<Grid | null>(null);
  const [numOfColumns, setNumOfColumns] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [shootBlock, setShootBlock] = useState<number | null>(null);
  const [nextRandomBlock, setNextRandomBlock] = useState<number | null>(null);
  const [waiting, setWaiting] = useState(false);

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
      const queryS = "init(Grid, NumOfColumns), randomBlock(Grid, Block), randomBlock(Grid, NextRandomBlock)";
      //const queryS = "asserta(maxGridNumber(-1)), init(Grid, NumOfColumns), randomBlock(Block), randomBlock(NextRandomBlock)";
      const response = await pengine.query(queryS);

      setGrid(response["Grid"]!);
      setShootBlock(response["Block"]!);
      setNextRandomBlock(response["NextRandomBlock"]!);
      setNumOfColumns(response["NumOfColumns"]!);
    } catch (error) {
      console.error("Error initializing game:", error);
    }
  }, [pengine]);

  const animateEffect = useCallback(async (effects: EffectTerm[]) => {
    if (effects.length === 0) {
      setWaiting(false);
      return;
    }

    for (const effect of effects) {
      const [effectGrid, effectInfo] = effect.args;
      setGrid(effectGrid);
      setScore(
        (prevScore) =>
          prevScore +
          effectInfo.reduce(
            (acc, { functor, args }) =>
              functor === "newBlock" ? acc + args[0] : acc,
            0
          )
      );
      await delay(300);
    }
    setWaiting(false);
  }, []);

  const handleLaneClick = useCallback(
    async (lane: number) => {
      if (waiting || !pengine || !grid || !numOfColumns || shootBlock === null || nextRandomBlock === null)
        return;

      const gridS = `[${grid
        .map((cell) => (cell === "-" ? "-" : cell))
        .join(",")}]`;
      const queryS = `shoot(${gridS}, ${numOfColumns}, ${
        lane - 1
      }, ${shootBlock}, Effects), last(Effects, effect(RGrid,_)), randomBlock(RGrid, NextRandomBlock)`;
      //}, ${shootBlock}, Effects), last(Effects, effect(RGrid,_)), randomBlock(NextRandomBlock)`;

      try {
        setWaiting(true);
        const start = performance.now();
        const response = await pengine.query(queryS);
        const queryTime = performance.now() - start;
        console.log(`Query time: ${queryTime}ms`);

        if (response) {
          await animateEffect(response["Effects"]!);
          setShootBlock(nextRandomBlock);
          setNextRandomBlock(response["NextRandomBlock"]!);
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
            numOfColumns={numOfColumns}
            onLaneClick={handleLaneClick}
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
    </section>
  );
};

export default Game;
