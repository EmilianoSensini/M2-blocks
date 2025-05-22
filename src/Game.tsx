import { 
  useEffect, 
  useState, 
  useCallback 
} from 'react';
import PengineClient from './services/PengineClient';
import Board from './components/Board';
import Block from './components/Block';
import { 
  delay 
} from './utils/util';
import { 
  EffectTerm, 
  Grid 
} from './types/game';

const Game = () => {
  const [pengine, setPengine] = useState<PengineClient | null>(null);
  const [grid, setGrid] = useState<Grid | null>(null);
  const [numOfColumns, setNumOfColumns] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [shootBlock, setShootBlock] = useState<number | null>(null);
  const [waiting, setWaiting] = useState(false);
  
  const connectToPenginesServer = useCallback(async () => {
    try {
      const pengineClient = await PengineClient.create();
      setPengine(pengineClient);
    } catch (error) {
      console.error('Error connecting to Pengine server: ', error);
    }
  }, []);

  const initGame = useCallback(async () => {
    if (!pengine) return;

    try {
      const queryS = 'init(Grid, NumOfColumns), randomBlock(Grid, Block)';
      const response = await pengine.query(queryS);

      setGrid(response['Grid']!);
      setShootBlock(response['Block']!);
      setNumOfColumns(response['NumOfColumns']!);
    } catch (error) {
      console.error('Error initializing game:', error);
    }
  }, [pengine]);

  const animateEffect = useCallback(async (effects: EffectTerm[]) => {
    if (effects.length === 0) {
      setWaiting(false);
      return;
    }

    const [effect] = effects;
    const [effectGrid, effectInfo] = effect.args;

    setGrid(effectGrid);

    effectInfo.forEach(({ functor, args }) => {
      if (functor === 'newBlock') {
        setScore((prevScore) => prevScore + args[0]);
      }
    });

    await delay(1000);
    await animateEffect(effects.slice(1));
  }, []);

  const handleLaneClick = useCallback(async (lane: number) => {
    if (waiting) return;

    const gridS = JSON.stringify(grid).replace(/"/g, '');
    // Hago lane-1 porque lo uso con nth0 - no se por que no anda lane y nth1
    const queryS = `shoot(${gridS}, ${numOfColumns}, ${lane-1}, ${shootBlock}, Effects), last(Effects, effect(RGrid,_)), randomBlock(RGrid, Block)`;

    try {
      setWaiting(true);
      console.log("Dispare")
      const response = await pengine!.query(queryS);

      console.log(response);

      if (response) {
        await animateEffect(response['Effects']!);
        setShootBlock(response['Block']!);
      } else {
        setWaiting(false);
      }
    } catch (error) {
      console.error('Error handling lane click:', error);
      setWaiting(false);
    }
  }, [grid, numOfColumns, shootBlock, waiting, pengine, animateEffect]);

  useEffect(() => {
    connectToPenginesServer();
  }, [connectToPenginesServer]);

  useEffect(() => {
    if (pengine) {
      initGame();
    }
  }, [pengine, initGame]);

  if (grid === null) return null;

  return (
    <section className="flex flex-col items-center bg-black min-h-screen">
      <nav className="w-full flex items-center justify-center border-b border-gray-300 h-[15vh]">
        <div className="m-2 text-white text-2xl">{score}</div>
      </nav>
  
      <main className="w-full h-[53vh] md:h-[70vh]">
        <div className="h-full w-full max-w-full sm-mas-h-[70vh] md:max-w-[60vw] lg:max-w-[30vw] xl:max-w-[25vw] mx-auto">
          <Board grid={grid} numOfColumns={numOfColumns!} onLaneClick={handleLaneClick} />
        </div>
      </main>
  
      <footer className="w-full flex justify-center items-center border-t border-gray-300 h-[15vh]">
        <div className="w-[70px] h-[70px] flex border-2 border-white rounded-xl">
          <Block value={shootBlock!} position={[0, 0]} />
        </div>
      </footer>
    </section>
  );
  
}

export default Game;