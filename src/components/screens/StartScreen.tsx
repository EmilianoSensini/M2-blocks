import { 
  useState, 
  lazy, 
  Suspense 
} from "react";
import { 
  AnimatePresence, 
  motion 
} from "framer-motion";
import { 
  useBase 
} from "../../contexts/BaseContext";
import { 
  ScreenState, 
  DEFAULT_BASE 
} from "../../types/game";
import LoaderOverlay from "../LoaderOverlay";
import HomeScreen from "./HomeScreen";
import BaseInputScreen from "./BaseInputScreen";

const Game = lazy(() => import("../../Game"));

export default function StartScreen() {
  const [screen, setScreen] = useState<ScreenState>(ScreenState.HOME);
  const { setBase } = useBase();

  const handleStart = (base: number) => {
    setBase(base);
    setScreen(ScreenState.GAME);
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-black text-white px-4 relative">
      {screen !== ScreenState.GAME && (
        <AnimatePresence mode="wait">
          {screen === ScreenState.HOME && (
            <HomeScreen
              onStartDefault={() => handleStart(DEFAULT_BASE)}
              onCustomBase={() => setScreen(ScreenState.CUSTOM_BASE)}
            />
          )}
          {screen === ScreenState.CUSTOM_BASE && (
            <BaseInputScreen
              onSubmit={handleStart}
              onBack={() => setScreen(ScreenState.HOME)}
            />
          )}
        </AnimatePresence>
      )}

      {screen === ScreenState.GAME && (
        <Suspense fallback={<LoaderOverlay />}>
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            transition={{ duration: 0.3 }}
            className="w-full h-full relative z-0"
          >
            <Game />
          </motion.div>
        </Suspense>
      )}
    </div>
  );
}
