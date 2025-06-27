
# Informe de la Resolución del Proyecto
*M2 Blocks - Lógica para Cs. de la Computación - 2025*

**Comisión 22**:
- Paul Agustin
- Sensini Serier Emiliano
- Castro Thomas
---

# Consideraciones generales del proyecto

Nuestro proyecto utiliza una serie de **predicados dinámicos**, los cuales consideramos útiles a lo largo del desarrollo. Algunos se emplean para reducir la cantidad de parámetros entre métodos, y otros para favorecer la eficiencia del programa.
Algunos predicados dinámicos usados:
* `currentGrid/1`: Es la grilla actual, y es accedida y actulaizada a lo largo de todo el codigo.
* `gridNumColumns/1`: Es la cantidad de columnas de la grilla. Se inicializa en el predicado `init/2` y mantiene un valor constante durante la ejecución. De esta forma evitamos pasarlo como parámetro en todos los métodos.
* `gridLength/1`: Representa el tamaño de la grilla (cantidad total de celdas). Se inicializa al pasar la grilla en `init/2`, y luego se mantiene constante. Tener este valor almacenado como predicado dinámico nos permite evitar calcularlo repetidamente, mejorando así la eficiencia.
* `maxGridNumber/1`: Corresponde al número del bloque más grande presente en la grilla. Se actualiza durante el juego conforme se generan merges.
Todos estos predicados se inicializan en un método `initGame/2` dentro del archivo proylcc. Además de estos, hay otros predicados dinámicos que se utilizan en niveles más bajos de programación, los cuales se detallarán en sus secciones correspondientes cuando sea necesario.
> [!NOTE]  
>  * La programacion del juego **no esta atada a base dos**, esta generalizada a cualquier base. Es posible ver esto en el modo alternativo que presentamos.
>  
> * La lógica del juego es **ajustable a cualquier tamaño de cuadrícula y número de columnas**, siempre que sean coherentes (es decir, la longitud de la cuadrícula debe ser un múltiplo de la cantidad de columnas). Sin embargo, el front-end no está diseñado para cualquier tamaño, y en algunos casos la visualización se verá afectada.

> [!WARNING]  
> Si estás testeando casos de grillas en una base específica, es necesario que el modo corresponda con esa base.

## Lógica de gereración de bloque para lanzar

Primero se detallará la lógica utilizada para la creación de bloques aleatorios que son lanzados en el juego, para realizar esto es importante tener en cuenta la base en la que se esta jugando. Para ello, es fundamental considerar la base sobre la que se está jugando; a partir de este momento, la base del juego se simbolizará con la letra **b**.

El metodo principal es `randomBlock/1`, el cual en base al numero mas grande de la grilla generara un numero random.
* Si la grilla está vacía, es decir, al comienzo del juego, el número generado será siempre $b^1$ (por defecto 2 si la base es 2).
*  De lo contrario, se obtiene el número máximo actual (`maxGridNumber`), y en base a ese valor, se calcula un rango permitido para generar un nuevo bloque aleatorio, y se genera un número aleatorio que es una potencia de la base dentro de ese rango.

Para determinar los límites superior e inferior del rango desde el cual se puede generar un número aleatorio, se procede de la siguiente manera: Conociendo la base del juego (que permanece constante a lo largo de todo el juego y se accede a través de un predicado dinámico `gameBaseNumber/1`), se extrae el exponente, y con ese exponente se puede establecer el rango de generación. Esto se lleva a cabo según la siguiente tabla.

| **Máximo de la Grilla**      | **Rango de generación**         | **Observación**                    |
|------------------------------|---------------------------------|------------------------------------|
| $b^1, b^2, b^3$              | $b^1$ a $b^2$                   |                                    |
| $b^4$                        | $b^1$ a $b^3$                   |                                    |
| $b^5$                        | $b^1$ a $b^4$                   |                                    |
| $b^6$                        | $b^1$ a $b^5$                   |                                    |
| $b^7, b^8, b^9$              | $b^1$ a $b^6$                   |                                    |
| $b^{10}$                     | $b^2$ a $b^7$                   | Se retira $b^1$                    |
| $b^{11}$                     | $b^3$ a $b^8$                   | Se retira $b^2$                    |
| $b^{12}, b^{13}$             | $b^4$ a $b^9$                   | Se retira $b^3$                    |
| $b^{14}$                     | $b^5$ a $b^{10}$                | Se retira $b^4$                    |
| ...                          | ...                             | ...                                |		

Para exponentes más grandes se aplica una regla general, consideremos que el exponente del máximo de la grilla es **m**, entonces:  
* La cota inferior es  $b^{m-9}$
* La cota superior es $b^{m-4}$
* El número a retirar es $b^{m-10}$

A continuación, para generar un número aleatorio dentro del rango, se toman los exponentes de las cotas y se genera un exponente aleatorio entre esos dos; la base elevada a ese exponente aleatorio es el bloque que se lanzará.

