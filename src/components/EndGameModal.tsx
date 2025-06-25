import { motion, AnimatePresence } from "framer-motion";

type EndGameModalProps = {
  visible: boolean;
  onRestart: () => void;
};

const backdrop = {
  hidden: { opacity: 0 },
  visible: { opacity: 1 },
};

const modal = {
  hidden: { y: "100vh", opacity: 0 },
  visible: { y: "0", opacity: 1, transition: { type: "spring" as const, damping: 20, stiffness: 120 } },
};

const EndGameModal = ({ visible, onRestart }: EndGameModalProps) => {
  return (
    <AnimatePresence>
      {visible && (
        <motion.div
          className="fixed inset-0 bg-black bg-opacity-60 backdrop-blur-sm flex justify-center items-center z-50"
          variants={backdrop}
          initial="hidden"
          animate="visible"
          exit="hidden"
        >
          <motion.div
            className="bg-zinc-900 text-white p-8 rounded-2xl shadow-xl text-center w-[90%] max-w-md"
            variants={modal}
          >
            <h2 className="text-3xl font-bold mb-4">¡Fin del juego!</h2>
            <p className="text-lg mb-6">No tienes más movimientos. ¿Te gustaría intentarlo de nuevo?</p>
            <button
              onClick={onRestart}
              className="bg-blue-600 hover:bg-blue-800 transition px-6 py-2 rounded-full font-semibold text-lg"
            >
              Volver a jugar
            </button>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
};

export default EndGameModal;
