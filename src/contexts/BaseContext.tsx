import React, { createContext, useContext, useState, ReactNode } from "react";

interface BaseContextType {
  base: number;
  setBase: (b: number) => void;
}

const BaseContext = createContext<BaseContextType | undefined>(undefined);

export const BaseProvider = ({ children }: { children: ReactNode }) => {
  const [base, setBase] = useState(2); // valor inicial base 2 por defecto

  return (
    <BaseContext.Provider value={{ base, setBase }}>
      {children}
    </BaseContext.Provider>
  );
};

export const useBase = (): BaseContextType => {
  const context = useContext(BaseContext);
  if (!context) {
    throw new Error("useBase debe usarse dentro de un BaseProvider");
  }
  return context;
};
