import { 
  motion 
} from "framer-motion";

export default function LoaderOverlay() {
  return (
    <div className="fixed inset-0 bg-black/60 backdrop-blur-sm z-50 flex items-center justify-center">
      <motion.svg
        width="64"
        height="64"
        viewBox="0 0 50 50"
        className="spinner"
        initial={{ rotate: 0 }}
        animate={{ rotate: 360 }}
        transition={{ repeat: Infinity, duration: 1.5, ease: "linear" }}
        stroke="#3b82f6"
        strokeWidth="4"
        fill="none"
        strokeLinecap="round"
      >
        <motion.circle
          cx="25"
          cy="25"
          r="20"
          strokeDasharray="90 150"
          strokeDashoffset="0"
          animate={{
            strokeDashoffset: [0, -220],
            strokeDasharray: ["90 150", "50 190", "90 150"],
          }}
          transition={{
            duration: 1.5,
            repeat: Infinity,
            ease: "easeInOut",
          }}
        />
      </motion.svg>
    </div>
  );
}
