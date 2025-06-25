// src/context/ShotContext.tsx
import { createContext, useContext } from "react";

export interface ShotContextType {
  shotPosition: number | null;
  setShotPosition: (pos: number | null) => void;
}

export const ShotContext = createContext<ShotContextType | undefined>(undefined);

export const useShotContext = () => {
  const context = useContext(ShotContext);
  if (!context) {
    throw new Error("useShotContext must be used within a ShotProvider");
  }
  return context;
};
