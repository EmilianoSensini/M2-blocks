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
  console.log("b=" + base);
  const exponent = Math.floor(Math.log(num) / Math.log(base));
  console.log(exponent);
  const index = exponent % colors.length;
  return colors[index];
};


/**
 * Da formato compacto a números grandes según la base del juego.
 * 
 * - Si el número < base^14: muestra el número tal cual.
 * - Si es >= base^14 y < base^20: se divide por 10³ y se añade "k".
 * - Si es >= base^20 y < base^23: se divide por 10⁶ y se añade "M".
 * - Si es >= base^23: se divide por 10⁵ y se añade "e".
 *
 * @param value Número a formatear.
 * @param base Base del juego (por ejemplo, 2, 3, 4...).
 * @returns String formateado.
 */
export const campNumber = (value: number, base: number): string => {
  if (value < Math.pow(base, 14)) {
    return value.toString();
  }

  const exponent = Math.floor(Math.log(value) / Math.log(base));
  const power = Math.pow(base, exponent);

  if (exponent >= 23) {
    return Math.round(power / 100000) + "e";
  } else if (exponent >= 20) {
    return Math.round(power / 1000000) + "M";
  } else if (exponent >= 14) {
    return Math.round(power / 1000) + "k";
  }

  return value.toString();
};

/**
 * Pausa la ejecución por una cantidad dada de milisegundos.
 * @param milliseconds Tiempo en milisegundos.
 */
export const delay = (milliseconds: number): Promise<void> => {
  return new Promise(resolve => setTimeout(resolve, milliseconds));
};