## Lógica de disparo de bloque

Una vez que el jugador tiene un bloque y selecciona una columna para lanzarlo, se inicia una secuencia de etapas que definen el comportamiento del disparo. A continuación se detallan las distintas fases que atraviesa este proceso:
	
1. **Reseteo del combo actual y el maximo merge logrado en el disparo**: El combo actual** y el máximo merge logrado durante el disparo se reinician a 0. Estos atributos están implementados como predicados dinámicos, con el nombre de `currentCombo/1` y `actualMaxMerge/1`. Como ambos se actualizan durante la ejecución del disparo, es fundamental reiniciar su estado al comienzo de cada nuevo lanzamiento.

2. **Insertar bloque en columna**: En esta etapa se evalúa si el bloque puede ser insertado en la columna indicada. Se realiza mediante un predicado auxiliar que contempla tres casos posibles:
		* **La columna tiene espacio libre:** el bloque se inserta correctamente y se devuelve el efecto correspondiente a la inserción.
		* **La columna está llena**, pero **el bloque lanzado coincide con el último bloque de la columna:** en este caso, ambos bloques se mergean. El resultado de la fusión reemplaza al último bloque de la columna. Además, se actualizan el `currentCombo` y el `actualMaxMerge`, y se devuelve el efecto correspondiente.
		* **La columna está llena** y **el bloque no coincide con el último bloque:** el predicado auxiliar falla, lo cual es correcto, ya que el disparo no es válido en esa columna.

3. Una vez insertado el bloque, se analiza la posición resultante y se determinan las posibles fusiones en cadena provocadas por el disparo. Esta etapa se lleva a cabo mediante un predicado separado, que devuelve una lista de efectos asociados a cada uno de los mergeos efectuados.

