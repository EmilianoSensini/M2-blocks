import {
  motion,
  AnimatePresence,
  Variants,
} from "framer-motion";

interface ErrorAlertProps {
  visible: boolean;
  message: string;
  onAccept: () => void;
}

const backdropVariants: Variants = {
  hidden: { opacity: 0 },
  visible: { opacity: 1 },
};

const alertVariants: Variants = {
  hidden: { y: 100, opacity: 0 },
  visible: {
    y: 0,
    opacity: 1,
    transition: { type: "spring", damping: 20, stiffness: 120 },
  },
  exit: {
    y: 100,
    opacity: 0,
    transition: { duration: 0.3 },
  },
};

export default function ErrorAlert({ visible, message, onAccept }: ErrorAlertProps) {
  return (
    <AnimatePresence>
      {visible && (
        <motion.div
          className="fixed inset-0 bg-black bg-opacity-60 backdrop-blur-sm flex justify-center items-center z-50 px-4"
          variants={backdropVariants}
          initial="hidden"
          animate="visible"
          exit="hidden"
        >
          <motion.div
            className="bg-zinc-900 text-white p-6 rounded-2xl shadow-xl w-full max-w-md text-center"
            variants={alertVariants}
            initial="hidden"
            animate="visible"
            exit="exit"
          >
            <div className="flex flex-col items-center space-y-3">
              <div className="flex items-center space-x-2">
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  className="h-8 w-8 text-[#ff1a1a]"
                  fill="none"
                  viewBox="0 0 24 24"
                  stroke="currentColor"
                  strokeWidth={2}
                >
                  <path
                    strokeLinecap="round"
                    strokeLinejoin="round"
                    d="M12 9v4m0 4h.01M12 3C7.03 3 3 7.03 3 12s4.03 9 9 9 9-4.03 9-9-4.03-9-9-9z"
                  />
                </svg>
                <h3 className="text-2xl font-bold text-[#ff1a1a]">Error</h3>
              </div>
              <p className="text-gray-300">{message}</p>
              <motion.button
                whileTap={{ scale: 0.95 }}
                onClick={onAccept}
                className="mt-4 bg-[#ff1a1a] hover:bg-[#ff0000] transition px-6 py-2 rounded-full font-semibold text-white"
              >
                Accept
              </motion.button>
            </div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
