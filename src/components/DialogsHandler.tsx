import { AnimatePresence } from "framer-motion";
import { useState, useEffect, useRef } from "react";
import NewBlockUnlockedDialog from "./NewBlockUnlockedDialog";
import NewBlockAddedDialog from "./NewBlockAddedDialog";
import EliminatedBlockDialog from "./EliminatedBlockDialog";
import { useBase } from "../contexts/BaseContext";

interface RecordSequenceDialogProps {
  visible: boolean;
  max: number;
  eliminated: number;
  onFinish: () => void;
}

const DialogsHandler = ({
  visible,
  max,
  eliminated,
  onFinish,
}: RecordSequenceDialogProps) => {
  const [step, setStep] = useState<"record" | "added" | "eliminated" | "none">("none");

  const { base } = useBase();
  
  const lastShownMax = useRef<number | null>(null);
  const lastShownAdded = useRef<number | null>(null);
  const lastShownEliminated = useRef<number | null>(null);

  // Calculamos added como derivado del valor de eliminated * base
  console.log(eliminated);
  console.log("B: " + base);
  const added = eliminated * base;
  console.log("A " + added);
  useEffect(() => {
    if (!visible) return;

    const isNewMax = max !== lastShownMax.current;
    const isNewAdded = added !== lastShownAdded.current;
    const isNewEliminated = eliminated !== lastShownEliminated.current;

    if (isNewMax) {
      setStep("record");
      lastShownMax.current = max;
    } else if (isNewAdded) {
      setStep("added");
      lastShownAdded.current = added;
    } else if (isNewEliminated) {
      setStep("eliminated");
      lastShownEliminated.current = eliminated;
    }
  }, [visible, max, added, eliminated]);

  const handleContinueNewRecordDialog = () => {
    const isNewAdded = added !== lastShownAdded.current;
    if (isNewAdded) {
      setStep("added");
      lastShownAdded.current = added;
    } else {
      handleContinueAddedDialog();
    }
  };

  const handleContinueAddedDialog = () => {
    const isNewEliminated = eliminated !== lastShownEliminated.current;
    if (isNewEliminated) {
      setStep("eliminated");
      lastShownEliminated.current = eliminated;
    } else {
      handleClose();
    }
  };

  const handleClose = () => {
    setStep("none");
    onFinish();
  };

  return (
    <AnimatePresence>
      {step === "record" && (
        <NewBlockUnlockedDialog
          value={max}
          onContinue={handleContinueNewRecordDialog}
        />
      )}
      {step === "added" && (
        <NewBlockAddedDialog
          value={added}
          onContinue={handleContinueAddedDialog}
        />
      )}
      {step === "eliminated" && (
        <EliminatedBlockDialog
          value={eliminated}
          onClose={handleClose}
        />
      )}
    </AnimatePresence>
  );
};

export default DialogsHandler;
