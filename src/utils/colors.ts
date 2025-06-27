/**
 * Returns a color for a number based on its exponent in the given base.
 * Uses a cyclic color palette.
 */
const colors: string[] = [
  "#ffc100", // base^11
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
 * Assigns a color to a number based on its exponent relative to a given base.
 * @param num A positive number.
 * @param base The base of the game (e.g., 2).
 * @returns A color string.
 */
export const numberToColor = (num: number, base: number): string => {
  if (num <= 0 || base <= 1) return "#ffffff"; // fallback
  const exponent = Math.round(Math.log(num) / Math.log(base));
  const index = exponent % colors.length;
  return colors[index];
};
