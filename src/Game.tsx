import { useCallback, useEffect, useState } from 'react';
import PengineClient, { PrologTerm } from './PengineClient';
import Board from './Board';
import Block from './Block';
import { delay } from './util';

export type Grid = (number | "-")[];
interface EffectTerm extends PrologTerm {
  functor: "effect";
  args: [Grid, EffectInfoTerm[]];
}

type EffectInfoTerm = NewBlockTerm | PrologTerm;
interface NewBlockTerm extends PrologTerm {
  functor: "newBlock";
  args: [number];
}

function Game() {
  const [pengine, setPengine] = useState<any>(null);
  const [grid, setGrid] = useState<Grid | null>(null);
  const [numOfColumns, setNumOfColumns] = useState<number | null>(null);
  const [score, setScore] = useState<number>(0);
  const [shootBlock, setShootBlock] = useState<number | null>(null);
  const [waiting, setWaiting] = useState<boolean>(false);

  const connectToPenginesServer = async () => {
    setPengine(await PengineClient.create());
  };

  const initGame = useCallback(async () => {
    const queryS = 'init(Grid, NumOfColumns), randomBlock(Grid, Block)';
    const response = await pengine!.query(queryS);
    setGrid(response['Grid']);
    setShootBlock(response['Block']);
    setNumOfColumns(response['NumOfColumns']);
  }, [pengine]);

  useEffect(() => {
    connectToPenginesServer();
  }, []);

  useEffect(() => {
    if (pengine) {
      initGame();
    }
  }, [pengine, initGame]);

  const handleLaneClick = async (lane: number) => {
    if (waiting) return;
    const gridS = JSON.stringify(grid).replace(/"/g, '');
    const queryS = `shoot(${shootBlock}, ${lane}, ${gridS}, ${numOfColumns}, Effects), last(Effects, effect(RGrid,_)), randomBlock(RGrid, Block)`;
    setWaiting(true);
    const response = await pengine.query(queryS);
    if (response) {
      animateEffect(response['Effects']);
      setShootBlock(response['Block']);
    } else {
      setWaiting(false);
    }
  };

  const animateEffect = async (effects: EffectTerm[]) => {
    const effect = effects[0];
    const [effectGrid, effectInfo] = effect.args;
    setGrid(effectGrid);
    effectInfo.forEach(({ functor, args }) => {
      if (functor === 'newBlock') {
        setScore(score => score + args[0]);
      }
    });
    const rest = effects.slice(1);
    if (rest.length === 0) {
      setWaiting(false);
      return;
    }
    await delay(1000);
    animateEffect(rest);
  };

  if (grid === null) return null;

  return (
    <div className="flex flex-col items-center bg-black min-h-screen">
      <div className="w-full border-b border-gray-300 flex items-center justify-center">
        <div className="m-2 text-white text-2xl">{score}</div>
      </div>
      <Board grid={grid} numOfColumns={numOfColumns!} onLaneClick={handleLaneClick} />
      <div className="self-stretch flex justify-center border-t border-gray-300 p-2">
        <div className="w-[70px] h-[70px] flex border-2 border-white rounded-xl">
          <Block value={shootBlock!} position={[0, 0]} />
        </div>
      </div>
    </div>
  );
}

export default Game;