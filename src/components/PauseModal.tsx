import { motion, AnimatePresence, Variants } from "framer-motion";

interface PauseModalProps {
  visible: boolean;
  onClose: () => void;
  onRestart: () => void;
  isMuted: boolean;
  toggleMute: () => void;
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

const PauseModal = ({
  visible,
  onClose,
  onRestart,
  isMuted,
  toggleMute,
}: PauseModalProps) => {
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
            <h2 className="text-3xl font-bold mb-6">Game Paused</h2>

            <div className="flex flex-col space-y-4">
              <button
                onClick={onClose}
                className="bg-[#7dff09] hover:bg-[#6ee800] text-black px-6 py-3 rounded-full font-semibold text-lg transition"
              >
                Continue Game
              </button>

              <button
                onClick={onRestart}
                className="bg-red-600 hover:bg-red-700 px-6 py-3 rounded-full font-semibold text-lg transition"
              >
                Restart Game
              </button>

              <button
                onClick={toggleMute}
                className="flex items-center justify-center space-x-2 bg-gray-700 hover:bg-gray-600 px-6 py-3 rounded-full font-semibold text-lg transition"
              >
                {isMuted ? (
                  <>
                    <span>🔈</span>
                    <span>Unmute Music</span>
                  </>
                ) : (
                  <>
                    <span>🔇</span>
                    <span>Mute Music</span>
                  </>
                )}
              </button>
            </div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
};

export default PauseModal;
