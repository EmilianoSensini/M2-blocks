import { 
  motion 
} from "framer-motion";

interface ComboPopupProps {
  combo: number;
}

export default function ComboPopup({ combo }: ComboPopupProps) {
  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.7, y: 10 }}
      animate={{ opacity: 1, scale: 1, y: 0 }}
      exit={{ opacity: 0, scale: 0.7, y: -10 }}
      transition={{ duration: 0.25, ease: "easeOut" }}
      className="pointer-events-none fixed top-1/2 transform text-white font-extrabold text-2xl select-none drop-shadow-lg"
    >
      ¡Combo x{combo}!
    </motion.div>
  );
}