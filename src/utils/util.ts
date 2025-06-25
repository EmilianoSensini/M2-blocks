const colors: string[] = [
  "#ffca28", // 0 - ámbar cálido
  "#4a90e2", // 1 - azul más opaco
  "#ff6d00", // 2 - naranja fluorescente brillante
  "#ff4081", // 3 - rosa brillante
  "#4caf50", // 4 - verde vivo
  "#9c27b0", // 5 - violeta energético
  "#fbc02d", // 6 - mostaza suave (nuevo amarillo)
  "#f44336", // 7 - rojo cálido
  "#ff9800", // 8 - naranja quemado
];

export const numberToColor = (num: number): string => {
  const index = Math.floor(Math.log2(num)) % colors.length; // Circularidad con módulo
  return colors[index];
};

export const delay = (milliseconds: number): Promise<void> => {
  return new Promise(resolve => setTimeout(resolve, milliseconds));
};