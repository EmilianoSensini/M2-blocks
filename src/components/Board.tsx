import Block, { 
  Position 
} from "./Block";
import { 
  Grid 
} from "../types/game";

interface BoardProps {
  grid: Grid;
  numOfColumns: number;
  onLaneClick: (lane: number) => void;
}

const Board = ({ grid, numOfColumns, onLaneClick }: BoardProps) => {
  const numOfRows = grid.length / numOfColumns;

  return (
    <div className="h-full">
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
          return <Block value={num} position={pos} key={i} style={{ pointerEvents: 'none' }} />;
        })}
      </div>
    </div>
  );
}

export default Board;