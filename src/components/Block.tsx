import { 
  numberToColor 
} from "../utils/util";

export type Position = [number, number];
interface BlockProps {
  value: number;
  position: Position;
}

const Block = ({ value, position }: BlockProps) => {
  const [row, column] = position;
  return (
    <div
      className="font-montserrat w-full h-full flex items-center justify-center text-white text-2xl font-semibold rounded-xl"
      style={{
        backgroundColor: numberToColor(value),
        gridRow: row + 1,
        gridColumn: column + 1,
      }}
    >
      {value === 0 ? "" : value}
    </div>
  );
}


export default Block;
