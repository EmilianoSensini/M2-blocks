import Block, { Position } from "./Block";
import { Grid } from "../types/game";

interface BoardProps {
  grid: Grid;
  previousGrid: Grid | null;
  numOfColumns: number;
  onLaneClick: (lane: number) => void;
  shotPosition: number;
  movedUpColumns: number[];
  mergedPositions: number[];
}

const Board = ({
  grid,
  previousGrid,
  numOfColumns,
  onLaneClick,
  shotPosition,
  movedUpColumns,
  mergedPositions,
}: BoardProps) => {
  const numOfRows = grid.length / numOfColumns;

  console.log(mergedPositions);

  mergedPositions.forEach(e => console.log(e));

  const animatedIndices = new Set<number>();

  // Set para quick lookup de mergedPositions
  const mergedSet = new Set(mergedPositions);

  // Obtener la columna desde donde se disparó
  const shotCol = shotPosition % numOfColumns;

  // Filtrar columnas movidas que no son la de disparo
  const filteredMovedCols = movedUpColumns.filter((col) => col !== shotCol);

  if (previousGrid) {
    for (const col of filteredMovedCols) {
      for (let row = 0; row < numOfRows; row++) {
        const i = row * numOfColumns + col;
        if (grid[i] !== "-" && previousGrid[i] === "-") {
          // Desde acá, todos los bloques visibles hacia abajo deben animarse
          for (let r = row; r < numOfRows; r++) {
            const idx = r * numOfColumns + col;
            if (grid[idx] !== "-") {
              animatedIndices.add(idx);
            }
          }
          break; // Ya encontramos el primer cambio de esta columna
        }
      }
    }
  }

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

          const row = Math.floor(i / numOfColumns);
          const col = i % numOfColumns;
          const pos: Position = [row, col];

          const isShotBlock = i === shotPosition;
          const isAnimated = animatedIndices.has(i);
          const isMerged = mergedSet.has(i);

          // Construir clases de animación combinadas
          let animationClass = "";

          if (isShotBlock) {
            animationClass = "animate-shot-up";
          } else if (isAnimated) {
            animationClass = "animate-slide-up";
          }

          if (isMerged) {
            // Agregar la clase de pop (puede combinarse con las otras animaciones si querés)
            animationClass += (animationClass ? " " : "") + "animate-pop";
          }

          return (
            <Block
              key={i}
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
