import Block, { Position } from "./Block";
import { Grid } from "../types/game";

interface BoardProps {
  grid: Grid;
  previousGrid: Grid | null;
  numOfColumns: number;
  onLaneClick: (lane: number) => void;
}

const Board = ({ grid, previousGrid, numOfColumns, onLaneClick }: BoardProps) => {
  const numOfRows = grid.length / numOfColumns;

  const isNewBlock = (i: number) =>
    previousGrid?.[i] === "-" && grid[i] !== "-";

  return (
    <div className="h-full overflow-hidden">
      <div
        className="grid gap-1 rounded h-full p-2"
        style={{
          gridTemplateColumns: `repeat(${numOfColumns}, 1fr)`,
          gridTemplateRows: `repeat(${numOfRows}, 1fr)`,
        }}
      >
        {Array.from({ length: numOfColumns }).map((_, i) => (
          <div
            key={i}
            className="rounded cursor-pointer bg-neutral-900 hover:bg-neutral-700"
            style={{
              gridColumn: i + 1,
              gridRow: `1 / span ${numOfRows}`,
            }}
            onClick={() => onLaneClick(i + 1)}
          />
        ))}

        {grid.map((num, i) => {
          if (num === "-") return null;

          const pos: Position = [Math.floor(i / numOfColumns), i % numOfColumns];
          const className = isNewBlock(i) ? "animate-slide-up" : "";

          return (
            <Block
              key={i}
              value={num}
              position={pos}
              style={{ pointerEvents: "none" }}
              className={className}
            />
          );
        })}
      </div>
    </div>
  );
};

export default Board;
