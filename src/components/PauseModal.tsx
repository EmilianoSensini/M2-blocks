import { 
  motion, 
  AnimatePresence, 
  Variants 
} from "framer-motion";

interface PauseModalProps {
  visible: boolean;
  onClose: () => void;
  onRestart: () => void;
  isMuted: boolean;
  toggleMute: () => void;
  volume: number;
  setVolume: (v: number) => void;
}

const backdropVariants: Variants = {
  hidden: { opacity: 0 },
  visible: { opacity: 1 },
};

const modalVariants: Variants = {
  hidden: { y: "100vh", opacity: 0 },
  visible: {
    y: 0,
    opacity: 1,
    transition: { type: "spring", damping: 20, stiffness: 120 },
  },
  exit: {
    y: "100vh",
    opacity: 0,
    transition: { duration: 0.3 },
  },
};

export default function PauseModal({
  visible,
  onClose,
  onRestart,
  isMuted,
  toggleMute,
  volume,
  setVolume,
}: PauseModalProps) {
  return (
    <AnimatePresence>
      {visible && (
        <motion.div
          className="fixed inset-0 bg-black bg-opacity-60 backdrop-blur-sm flex justify-center items-center z-50"
          variants={backdropVariants}
          initial="hidden"
          animate="visible"
          exit="hidden"
        >
          <motion.div
            className="bg-zinc-900 text-white p-8 rounded-2xl shadow-xl text-center w-[90%] max-w-md"
            variants={modalVariants}
            initial="hidden"
            animate="visible"
            exit="exit"
          >
            <h2 className="text-2xl font-bold mb-6">Pause Menu</h2>

            <div className="flex flex-col space-y-4">
              <motion.button
                whileTap={{ scale: 0.95 }}
                onClick={onClose}
                className="bg-[#7dff09] hover:bg-[#6ee800] text-black transition px-6 py-2 rounded-full font-semibold text-lg"
              >
                Continue Game
              </motion.button>

              <motion.button
                whileTap={{ scale: 0.95 }}
                onClick={onRestart}
                className="bg-[#ff1a1a] hover:bg-[#ff0000] transition px-6 py-2 rounded-full font-semibold text-lg"
              >
                Restart Game
              </motion.button>

              <motion.button
                whileTap={{ scale: 0.95 }}
                onClick={toggleMute}
                className="bg-gray-700 hover:bg-gray-600 transition px-6 py-2 rounded-full font-semibold text-lg"
              >
                {isMuted ? "Unmute Music" : "Mute Music"}
              </motion.button>

              <div className="mt-2">
                <label className="block mb-1 text-sm">Volume</label>
                <input
                  type="range"
                  min={0}
                  max={1}
                  step={0.01}
                  value={volume}
                  onChange={(e) => setVolume(parseFloat(e.target.value))}
                  className="w-full accent-white"
                />
              </div>
            </div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
