import { Grid } from "../types/game";

/**
 * Devuelve un color para un número, dependiendo de su exponente en la base proporcionada.
 * Usa una lista cíclica de colores.
 */
const colors: string[] = [
  "#ffc100", // ejemplo: base^11
  "#006eec", // base^1
  "#ff6d00", // base^2
  "#ff00a2", // base^3
  "#1ad900", // base^4
  "#a716fa", // base^5
  "#1fd0d8", // base^6
  "#ff1c1c", // base^7
  "#ff7b42", // base^8
  "#2eda6c", // base^9
  "#e00055", // base^10
];

/**
 * Asigna un color a un número según su exponente respecto a una base.
 * @param num Número positivo.
 * @param base Base del juego (por ejemplo, 2).
 * @returns Color en formato string.
 */
export const numberToColor = (num: number, base: number): string => {
  if (num <= 0 || base <= 1) return "#ffffff"; // fallback
  const exponent = Math.round(Math.log(num) / Math.log(base));
  const index = exponent % colors.length;
  return colors[index];
};


/**
 * Da formato compacto a números grandes usando potencias de 10:
 *
 * - < 10_000 → número normal
 * - ≥ 10_000 → k (mil)
 * - ≥ 1_000_000 → M (millón)
 * - ≥ 1_000_000_000 → B (mil millones)
 * - ≥ 1_000_000_000_000 → T (billón)
 * - ≥ 10^15 → Q (mil billones)
 * - ≥ 10^18 → e (trillones)
 *
 * @param value Número a formatear.
 * @returns String formateado.
 */
export const formatCompactNumber = (value: number): string => {
  if (value < 10_000) {
    return value.toString();
  } else if (value < 1_000_000) {
    return (value / 1_000).toFixed(0) + "k";
  } else if (value < 1_000_000_000) {
    return (value / 1_000_000).toFixed(1).replace(/\.0$/, "") + "M";
  } else if (value < 1_000_000_000_000) {
    return (value / 1_000_000_000).toFixed(1).replace(/\.0$/, "") + "B";
  } else if (value < 1_000_000_000_000_000) {
    return (value / 1_000_000_000_000).toFixed(1).replace(/\.0$/, "") + "T";
  } else if (value < 1_000_000_000_000_000_000) {
    return (value / 1_000_000_000_000_000).toFixed(1).replace(/\.0$/, "") + "Q";
  } else {
    return (value / 1_000_000_000_000_000_000).toFixed(2).replace(/\.0+$/, "").replace(/(\.\d)0$/, "$1") + "e";
  }
};

export const formatScore = (value: number): string => {
  if (value < 10_000) {
    return value.toString();
  } else if (value < 1_000_000) {
    return (value / 1_000).toFixed(1) + "k";
  } else if (value < 1_000_000_000) {
    return (value / 1_000_000).toFixed(2) + "M";
  } else if (value < 1_000_000_000_000) {
    return (value / 1_000_000_000).toFixed(3) + "B";
  } else if (value < 1_000_000_000_000_000) {
    return (value / 1_000_000_000_000).toFixed(3) + "T";
  } else if (value < 1_000_000_000_000_000_000) {
    return (value / 1_000_000_000_000_000).toFixed(3) + "Q";
  } else {
    return (value / 1_000_000_000_000_000_000).toFixed(4) + "e";
  }
};



/**
 * Pausa la ejecución por una cantidad dada de milisegundos.
 * @param milliseconds Tiempo en milisegundos.
 */
export const delay = (milliseconds: number): Promise<void> => {
  return new Promise(resolve => setTimeout(resolve, milliseconds));
};


export function isValidBase(value: number): boolean {
  return value >= 2 && value <= 10;
}

export function calculateAnimatedIndices(
  currentGrid: Grid,
  previousGrid: Grid | null,
  numOfColumns: number,
  movedUpColumns: number[],
  shotPosition: number
): Set<number> {
  const numOfRows = currentGrid.length / numOfColumns;
  const indices = new Set<number>();

  if (!previousGrid) return indices;

  const shotCol = shotPosition % numOfColumns;
  const filteredCols = movedUpColumns.filter((col) => col !== shotCol);

  for (const col of filteredCols) {
    for (let row = 0; row < numOfRows; row++) {
      const index = row * numOfColumns + col;
      if (currentGrid[index] !== "-" && previousGrid[index] === "-") {
        for (let r = row; r < numOfRows; r++) {
          const idx = r * numOfColumns + col;
          if (currentGrid[idx] !== "-") {
            indices.add(idx);
          }
        }
        break;
      }
    }
  }

  return indices;
}

export function getAnimationClass(
  isShotBlock: boolean,
  isAnimated: boolean,
  isMerged: boolean
): string {
  const classes = [];

  if (isShotBlock) classes.push("animate-shot-up");
  else if (isAnimated) classes.push("animate-slide-up");

  if (isMerged) classes.push("animate-pop");

  return classes.join(" ");
}