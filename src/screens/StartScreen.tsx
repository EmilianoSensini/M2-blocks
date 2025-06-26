import { useState, lazy, Suspense } from "react";
import { AnimatePresence, motion } from "framer-motion";

const Game = lazy(() => import("../Game"));

const BASE_ORIGINAL = 2;

type Screen = "inicio" | "base" | "juego";

const LoaderOverlay = () => (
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

export default function StartScreen() {
  const [screen, setScreen] = useState<Screen>("inicio");
  const [base, setBase] = useState<number | null>(null);
  const [baseInput, setBaseInput] = useState("");

  const handleStart = (chosenBase: number) => {
    setBase(chosenBase);
    setScreen("juego");
  };

  const handleBaseInputChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const val = e.target.value;
    if (/^\d*$/.test(val)) {
      setBaseInput(val);
    }
  };

  const handleBaseInputKeyDown = (e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.key === "Enter") {
      const value = parseInt(baseInput);
      if (!isNaN(value) && value >= 2) {
        setBase(value);
        setScreen("juego");
      } else {
        alert("Ingrese una base válida (mayor o igual a 2)");
      }
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-black text-white px-4 relative">
      {/* Pantalla inicio/base */}
      {screen !== "juego" && (
        <AnimatePresence mode="wait">
          {screen === "inicio" && (
            <motion.div
              key="inicio"
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              transition={{ duration: 0.3 }}
              className="text-center space-y-6 max-w-md w-full"
            >
              <h1 className="text-4xl font-bold mb-4">M2Blocks 🧱</h1>
              <p className="text-lg text-gray-300">Selecciona un modo de juego</p>

              <div className="space-y-4">
                <button
                  onClick={() => handleStart(BASE_ORIGINAL)}
                  className="w-full py-3 rounded-xl bg-blue-600 text-white text-lg font-semibold hover:bg-blue-500 transition"
                >
                  🎯 Modo Original
                </button>

                <button
                  onClick={() => setScreen("base")}
                  className="w-full py-3 rounded-xl bg-green-500 text-black text-lg font-semibold hover:bg-green-400 transition"
                >
                  🧮 Modo Alternativo
                </button>
              </div>
            </motion.div>
          )}

          {screen === "base" && (
            <motion.div
              key="base"
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              transition={{ duration: 0.3 }}
              className="text-center space-y-6 max-w-md w-full"
            >
              <h2 className="text-3xl font-bold mb-2">Modo Alternativo</h2>
              <p className="text-lg text-gray-300">
                Ingresá la base con la que querés jugar (ej. 2, 10, 16):
              </p>
              <input
                type="text"
                inputMode="numeric"
                pattern="[0-9]*"
                value={baseInput}
                onChange={handleBaseInputChange}
                onKeyDown={handleBaseInputKeyDown}
                placeholder="Ej: 2"
                className="w-full px-4 py-2 rounded-xl border-2 border-gray-600 bg-[#111] text-white text-xl focus:outline-none focus:border-blue-500 text-center caret-blue-500"
              />

              <motion.button
                onClick={() => setScreen("inicio")}
                whileHover={{ scale: 1.05, color: "#3b82f6" }}
                whileTap={{ scale: 0.95 }}
                className="mt-4 flex items-center justify-center space-x-2 text-sm text-gray-400 hover:text-blue-500 transition cursor-pointer select-none"
                aria-label="Volver al inicio"
              >
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  fill="none"
                  viewBox="0 0 24 24"
                  stroke="currentColor"
                  strokeWidth={2}
                  className="w-5 h-5"
                >
                  <path
                    strokeLinecap="round"
                    strokeLinejoin="round"
                    d="M15 19l-7-7 7-7"
                  />
                </svg>
                <span>Volver al inicio</span>
              </motion.button>
            </motion.div>
          )}
        </AnimatePresence>
      )}

      {/* Game montado solo si screen es juego */}
      {screen === "juego" && (
        <Suspense fallback={<LoaderOverlay />}>
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            transition={{ duration: 0.3 }}
            style={{
              width: "100%",
              height: "100%",
              position: "relative",
              zIndex: 0,
            }}
          >
            <Game base={base ?? BASE_ORIGINAL} />
          </motion.div>
        </Suspense>
      )}
    </div>
  );
}
