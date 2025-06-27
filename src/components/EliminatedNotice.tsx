import { motion, AnimatePresence } from "framer-motion";

type Props = {
  visible: boolean;
  value: number;
  max: number;
  onClose: () => void;
};

const backdrop = {
  hidden: { opacity: 0 },
  visible: { opacity: 1 },
};

const modal = {
  hidden: { y: "100vh", opacity: 0 },
  visible: {
    y: "0",
    opacity: 1,
    transition: { type: "spring" as const, damping: 20, stiffness: 120 },
  },
  exit: {
    y: "100vh",
    opacity: 0,
    transition: { duration: 0.3 },
  },
};

const EliminatedNotice = ({ visible, value, max, onClose }: Props) => {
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
            initial="hidden"
            animate="visible"
            exit="exit"
          >
            <h2 className="text-2xl font-bold mb-4">¡Nuevo récord!</h2>
            <p className="text-xl mb-3">
              Alcanzaste el número máximo{" "}
              <strong>{max.toLocaleString("es-AR")}</strong>.
            </p>
            <p className="text-lg mb-6">
              Se eliminó el bloque{" "}
              <strong>{value.toLocaleString("es-AR")}</strong> del juego actual.
            </p>

            <button
              onClick={onClose}
              className="bg-blue-600 hover:bg-blue-800 transition px-6 py-2 rounded-full font-semibold text-lg"
            >
              Continuar
            </button>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
};

export default EliminatedNotice;
