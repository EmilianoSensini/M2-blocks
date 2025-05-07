import { useEffect, useState, useCallback } from 'react';
import PengineClient from './services/PengineClient';
import Board from './components/Board';
import Block from './components/Block';
import { delay } from './utils/util';
import { EffectTerm, Grid } from './types/gameTypes';

function Game() {
  const [pengine, setPengine] = useState<any>(null);
  const [grid, setGrid] = useState<Grid | null>(null);
  const [numOfColumns, setNumOfColumns] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [shootBlock, setShootBlock] = useState<number | null>(null);
  const [waiting, setWaiting] = useState(false);

  // Establece conexión con el servidor de Pengine
  const connectToPenginesServer = useCallback(async () => {
    try {
      const client = await PengineClient.create();
      setPengine(client);
    } catch (error) {
      console.error('Error connecting to Pengine server:', error);
    }
  }, []);

  // Inicializa el juego
  const initGame = useCallback(async () => {
    if (!pengine) return;

    try {
      const queryS = 'init(Grid, NumOfColumns), randomBlock(Grid, Block)';
      const response = await pengine.query(queryS);

      setGrid(response['Grid']);
      setShootBlock(response['Block']);
      setNumOfColumns(response['NumOfColumns']);
    } catch (error) {
      console.error('Error initializing game:', error);
    }
  }, [pengine]);

  // Animación de efectos (después de cada acción)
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

    // Continuar la animación después de un pequeño retraso
    await delay(1000);
    await animateEffect(effects.slice(1));
  }, []);

  // Maneja el clic en una fila de la cuadrícula
  const handleLaneClick = useCallback(async (lane: number) => {
    if (waiting) return;

    const gridS = JSON.stringify(grid).replace(/"/g, '');
    const queryS = `shoot(${shootBlock}, ${lane}, ${gridS}, ${numOfColumns}, Effects), last(Effects, effect(RGrid,_)), randomBlock(RGrid, Block)`;

    try {
      setWaiting(true);
      const response = await pengine.query(queryS);

      if (response) {
        await animateEffect(response['Effects']);
        setShootBlock(response['Block']);
      } else {
        setWaiting(false);
      }
    } catch (error) {
      console.error('Error handling lane click:', error);
      setWaiting(false);
    }
  }, [grid, numOfColumns, shootBlock, waiting, pengine, animateEffect]);  // Agregar animateEffect como dependencia

  // Conexión al servidor Pengine (se ejecuta una vez al montar el componente)
  useEffect(() => {
    connectToPenginesServer();
  }, [connectToPenginesServer]);

  // Inicia el juego cuando Pengine está listo
  useEffect(() => {
    if (pengine) {
      initGame();
    }
  }, [pengine, initGame]);

  // Si el tablero no está cargado, no renderizar nada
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