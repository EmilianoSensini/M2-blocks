import { 
  motion, 
  AnimatePresence, 
  Variants 
} from "framer-motion";

interface EliminatedNoticeProps {
  visible: boolean;
  value: number;
  max: number;
  onClose: () => void;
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

const EliminatedBlockDialog = ({
  visible,
  value,
  max,
  onClose,
}: EliminatedNoticeProps) => {
  const formattedMax = max.toLocaleString("en-US");
  const formattedValue = value.toLocaleString("en-US");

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
            <h2 className="text-2xl font-bold mb-4">New Record!</h2>

            <p className="text-xl mb-3">
              You reached the maximum number <strong>{formattedMax}</strong>.
            </p>

            <p className="text-lg mb-6">
              The block <strong>{formattedValue}</strong> was removed from the current game.
            </p>

            <motion.button
              whileTap={{ scale: 0.95 }}
              onClick={onClose}
              className="bg-blue-600 hover:bg-blue-800 transition px-6 py-2 rounded-full font-semibold text-lg"
            >
              Continue
            </motion.button>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
};

export default EliminatedBlockDialog;
