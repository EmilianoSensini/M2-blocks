import { 
  useEffect, 
  useRef, 
  useState, 
  CSSProperties 
} from "react";
import { 
  useBase 
} from "../contexts/BaseContext";
import { 
  numberToColor, 
  formatCompactNumber 
} from "../utils/utils";

export type Position = [number, number];

interface BlockProps {
  value: number;
  position: Position;
  style?: CSSProperties;
  className?: string;
}

const MIN_FONT_SIZE = 8;
const MAX_FONT_SIZE = 24;
const HORIZONTAL_PADDING = 8; // px (4px per side)
const VERTICAL_PADDING = 4;   // px (2px per side)

/**
 * Game block component.
 * Dynamically adjusts font size to fit content.
 * Color and format are determined based on current base.
 */
const Block = ({ value, position, style, className = "" }: BlockProps) => {
  const { base } = useBase();
  const [row, column] = position;
  const formattedValue = formatCompactNumber(value);

  const containerRef = useRef<HTMLDivElement>(null);
  const textRef = useRef<HTMLSpanElement>(null);
  const [fontSize, setFontSize] = useState<number>(MAX_FONT_SIZE);

  useEffect(() => {
    const container = containerRef.current;
    const text = textRef.current;

    if (!container || !text) return;

    const availableWidth = container.clientWidth - HORIZONTAL_PADDING;
    const availableHeight = container.clientHeight - VERTICAL_PADDING;

    let currentSize = MAX_FONT_SIZE;
    text.style.fontSize = `${currentSize}px`;

    while (
      (text.scrollWidth > availableWidth || text.scrollHeight > availableHeight) &&
      currentSize > MIN_FONT_SIZE
    ) {
      currentSize--;
      text.style.fontSize = `${currentSize}px`;
    }

    setFontSize(currentSize);
  }, [formattedValue]);

  const shouldRenderText = value !== 0;

  return (
    <div
      ref={containerRef}
      className={`font-montserrat w-full h-full flex items-center justify-center text-white font-semibold rounded-xl overflow-hidden ${className}`}
      style={{
        backgroundColor: numberToColor(value, base),
        gridRow: row + 1,
        gridColumn: column + 1,
        ...style,
      }}
    >
      {shouldRenderText && (
        <span
          ref={textRef}
          style={{
            fontSize: `${fontSize}px`,
            lineHeight: 1,
            whiteSpace: "nowrap",
            textAlign: "center",
          }}
        >
          {formattedValue}
        </span>
      )}
    </div>
  );
};

export default Block;
