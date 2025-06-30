import { 
  motion 
} from "framer-motion";

type HomeScreenProps = {
  onStartDefault: () => void;
  onCustomBase: () => void;
};

export default function HomeScreen({ onStartDefault, onCustomBase }: HomeScreenProps) {
  return (
    <motion.div
      key="home"
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      transition={{ duration: 0.3 }}
      className="text-center space-y-6 max-w-md w-full"
    >
      <h1 className="text-4xl font-bold mb-4">M2Blocks 🧱</h1>
      <p className="text-xl text-gray-300">Choose a game mode</p>

      <div className="space-y-4">
        <motion.button
          whileTap={{ scale: 0.97 }}
          onClick={onStartDefault}
          className="w-full py-3 rounded-xl bg-[#1361ff] text-white text-lg font-semibold hover:bg-[#142dff] transition"
        >
          🎯 Default Mode
        </motion.button>

        <motion.button
          whileTap={{ scale: 0.97 }}
          onClick={onCustomBase}
          className="w-full py-3 rounded-xl bg-[#00ff83] text-black text-lg font-semibold hover:bg-[#00e15c] transition"
        >
          🚀 Custom Base Mode
        </motion.button>
      </div>
    </motion.div>
  );
}
