import { useEffect, useRef, useState } from "react";
import { numberToColor } from "../utils/util";

export type Position = [number, number];

interface BlockProps {
  value: number;
  position: Position;
  style?: React.CSSProperties;
  className?: string;
}

/**
 * Formats a number (expected to be a power of 2) into the game's notation system.
 * Numbers < 2¹⁴ (16,384) are displayed as-is.
 * Numbers ≥ 2¹⁴ are formatted with a letter (k, M, e) based on their power of 2:
 * - k: 2¹⁴ (16,384) to 2¹⁹ (524,288) → divide by 10³ (1,000), round to nearest integer
 *     e.g., 16,384 → 16k, 524,288 → 524k
 * - M: 2²⁰ (1,048,576) to 2²² (4,194,304) → divide by 10⁶ (1,000,000), round to nearest integer
 *     e.g., 2,097,152 → 2M, 4,194,304 → 4M
 * - e: 2²³ (8,388,608) and above → divide by 10⁵ (100,000), round to nearest integer
 *     e.g., 67,108,864 → 671e
 * The coefficient is rounded to the nearest integer for display simplicity.
 * Assumes input is an exact power of 2; otherwise, formats based on the closest power.
 */
const campNumber = (value: number): string => {
  if (value < 16384) {
    return value.toString();
  }

  // Calculate the power of 2 (n where value = 2ⁿ)
  const exponent = Math.floor(Math.log2(value));
  const powerOfTwo = Math.pow(2, exponent);

  if (exponent >= 23) {
    // e: 2²³ and above (8,388,608 and higher)
    return Math.round(powerOfTwo / 100000) + "e";
  } else if (exponent >= 20 && exponent <= 22) {
    // M: 2²⁰ to 2²² (1,048,576 to 4,194,304)
    return Math.round(powerOfTwo / 1000000) + "M";
  } else if (exponent >= 14 && exponent <= 19) {
    // k: 2¹⁴ to 2¹⁹ (16,384 to 524,288)
    return Math.round(powerOfTwo / 1000) + "k";
  }

  // Fallback for unexpected cases
  return value.toString();
};

/**
 * Determines the Tailwind font size class based on the length of the formatted number.
 * - Length < 4: text-2xl (24px)
 * - Length ≥ 4 and < 6: text-xl (20px)
 * - Length ≥ 6: text-lg (16px)
 */

const Block = ({ value, position, style, className = "" }: BlockProps) => {
  const [row, column] = position;
  const formattedValue = campNumber(value);

  const containerRef = useRef<HTMLDivElement>(null);
  const textRef = useRef<HTMLSpanElement>(null);
  const [fontSize, setFontSize] = useState<number>(24); // text-2xl ≈ 24px

  useEffect(() => {
    const container = containerRef.current;
    const text = textRef.current;

    if (!container || !text) return;

    const containerWidth = container.clientWidth;
    const containerHeight = container.clientHeight;

    // Padding virtual para que el texto tenga "respiro"
    const paddingHorizontal = 8; // px total (4px por lado aprox)
    const paddingVertical = 4;

    const availableWidth = containerWidth - paddingHorizontal;
    const availableHeight = containerHeight - paddingVertical;

    let size = 24; // start at 2xl
    text.style.fontSize = `${size}px`;

    // Reducir tamaño si el texto no entra con el margen de seguridad
    while (
      (text.scrollWidth > availableWidth || text.scrollHeight > availableHeight) &&
      size > 8
    ) {
      size--;
      text.style.fontSize = `${size}px`;
    }

    setFontSize(size);
  }, [formattedValue]);

  return (
    <div
      ref={containerRef}
      className={`font-montserrat w-full h-full flex items-center justify-center text-white font-semibold rounded-xl overflow-hidden ${className}`}
      style={{
        backgroundColor: numberToColor(value),
        gridRow: row + 1,
        gridColumn: column + 1,
        ...style,
      }}
    >
      {value === 0 ? (
        ""
      ) : (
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
