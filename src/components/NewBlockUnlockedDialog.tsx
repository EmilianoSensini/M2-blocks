import { 
  motion, 
  Variants 
} from "framer-motion";
import Block from "./Block";

interface NewBlockUnlockedDialogProps {
  value: number;
  onContinue: () => void;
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

const NewBlockUnlockedDialog = ({ value, onContinue }: NewBlockUnlockedDialogProps) => {
  return (
    <motion.div
      className="fixed inset-0 bg-black bg-opacity-60 backdrop-blur-sm flex justify-center items-center z-50"
      variants={backdropVariants}
      initial="hidden"
      animate="visible"
      exit="hidden"
    >
      <motion.div
        className="bg-zinc-900 text-white p-8 rounded-2xl shadow-xl text-center w-[90%] max-w-md flex flex-col items-center"
        variants={modalVariants}
        initial="hidden"
        animate="visible"
        exit="exit"
      >
        <h2 className="text-2xl font-bold mb-4">New Block Unlocked</h2>

        <div className="w-20 h-20 my-4 relative flex items-center justify-center">
          <motion.div
            className="absolute w-full h-full rounded-xl"
            style={{ zIndex: 0 }}
            animate={{
              boxShadow: [
                "0 0 10px 3px rgba(255,255,255,0.5)",
                "0 0 20px 6px rgba(255,255,255,0.8)",
                "0 0 10px 3px rgba(255,255,255,0.5)",
              ],
            }}
            transition={{
              duration: 2,
              repeat: Infinity,
              repeatType: "loop",
              ease: "easeInOut",
            }}
          />
          <Block value={value} position={[0, 0]} />
        </div>

        <p className="text-xl mb-6">
          You reached the highest block ever!
        </p>

        <motion.button
          whileTap={{ scale: 0.95 }}
          onClick={onContinue}
          className="bg-blue-600 hover:bg-blue-800 transition px-6 py-2 rounded-full font-semibold text-lg"
        >
          Continue
        </motion.button>
      </motion.div>
    </motion.div>
  );
};

export default NewBlockUnlockedDialog;
