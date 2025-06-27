/**
 * Formats large numbers in compact form using powers of 10.
 */

export const formatCompactNumber = (value: number): string => {
  if (value < 10_000) return value.toString();
  if (value < 1_000_000) return (value / 1_000).toFixed(0) + "k";
  if (value < 1_000_000_000) return (value / 1_000_000).toFixed(1).replace(/\.0$/, "") + "M";
  if (value < 1_000_000_000_000) return (value / 1_000_000_000).toFixed(1).replace(/\.0$/, "") + "B";
  if (value < 1_000_000_000_000_000) return (value / 1_000_000_000_000).toFixed(1).replace(/\.0$/, "") + "T";
  if (value < 1_000_000_000_000_000_000) return (value / 1_000_000_000_000_000).toFixed(1).replace(/\.0$/, "") + "Q";
  return (value / 1_000_000_000_000_000_000).toFixed(2).replace(/\.0+$/, "").replace(/(\.\d)0$/, "$1") + "e";
};

export const formatScore = (value: number): string => {
  if (value < 10_000) return value.toString();
  if (value < 1_000_000) return (value / 1_000).toFixed(1) + "k";
  if (value < 1_000_000_000) return (value / 1_000_000).toFixed(2) + "M";
  if (value < 1_000_000_000_000) return (value / 1_000_000_000).toFixed(3) + "B";
  if (value < 1_000_000_000_000_000) return (value / 1_000_000_000_000).toFixed(3) + "T";
  if (value < 1_000_000_000_000_000_000) return (value / 1_000_000_000_000_000).toFixed(3) + "Q";
  return (value / 1_000_000_000_000_000_000).toFixed(4) + "e";
};
