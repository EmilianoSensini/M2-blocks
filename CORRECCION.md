### Nota: 110

### ⚙️ Funcionalidad

#### 📌 Generación aleatoria del bloque a disparar
- ✅ funciona correctamente.
- ➕ el rango se establece usando una tabla, para valores hasta $b^{14}$, y a partir de allí se generaliza.

#### 📌 Efecto del disparo de un bloque
- ✅ funciona correctamente.
- ➕➕ se extiende la estructura del término `effect` como soporte tanto para la lógica del juego, como para la realización de animaciones en la interfaz gráfica.
- ➕ permite disparar un bloque en una columna llena si éste coincide con el bloque en el fondo de la columna.
- ➕➕ se implementó una lógica de disparo y efectos que es fiel al juego original, **lo que fue un desafío importante**.

#### 📌 Avisos “Combo x N”
- ✅ funciona correctamente.

#### 📌 Avisos de nuevo bloque máximo logrado.
- ✅ funciona correctamente.

#### 📌 Limpieza de bloques retirados.
- ✅ funciona correctamente.
- ➕ se contempla el caso en que se logre un bloque máximo que implique retirar más de un número.

#### 📌 Booster Hint jugada
- ✅ funciona correctamente.

#### 📌 Booster Bloque siguiente.
- ✅ funciona correctamente.
- ➕ se contempla el caso en que el bloque siguiente quede fuera de rango luego del disparo del bloque actual, pidiendo un nuevo bloque aleatorio que respete el nuevo rango.

#### 🚀 Extras
- ➕➕ soporta un modo "Custom Base" donde se puede elegir la base de los números del juego. Es notable la parametrización de toda la lógica del juego a una base arbitraria `b`.
- ➕ soporta grillas de cualquier tamaño.
- ➕ formateo abreviado para números grandes (y enormes).
- ➕➕ se tuvieron en cuenta diferentes consideraciones de eficiencia a lo largo de toda la implementación.
- ➕➕ Se tomaron diferentes medidas para dar lugar a un código de calidad, como el uso de `useReducer`, `useContext`, y clase específica centralizando las animaciones.
- ➕ se emplearon predicados dinámicos para mantener parte del estado del juego y del procesamiento de los disparos en Prolog.
- ➕➕ se incluyeron una gran diversidad de animaciones, desde los efectos relacionados con el juego, hasta los modales y popups.
- ➕ Interfaz responsive.
- ➕ Se usaron librerías como `tailwindcss` y `framer-motion`.
- ➕ música, con posibilidad de ajustar volumen y desactivarla.
- ➕ pausado y reinicio del juego.
- ➕ avisos y carteles muy bien logrados, al estilo de los del juego original.
- ➕ fin del juego


### 📚 Documentación
- ➕➕ la documentación en muy clara y completa, y se encuentra muy bien organizada. Se explican los aspectos y decisiones más importantes de la implementación de los requerimientos y funcionalidades adicionales.
- ➕ para clarificar las explicaciones se incluyen links a ejemplos de jugadas usando gifs animados, que resultan muy efectivos para entender los conceptos!
- ✅/➕ se incluyen casos de test, varios de ellos muy interesantes y complejos!