> Se explicará esta lógica en profundidad más adelante. [Ir a proceso de mergeo](#proceso-de-mergeo)

4.  **Remover el mas chico de ser necesario** Esta es la etapa final del disparo. Luego de que se hayan ejecutado todos los mergeos provocados por el lanzamiento, se llama a un método auxiliar que, en base al valor del `actualMaxMerge`, elimina el o los bloques más pequeños si es necesario.

> Al igual que el paso anterior, este mecanismo se detalla en una sección posterior del informe. [Ir a limpieza de los bloques más pequeños](#limpieza-de-los-bloques-más-pequeños)

### Proceso de mergeo

El mergeo es una parte fundamental del juego, y lograr que se comporte de manera correcta y fiel a la lógica original no es una tarea sencilla. Analizar **dónde mergear** y **con qué bloques hacerlo** requiere un diseño preciso.

El predicado encargado del mergeo se divide en **fases con responsabilidades bien separadas**, que en conjunto se encargan de llevar a cabo la operación completa:

1. **Encontrar oportunidad de mergeo**: Este método cumple una tarea primordial: determinar **dónde** debe ocurrir el mergeo y **qué bloques** deben participar. El sistema de prioridades que sigue este análisis es interesante, ya que **no se limita a los bloques adyacentes del bloque insertado**, sino que también considera los **adyacentes de esos adyacentes**.
El orden de prioridades es el siguiente:
	1. **La posición que tenga mayor cantidad de bloques adyacentes iguales:** Si, por ejemplo, el bloque insertado tiene dos adyacentes iguales, pero uno de esos adyacentes a su vez tiene tres adyacentes iguales, entonces el mergeo ocurre en esa posición más favorable.. [Ejemplo](#caso-mergeo-en-posición-con-más-adyacentes)
	2. **La última posición actualizada:** Si hay un empate en la cantidad de bloques adyacentes, se prioriza la **última posición que fue actualizada**.[Ejemplo](#caso-mergeo-en-ultima-posición-actualizada)
	3. **La posición originalmente analizada (por defecto):** Si ninguna de las condiciones anteriores se cumple, el mergeo se realiza en la **posición del bloque insertado**.[Ejemplo](#caso-mergeo-en-posición-actual)

2. **Verificar si hay posiciones para mergear**: En esta fase se analizan las posiciones obtenidas en el paso anterior:
	* **Si no hay posiciones para mergear**, el proceso finaliza y se devuelve una **lista vacía de efectos**.
	* **Si hay bloques para mergear**, se continúa con los pasos siguientes.

4. **Ejecutar merge**: Con la posición destino del mergeo y las posiciones involucradas, se procede a realizar el merge como tal. El proceso de mergeo consiste en los siguiente:
	1. **Cálculo de puntos**: Se calcula el puntaje teniendo en cuenta el valor del bloque a mergear, la cantidad de bloques mergeados y la base en la que se esta jugando
	2. **Limplieza de posiciones a mergear**: Se eliminan de la grilla las posiciones que van a ser fusionadas.
	3. **Inserción del bloque**: Se inserta el nuevo bloque en la **posición seleccionada para el mergeo**.
	4. **Actualización de combo y merge máximo:**: Se incerementa el combo y se acutliza el merge maximo actual y el maximo numero de la grilla si el bloque resultante del mergeo es mayor que los valores que se tenían anteriormente.
5. **Aplicar Gravedad despues del mergeo**: Finalmente, se aplica la gravedad para reorganizar los bloques.  
A partir de las posiciones que fueron mergeadas, se extraen las **columnas afectadas** (sin repeticiones), y se actualizan los predicados dinámicos auxiliares `currentLastUpdatedPositions/1` y  `currentColumnsToApplyGravity/1`. Si bien estos predicados podrían evitarse pasando parámetros explícitos, consideramos que su uso **facilita la lectura y comprensión del código** al reducir la cantidad de argumentos en cada llamada. Luego de la actualización, se llama al predicado [applyGravity/1](#aplicación-de-gravedad).

### Aplicación de gravedad
La aplicación de gravedad es una parte esencial de la lógica del juego. Funciona como una **gravedad invertida**, en la que los bloques se mueven hacia arriba, lo que puede generar nuevos mergeos y, en consecuencia, **cadenas de colisiones**.
> [!NOTE]  
>  Para favorecer la eficiencia, la gravedad se aplica **solo a las columnas donde se eliminaron bloques**, en lugar de afectar a toda la grilla. Se optó por trabajar a nivel de columnas (y no de posiciones individuales), ya que si varios bloques fueran eliminados de una misma columna, el rendimiento se vería comprometido. Esta mejora de eficiencia puede no ser evidente en grillas pequeñas, pero en grillas con muchas columnas la diferencia es considerable.


Al igual que la mayoría de los métodos utilizados, el predicado `applyGravity/1` —cuyo único parámetro es la lista de efectos causados por la gravedad— se compone de **etapas bien diferenciadas**:

1. **Condición de aplicación de gravedad**:  Se verifica si existen columnas a las que aplicar gravedad. Si no hay ninguna, se devuelve una **lista vacía de efectos**.
2. **Ejecutar gravedad**: Este método aplica la gravedad a la grilla y devuelve una **lista de efectos**. Internamente se divide en las siguientes subetapas:	

	1. **Reorganización de columnas**: Se extraen los bloques con valor numérico de cada columna afectada y se reordenan, moviéndolos hacia la parte superior de la grilla. Esto genera el **efecto inicial** del paso.
	2. **Preparación del siguiente render**: Se inicializan los predicados dinámicos auxiliares:`lastUpdatedPositionsInNextRender/1` y  `columnsToApplyGravityInNextRender/1` . 
Estos predicados podrían evitarse, pero decidimos conservarlos como dinámicos para **reducir la cantidad de argumentos y mejorar la legibilidad** del código. Su función es acumular las posiciones y columnas afectadas por colisiones en el ciclo actual, para luego pasar a ser las "current" en el siguiente paso de gravedad.
	4. **Chequeo de colisiones**:Se chequean las colisiones con [checkCollisions/3](#chequeo-de-colisiones), el cual sera explicado mas adelante.  En resumen, este método aplica todas las colisiones posibles: actualiza la grilla, calcula el **puntaje acumulado**, guarda el **máximo mergeo causado** y devuelve las **posiciones mergeadas**, que luego se usan para animaciones.
	5. **Creacion del efecto en base al puntaje acumulado**
		* Si el **puntaje acumulado** es cero, significa que **no hubo merges**; la lista de efectos solo contiene el efecto inicial.
		* Si el puntaje es **mayor a cero**, se incrementa el combo, se actualizan el `actualMaxMerge` y el `maxGridNumber` si corresponde, y se genera un efecto con los datos actualizados.
> Al igual que en el juego original, si en una aplicación de gravedad se fusionan varios bloques diferentes, **igualmente se considera como un único aumento en el combo**. Esta decisión busca reflejar fielmente el comportamiento del juego base.

3.  **Preparación para el siguiente paso de gravedad**: los valores de los predicados dinámicos `lastUpdatedPositionsInNextRender/1` y `columnsToApplyGravityInNextRender/1` se convierten en los valores de los predicados `currentLastUpdatedPositions/1` y `currentColumnsToApplyGravity/1`, de modo que cuenten con los datos actualizados para la próxima aplicación de gravedad.
4. Se vuelve a ejecutar `applyGravity/1` de forma recursiva para procesar los efectos restantes.
5. Finalmente, se concatenan los efectos generados en el paso actual con los efectos obtenidos en la llamada recursiva, construyendo así la lista completa de efectos producidos por la aplicación de la gravedad.



### Chequeo de colisiones 
### Limpieza de los bloques más pequeños
##### Caso mergeo en posición con más adyacentes
##### Caso mergeo en ultima posición actualizada
##### Caso mergeo en posición actual

