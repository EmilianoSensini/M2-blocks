import { useEffect, useRef, useState } from "react";
import { useBase } from "../contexts/BaseContext"; // Ajusta ruta según dónde esté tu contexto
import { numberToColor, campNumber } from "../utils/util";

export type Position = [number, number];

interface BlockProps {
  value: number;
  position: Position;
  style?: React.CSSProperties;
  className?: string;
}

/**
 * Componente Block que representa cada bloque del juego.
 * Se adapta para trabajar con diferentes bases para potencias.
 * Ajusta tamaño de fuente dinámicamente para que el número quepa en el bloque.
 * Usa el contexto para obtener la base del juego.
 */
const Block = ({ value, position, style, className = "" }: BlockProps) => {
  const { base } = useBase();

  const [row, column] = position;
  const formattedValue = campNumber(value, base);

  const containerRef = useRef<HTMLDivElement>(null);
  const textRef = useRef<HTMLSpanElement>(null);
  const [fontSize, setFontSize] = useState<number>(24); // tamaño inicial de fuente (text-2xl ~ 24px)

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

    let size = 24; // Empieza con tamaño grande (text-2xl)
    text.style.fontSize = `${size}px`;

    // Reduce tamaño si el texto no entra con margen de seguridad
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
        backgroundColor: numberToColor(value, base),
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
