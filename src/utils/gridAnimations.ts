import { 
  Grid 
} from "../types/game";

/**
 * Determines which indices should animate based on changes in the grid.
 */

export const calculateAnimatedIndices = (
  currentGrid: Grid,
  previousGrid: Grid | null,
  numOfColumns: number,
  movedUpColumns: number[],
  shotPosition: number
): Set<number> => {
  const numOfRows = currentGrid.length / numOfColumns;
  const indices = new Set<number>();

  if (!previousGrid) return indices;

  const shotCol = shotPosition % numOfColumns;
  const filteredCols = movedUpColumns.filter(col => col !== shotCol);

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
};

/**
 * Returns the animation class to apply based on the block's state.
 */

export const getAnimationClass = (
  isShotBlock: boolean,
  isAnimated: boolean,
  isMerged: boolean
): string => {
  const classes = [];

  if (isShotBlock) classes.push("animate-shot-up");
  else if (isAnimated) classes.push("animate-slide-up");

  if (isMerged) classes.push("animate-pop");

  return classes.join(" ");
};
