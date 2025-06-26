import { numberToColor } from "../utils/util";

export type Position = [number, number];

interface BlockProps {
  value: number;
  position: Position;
  style?: React.CSSProperties;
  className?: string; // ✅ soporte para animación
}

const Block = ({ value, position, style, className = "" }: BlockProps) => {
  const [row, column] = position;

  return (
    <div
      className={`font-montserrat w-full h-full flex items-center justify-center text-white text-2xl font-semibold rounded-xl overflow-hidden ${className}`}
      style={{
        backgroundColor: numberToColor(value),
        gridRow: row + 1,
        gridColumn: column + 1,
        ...style,
      }}
    >
      {value === 0 ? "" : value}
    </div>
  );
};

export default Block;
