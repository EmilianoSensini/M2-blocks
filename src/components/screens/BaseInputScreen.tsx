import { 
  useState 
} from "react";
import { 
  motion
} from "framer-motion";
import { 
  isValidBase 
} from "../../utils";
import ErrorAlert from "../ErrorAlert";

type BaseInputScreenProps = {
  onBack: () => void;
  onSubmit: (value: number) => void;
};

export default function BaseInputScreen({ onBack, onSubmit }: BaseInputScreenProps) {
  const [input, setInput] = useState("");
  const [errorVisible, setErrorVisible] = useState(false);
  const [errorMessage, setErrorMessage] = useState("");

  const handleChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (/^\d*$/.test(e.target.value)) {
      setInput(e.target.value);
    }
  };

  const submitBase = () => {
    const value = parseInt(input);
    if (!isNaN(value) && isValidBase(value)) {
      onSubmit(value);
    } else {
      showError("Please enter a valid base between 3 and 10.");
    }
  };

  const handleKeyDown = (e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.key === "Enter") submitBase();
  };

  const showError = (msg: string) => {
    setErrorMessage(msg);
    setErrorVisible(true);
  };

  const handleAcceptError = () => {
    setErrorVisible(false);
    setErrorMessage("");
  };

  return (
    <motion.div
      key="custom_base"
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      transition={{ duration: 0.3 }}
      className="text-center space-y-6 max-w-md w-full"
    >
      <h2 className="text-3xl font-bold mb-2">Custom Base Mode</h2>
      <p className="text-xl text-gray-300 max-w-lg mx-auto">
        Enter a base between 3 and 10:
      </p>

      <div className="flex gap-2 justify-center items-center">
        <input
          type="text"
          inputMode="numeric"
          value={input}
          onChange={handleChange}
          onKeyDown={handleKeyDown}
          autoFocus
          placeholder="e.g., 3"
          className="w-28 px-4 py-2 rounded-xl border-2 border-gray-600 bg-[#111] text-white text-xl text-center caret-blue-500"
        />
        <motion.button
          whileTap={{ scale: 0.95 }}
          onClick={submitBase}
          className="h-[48px] aspect-square flex items-center justify-center rounded-xl bg-[#0054fd] text-white hover:bg-[#0049dc] transition"
          aria-label="Submit base"
        >
          <svg
            xmlns="http://www.w3.org/2000/svg"
            className="h-6 w-6"
            fill="none"
            viewBox="0 0 24 24"
            stroke="currentColor"
            strokeWidth={2}
          >
            <path strokeLinecap="round" strokeLinejoin="round" d="M9 5l7 7-7 7" />
          </svg>
        </motion.button>
      </div>

      <ErrorAlert visible={errorVisible} message={errorMessage} onAccept={handleAcceptError} />

      <div className="flex justify-center mt-8">
        <motion.button
          onClick={onBack}
          whileHover={{ scale: 1.01, color: "#3b82f6" }}
          whileTap={{ scale: 0.98 }}
          className="flex items-center space-x-2 text-sm text-gray-400 hover:text-blue-500 transition cursor-pointer select-none"
        >
          <svg
            xmlns="http://www.w3.org/2000/svg"
            className="w-5 h-5"
            fill="none"
            viewBox="0 0 24 24"
            stroke="currentColor"
            strokeWidth={2}
          >
            <path strokeLinecap="round" strokeLinejoin="round" d="M15 19l-7-7 7-7" />
          </svg>
          <span className="text-lg">Back to Home</span>
        </motion.button>
      </div>
    </motion.div>
  );
}
