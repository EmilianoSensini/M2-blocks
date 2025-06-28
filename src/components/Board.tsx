import Block, { 
  Position 
} from "./Block";
import {
  Grid 
} from "../types/game";
import {
  calculateAnimatedIndices,
  getAnimationClass
} from "../utils";

interface BoardProps {
  grid: Grid;
  previousGrid: Grid | null;
  numOfColumns: number;
  onLaneClick: (lane: number) => void;
  shotPosition: number;
  movedUpColumns: number[];
  mergedPositions: number[];
  onColumnInfoClick?: (columnIndex: number) => void;
}

const Board = ({
  grid,
  previousGrid,
  numOfColumns,
  onLaneClick,
  shotPosition,
  movedUpColumns,
  onColumnInfoClick,
  mergedPositions,
}: BoardProps) => {
  const numOfRows = grid.length / numOfColumns;

  const animatedIndices = calculateAnimatedIndices(
    grid,
    previousGrid,
    numOfColumns,
    movedUpColumns,
    shotPosition
  );

  const mergedSet = new Set(mergedPositions);

  return (
    <div className="h-full overflow-hidden">
      <div
        className="grid gap-1 rounded h-full p-2"
        style={{
          gridTemplateColumns: `repeat(${numOfColumns}, 1fr)`,
          gridTemplateRows: `repeat(${numOfRows}, 1fr)`,
        }}
      >
        {/* Lane selectors */}
        {Array.from({ length: numOfColumns }).map((_, i) => (
          <div
            key={i}
            className="rounded cursor-pointer bg-neutral-900 hover:bg-neutral-700"
            style={{
              gridColumn: i + 1,
              gridRow: `1 / span ${numOfRows}`,
            }}
            onClick={ () => {
              if (onColumnInfoClick) {
                onColumnInfoClick(i + 1);
              } else {
                onLaneClick(i + 1);
              }
            }}
          />
        ))}

        {/* Blocks */}
        {grid.map((num, i) => {
          if (num === "-") return null;

          const row = Math.floor(i / numOfColumns);
          const col = i % numOfColumns;
          const pos: Position = [row, col];

          const isShotBlock = i === shotPosition;
          const isAnimated = animatedIndices.has(i);
          const isMerged = mergedSet.has(i);

          const animationClass = getAnimationClass(
            isShotBlock,
            isAnimated,
            isMerged
          );

          return (
            <Block
              key={`${i}-${num}`}
              value={num}
              position={pos}
              style={{ pointerEvents: "none" }}
              className={animationClass}
            />
          );
        })}
      </div>
    </div>
  );
};

export default Board;
