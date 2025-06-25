const colors: string[] = [
  "#ffc100", // 2^11
  "#006eec", // 2^1
  "#ff6d00", // 2^2
  "#ff00a2", // 2^3
  "#3aee00", // 2^4
  "#c500ff", // 2^5
  "#1fd0d8", // 2^6
  "#ff1c1c", // 2^7
  "#ff7b42", // 2^8
  "#2eda6c", // 2^9
  '#e00055', // 2^10
];

export const numberToColor = (num: number): string => {
  const index = Math.floor(Math.log2(num)) % colors.length;
  return colors[index];
};

export const delay = (milliseconds: number): Promise<void> => {
  return new Promise(resolve => setTimeout(resolve, milliseconds));
};