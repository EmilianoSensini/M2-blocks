import { 
  createContext, 
  useContext, 
  useState, 
  ReactNode 
} from "react";
import { 
  DEFAULT_BASE 
} from "../types/game";

interface BaseContextType {
  base: number;
  setBase: (base: number) => void;
}

const BaseContext = createContext<BaseContextType | undefined>(undefined);

interface BaseProviderProps {
  children: ReactNode;
}

export const BaseProvider = ({ children }: BaseProviderProps) => {
  const [base, setBase] = useState<number>(DEFAULT_BASE);

  return (
    <BaseContext.Provider value={{ base, setBase }}>
      {children}
    </BaseContext.Provider>
  );
};

export const useBase = (): BaseContextType => {
  const context = useContext(BaseContext);
  if (!context) {
    throw new Error("useBase must be used within a BaseProvider");
  }
  return context;
};
