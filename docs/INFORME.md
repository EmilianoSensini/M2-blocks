
# Informe de la Resolución del Proyecto
*M2 Blocks - Lógica para Cs. de la Computación - 2025*

---
**Comisión 22**:
- Paul, Agustin
- Sensini Serier, Emiliano
- Castro Lopez, Thomas
---

## Consideraciones generales del proyecto

Nuestro proyecto utiliza una serie de **predicados dinámicos**, los cuales consideramos útiles a lo largo del desarrollo. Algunos se emplean para reducir la cantidad de parámetros entre predicados, y otros para favorecer la eficiencia del programa.
Algunos predicados dinámicos usados:
* `currentGrid/1`: Es la grilla actual, y es accedida y actualizada lo largo de todo el codigo.
* `gridNumColumns/1`: Es la cantidad de columnas de la grilla. Se inicializa en el predicado `init/2` y mantiene un valor constante durante la ejecución. De esta forma evitamos pasarlo como parámetro en todos los predicados.
* `gridLength/1`: Representa el tamaño de la grilla (cantidad total de celdas). Se inicializa al pasar la grilla en `init/2`, y luego se mantiene constante. Tener este valor almacenado como predicado dinámico nos permite evitar calcularlo repetidamente, mejorando así la eficiencia.
* `maxGridNumber/1`: Corresponde al número del bloque más grande presente en la grilla. Se actualiza durante el juego conforme se generan merges.
Todos estos predicados se inicializan en un método `initGame/2` dentro del archivo proylcc.

Además de estos, hay otros predicados dinámicos que se utilizan en niveles más bajos de programación, los cuales se detallarán en sus secciones correspondientes cuando sea necesario.
> [!IMPORTANT]
>  * La programacion del juego **no esta atada a base dos**, esta generalizada a cualquier base. Es posible ver esto en el modo alternativo que presentamos.
>  
> * La lógica del juego es **ajustable a cualquier tamaño de cuadrícula y número de columnas**, siempre que sean coherentes (es decir, la longitud de la cuadrícula debe ser un múltiplo de la cantidad de columnas). Sin embargo, el _frontend_ no está diseñado para cualquier tamaño, y en algunos casos la visualización se verá afectada.

> [!WARNING]  
> Si estás testeando casos de grillas en una base específica, es necesario que el modo corresponda con esa base.

---
## Estructura de efecto
El concepto de "efecto" es fundamental para comprender el flujo de desarrollo del proyecto. El método principal `shoot/3`, dado un bloque y una columna, no solo actualiza el estado lógico del juego, sino que también devuelve una lista de "efectos". Pero, ¿qué es exactamente un efecto y cómo está conformado?

Un efecto es una instantánea que encapsula los componentes del juego necesarios para que el _frontend_ pueda mostrar la evolución del estado del juego en un ciclo. Una lista secuencial de estos estados puede interpretarse como una animación, permitiendo al cliente visualizar los cambios progresivos dentro del juego tras cada acción.
Un efecto se define con siete parámetros, de los cuales los primeros cuatro se utilizan principalmente para la lógica del juego y los últimos tres son cruciales para la realización de las animaciones en el _frontend_. La estructura del término `effect` es la siguiente:
`effect(Grid, Payload, Combo, ActualMaxMerge, CurrentColumnsToApplyGravity, CurrentColumnPosition, MergedPositions)`
* **Grid**: Este parámetro es una lista que representa el estado actual de la grilla. Su longitud corresponde a la cantidad total de celdas en la grilla, y las posiciones vacías están representadas por el átomo `'-'`. Es el componente principal para renderizar el tablero de juego.
*  **Payload** Este término, con la estructura `[newBlock(Number)]`, se utiliza para el cálculo de puntaje. `Number` representa el valor acumulado del bloque o bloques fusionados, que es utilizado para añadir puntos al marcador del jugador.
* **Combo**: Utilizado como un acumulador, `Combo` representa el valor del combo actual logrado en el último disparo. Este valor es accesible para ser mostrado por pantalla, indicando la racha del jugador.
*  **ActualMaxMerge** : Similar al `Combo`, este parámetro mantiene el valor del bloque más grande que se haya fusionado en el último disparo. Es crucial para mostrar avisos al jugador sobre la obtención de nuevos bloques desbloqueados.
* **CurrentColumnsToApplyGravity**:Una lista de índices de las columnas a las que se debe aplicar la gravedad en el siguiente paso de la animación. Esto permite al *_frontend_* saber qué columnas necesitan una simulación de caída de bloques, optimizando las animaciones.
* **CurrentColumnPosition**:indica la **posición específica en la grilla donde se produjo el evento inicial o más relevante** del ciclo actual. Típicamente, es la celda donde el bloque recién lanzado aterrizó, o la posición principal donde se inició una serie de fusiones.
* **MergedPositions**: Este parámetro es una **lista de todas las posiciones en la grilla que han sido directa y significativamente alteradas** por la acción actual, especialmente tras una fusión.
---
## Lógica de generación de bloque para lanzar

> [!NOTE]
> Es fundamental tener en cuenta la base en la que se esta jugando, a partir de ahora, la base del juego se denotará como **b**.

El metodo principal es `randomBlock/1`, el cual en base al número mas grande de la grilla generara un número random.
* Si la grilla está vacía, es decir, al comienzo del juego, el número generado será siempre $b^1$ (por defecto 2 si la base es 2).
*  De lo contrario, se obtiene el número máximo actual (`maxGridNumber`), y en base a ese valor, se calcula un rango permitido para generar un nuevo bloque aleatorio, y se genera un número aleatorio que es una potencia de la base dentro de ese rango.

Para determinar los límites superior e inferior del rango desde el cual se puede generar un número aleatorio, se procede de la siguiente manera: conociendo la base del juego (que permanece constante a lo largo de todo el juego y se accede a través de un predicado dinámico `gameBaseNumber/1`), se extrae el exponente, y con ese exponente se puede establecer el rango de generación. Esto se lleva a cabo según la siguiente tabla.

### Tabla de reglas de generación y eliminación 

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

---

## Lógica de disparo de bloque

Una vez que el jugador tiene un bloque y selecciona una columna para lanzarlo, se inicia una secuencia de etapas que definen el comportamiento del disparo. A continuación, se detallan las distintas fases que atraviesa este proceso:
	
1. **Reseteo del combo actual y el maximo merge logrado en el disparo**: El combo actual y el máximo merge logrado durante el disparo se reinician a 0. Estos atributos están implementados como predicados dinámicos, con el nombre de `currentCombo/1` y `actualMaxMerge/1`. Como ambos se actualizan durante la ejecución del disparo, es fundamental reiniciar su estado al comienzo de cada nuevo lanzamiento.

2. **Insertar bloque en columna**: En esta etapa se evalúa si el bloque puede ser insertado en la columna indicada. Se realiza mediante un predicado auxiliar que contempla tres casos posibles:

	* **La columna tiene espacio libre:** el bloque se inserta correctamente y se devuelve el efecto correspondiente a la inserción.
	* **La columna está llena**, pero **el bloque lanzado coincide con el último bloque de la columna:** en este caso, ambos bloques se mergean. El resultado de la fusión reemplaza al último bloque de la columna. Además, se actualizan el `currentCombo` y el `actualMaxMerge`, y se devuelve el efecto correspondiente.
	* **La columna está llena** y **el bloque no coincide con el último bloque:** el predicado auxiliar falla, lo cual es correcto, ya que el disparo no es válido en esa columna.

Una vez insertado el bloque, se analiza la posición resultante y se determinan las posibles fusiones en cadena provocadas por el disparo. Esta etapa se lleva a cabo mediante un predicado separado, que devuelve una lista de efectos asociados a cada uno de los mergeos efectuados.

> [!NOTE]
> Se explicará esta lógica en profundidad más adelante. [Ir a proceso de mergeo](#proceso-de-mergeo)

3.  **Remover el mas chico de ser necesario** Esta es la etapa final del disparo. Luego de que se hayan ejecutado todos los mergeos provocados por el lanzamiento, se llama a un método auxiliar que, en base al valor del `actualMaxMerge`, elimina el o los bloques más pequeños si es necesario.

> [!NOTE]
> Al igual que el paso anterior, este mecanismo se detalla en una sección posterior del informe. [Ir a limpieza de los bloques más pequeños](#limpieza-de-bloques-retirados)

---

### Proceso de mergeo

El mergeo es una parte fundamental del juego, y lograr que se comporte de manera correcta y fiel a la lógica original no fue una tarea sencilla. Analizar **dónde mergear** y **con qué bloques hacerlo** requirió un diseño preciso para poder emular fielmente el comportamiento del juego original a la perfección.

El predicado encargado del mergeo se divide en **fases con responsabilidades bien separadas**, que en conjunto se encargan de llevar a cabo la operación completa:

1. **Encontrar oportunidad de mergeo**: Este método cumple una tarea primordial: determinar **dónde** debe ocurrir el mergeo y **qué bloques** deben participar. El sistema de prioridades que sigue este análisis es interesante, ya que **no se limita a los bloques adyacentes del bloque insertado**, sino que también considera los **adyacentes de esos adyacentes**.
> [!IMPORTANT]  
>  **Prioridad por cantidad de bloques iguales**:  
**Siempre** tiene prioridad la posición que cuente con **mayor cantidad de bloques adyacentes con el mismo valor, esto es, siempre tiene prioridad la posición con mayor cantidad posible de merges o fusiones**.   
[Ver ejemplo](#caso-mergeo-en-posición-con-más-adyacentes).

Cuando existen **varias posiciones con la misma cantidad máxima de bloques vecinos iguales**, se guardan en una lista como las mejores opciones, y se aplica el siguiente orden de prioridad:
	
  * **La posicion de arriba**: Si la posición ubicada encima del bloque insertado se encuentra entre las mejores opciones, entonces tiene la **máxima prioridad**, y el mergeo debe realizarse ahí.
	[Ver ejemplo](#caso-mergeo-en-la-posición-de-arriba)
		
  * **La última posición actualizada:** Si no se cumple el caso anterior, se prioriza la **última posición que fue actualizada** en caso de que integre la lista de mejores opciones.
	[Ver ejemplo](#caso-mergeo-en-última-posición-actualizada)
		
  * **La posición originalmente analizada (por defecto):** Si ninguna de las condiciones anteriores se cumple, el mergeo se realiza en la **posición del bloque insertado**.
	[Ver ejemplo](#caso-mergeo-en-posición-actual)

2. **Verificar si hay posiciones para mergear**: En esta fase se analizan las posiciones obtenidas en el paso anterior:
	* **Si no hay posiciones para mergear**, el proceso finaliza y se devuelve una **lista vacía de efectos**.
	* **Si hay bloques para mergear**, se continúa con los pasos siguientes.

3. **Ejecutar merge**: Con la posición destino del mergeo y las posiciones involucradas, se procede a realizar el merge como tal. El proceso de mergeo consiste en los siguiente:
	1. **Cálculo de puntos**: Se calcula el puntaje teniendo en cuenta el valor del bloque a mergear, la cantidad de bloques mergeados y la base en la que se esta jugando
	2. **Limplieza de posiciones a mergear**: Se eliminan de la grilla las posiciones que van a ser fusionadas.
	3. **Inserción del bloque**: Se inserta el nuevo bloque en la **posición seleccionada para el mergeo**.
	4. **Actualización de combo y merge máximo**: Se incerementa el combo y se acutliza el merge maximo actual y el maximo número de la grilla si el bloque resultante del mergeo es mayor que los valores que se tenían anteriormente.
4. **Aplicar Gravedad despues del mergeo**: Finalmente, se aplica la gravedad para reorganizar los bloques.  
A partir de las posiciones que fueron mergeadas, se extraen las **columnas afectadas** (sin repeticiones), y se actualizan los predicados dinámicos auxiliares `currentLastUpdatedPositions/1` y `currentColumnsToApplyGravity/1`. Si bien estos predicados podrían evitarse pasando parámetros explícitos, consideramos que su uso **facilita la lectura y comprensión del código** al reducir la cantidad de argumentos en cada llamada. Luego de la actualización, se llama al predicado [applyGravity/1](#aplicación-de-gravedad).

---

### Aplicación de gravedad
La aplicación de gravedad es una parte esencial de la lógica del juego. Funciona como una **gravedad invertida**, en la que los bloques se mueven hacia arriba, lo que puede generar nuevos mergeos y, en consecuencia, **cadenas de colisiones**. [Ver ejemplo](#caso-mergeo-en-cadena) 
> [!NOTE]  
>  Para favorecer la eficiencia, la gravedad se aplica **solo a las columnas donde se eliminaron bloques**, en lugar de afectar a toda la grilla. Se optó por trabajar a nivel de columnas (y no de posiciones individuales), ya que si varios bloques fueran eliminados de una misma columna, el rendimiento se vería comprometido. Esta mejora de eficiencia puede no ser evidente en grillas pequeñas, pero en grillas con muchas columnas la diferencia es considerable.

Al igual que la mayoría de los métodos utilizados, el predicado `applyGravity/1` —cuyo único parámetro es la lista de efectos causados por la gravedad— se compone de **etapas bien diferenciadas**:

1. **Condición de aplicación de gravedad**: Se verifica si existen columnas a las que aplicar gravedad. Si no hay ninguna, se devuelve una **lista vacía de efectos**.
2. **Ejecutar gravedad**: Este método aplica la gravedad a la grilla y devuelve una **lista de efectos**. Internamente se divide en las siguientes subetapas:	

	1. **Reorganización de columnas**: Se extraen los bloques con valor numérico de cada columna afectada y se reordenan, moviéndolos hacia la parte superior de la grilla. Esto genera el **efecto inicial** del paso.
	2. **Preparación del siguiente render**: Se inicializan los predicados dinámicos auxiliares:`lastUpdatedPositionsInNextRender/1` y  `columnsToApplyGravityInNextRender/1` . 
	Estos predicados podrían evitarse, pero decidimos conservarlos como dinámicos para **reducir la cantidad de argumentos y mejorar la legibilidad** del código. Su función es acumular las posiciones y columnas afectadas por colisiones en el ciclo actual, para luego pasar a ser las "current" en el siguiente paso de gravedad.
	3. **Chequeo de colisiones**: Se chequean las colisiones con [checkCollisions/3](#chequeo-de-colisiones), el cual sera explicado mas adelante. En resumen, este método aplica todas las colisiones posibles en las columnas pasadas por parámetro: actualiza la grilla, calcula el **puntaje acumulado**, guarda el **máximo mergeo causado** y devuelve las **posiciones mergeadas**, que luego se usan para animaciones.
	4. **Creacion del efecto en base al puntaje acumulado**
		* Si el **puntaje acumulado** es cero, significa que **no hubo merges**; la lista de efectos solo contiene el efecto inicial.
		* Si el puntaje es **mayor a cero**, se incrementa el combo, se actualizan el `actualMaxMerge` y el `maxGridNumber` si corresponde, y se genera un efecto con los datos actualizados.
			A partir de la verificación de colisiones **se genera un efecto único**, lo que indica que pudieron suceder fusiones en varios bloques y en diferentes columnas, las cuales se llevaron a cabo de manera paralela. [Ver ejemplo](#caso-colisiones-en-paralelo)

> [!IMPORTANT]
> Al igual que en el juego original, si en una efecto se fusionarion varios bloques diferentes, **igualmente se considera como un único aumento en el combo**. Esta decisión busca reflejar fielmente el comportamiento del juego base.

3.  **Preparación para el siguiente paso de gravedad**: los valores de los predicados dinámicos `lastUpdatedPositionsInNextRender/1` y `columnsToApplyGravityInNextRender/1` se convierten en los valores de los predicados `currentLastUpdatedPositions/1` y `currentColumnsToApplyGravity/1`, de modo que cuenten con los datos actualizados para la próxima aplicación de gravedad.
4. Se vuelve a ejecutar `applyGravity/1` de forma recursiva para procesar los efectos restantes.
5. Finalmente, se concatenan los efectos generados en el paso actual con los efectos obtenidos en la llamada recursiva, construyendo así la lista completa de efectos producidos por la aplicación de la gravedad.

---

#### Chequeo de colisiones 
El chequeo de colisiones se realiza de manera individual por columna. Para cada columna se recorren sus bloques verticalmente y se determina el **máximo merge** (es decir, la mayor cantidad de bloques que se fusionaron en una sola operación) y el **puntaje total** obtenido. Al final, se calcula la suma de todos los puntajes de las columnas procesadas, y el valor más alto de merge entre ellas. 

Este procesamiento por columna se realiza de forma recursiva, bloque por bloque, con distintos casos posibles según la situación del bloque actual:

1. **Posición fuera de la grilla**: Este es el caso base de corte del predicado recursivo. Ocurre cuando el índice de la posición supera el tamaño de la grilla. En este caso, no se realiza ninguna acción adicional y se retorna lo acumulado hasta el momento.
2.  **Bloque ya visitado**: Si el bloque actual ya fue procesado previamente (es decir, ya se encuentra en la lista de `lastUpdatedPositionsInNextRender`), se lo ignora y se avanza a la siguiente posición en la columna.
3.  **Bloque sin procesar**: Si el bloque contiene un número (es decir, no es un espacio vacío), se realiza el siguiente procedimiento:
	1. Se procesa el bloque en la posición, es decir que:
		* Marca el bloque como visitado agregándolo a la lista de lastUpdatedPositions.
		* Calcula la posición de mergeo y las posiciones que pueden mergearse junto al bloque actual (ver sección [Proceso de mergeo](#proceso-de-mergeo)).
		* Realiza el merge y retorna el valor del merge y los puntos ganados. Si no hay bloques para fusionar, ambos valores son cero.
	2. Luego se continúa recursivamente con el siguiente bloque en la misma columna.
	3. Se acumulan los puntos del bloque actual con los del resto de la columna.
	4. El máximo merge de la columna se define como el mayor entre el merge del bloque actual y el del resto de bloques.
4.  **Final de columna**: Si se encuentra un carácter `'-'` (espacio vacío), la posición es válida pero no contiene un bloque. En este caso, no hace falta más procesamiento porque implica que ya terminamos de recorrer la columna; entonces se llama al metodo de manera recursiva con una posición fuera de la grilla, lo que provoca que en esa invocación se presente el caso 1.

---

## **Limpieza de bloques retirados**
Este procedimiento se ejecuta en la **etapa final del disparo**, cuando ya se han producido todas las colisiones y fusiones posibles, y no queda nada más por mergear. En este punto, se evalúa si corresponde **eliminar bloques pequeños** en función del valor máximo alcanzado durante el disparo. [Ver ejemplo](#caso-eliminación-del-más-chico)

Recibe los efectos acumulados hasta el momento y retorna los efectos finales luego del posible removimiento del bloque más chico.

> [!NOTE]  
>  No siempre se elimina el bloque más pequeño posible. La eliminación depende del **máximo merge alcanzado en el disparo**, valor que se guarda dinámicamente mediante el predicado `actualMaxMerge/1`. Para que se elimine un bloque más chico, es necesario que este número sea igual al máximo número de la grilla, lo que indica que es un candidato para haber sido un nuevo número desbloqueado en el disparo.

El proceso sigue la lógica definida por la [tabla de reglas de generación y eliminación](#tabla-de-reglas-de-generación-y-eliminación),que determina qué bloque (y todos los menores a él) debe ser eliminado para mantener la coherencia con el crecimiento de la grilla. Por [ejemplo](#caso-eliminación-de-los-dos-más-chicos), podemos tener el 512 como el número máximo de la grilla, y al disparar podemos desbloquear el 1024, 2048 o el 4096, dependiendo de cuántos 512 hayamos combinado. Si se desbloquea el 2048, no solo debería eliminarse el 4, sino también el 2. Esto previene inconsistencias visuales o lógicas.

El proceso detallado es el siguiente:
1. Se obtiene el valor máximo (`actualMaxMerge`) logrado durante el disparo.
2. Se compara este valor con el **máximo número actual en la grilla**: 
	* Si **no son iguales**, significa que no se desbloqueó ningún número nuevo, por lo tanto **ya se han eliminado los bloques pequeños previamente**. En ese caso, el procedimiento se corta y devuelve los efectos sin cambios.
	* Si **son iguales**, existe la posibilidad de que se haya desbloqueado un nuevo número, por lo que se continúa con el proceso.
3. Según ese valor hay dos posibilidades:
	* **No corresponde eliminar ningún bloque**, en cuyo caso el procedimiento termina y se devuelve una lista vacía de efectos.
	*  **Sí corresponde eliminar uno o más bloques pequeños**, por lo que se continúa con la limpieza.
4. Se obtienen todas las posiciones de la grilla que contienen números **menores o iguales** al bloque determinado por la tabla como eliminable.
	* Si no hay posiciones a limpiar (porque ya se eliminaron antes o no están presentes), se corta la ejecución y se devuelve una lista vacía de efectos.
	* Si hay posiciones a limpiar, se eliminan, se aplica gravedad en las columnas afectadas y se registran todos los efectos generados (limpieza, caída, nuevas colisiones).
5. Se realiza una **llamada recursiva al mismo procedimiento**, en caso de que la eliminación genere nuevas fusiones que habiliten otro valor máximo, lo que puede requerir eliminar otro bloque menor.  
Ver el [caso de eliminación del más chico en cadena](#caso-eliminación-del-más-chico-en-cadena). 
6. **Concatenar los efectos generados** en este procedimiento con los efectos previos del disparo, formando la lista final de efectos.

>  [!NOTE] 
>  💡**Optimización:**  
Para realizar la concatenación, se utiliza una versión personalizada de `append/3`. El predicado estándar `append/3` recorre toda la primera lista, lo que implica una complejidad **O(n)**.  
Sin embargo, en este caso, sabemos que **la segunda lista puede estar vacía frecuentemente**, y en esos casos no es necesario hacer la concatenación completa: basta con devolver la primera lista.  
Por eso se utiliza `appendIfNotEmpty/3`, que solo concatena si la segunda lista no está vacía, logrando una complejidad **O(1)** en los casos más comunes.

---

## **Booster  _Hint jugada_**
>  [!NOTE] 
>  * Para utilizar el **booster hint jugada**, primero se debe presionar el botón **Enable next plays visualizer**. Luego, se puede hacer click en cualquier columna para visualizar el resultado potencial de disparar un bloque en ella. Este procedimiento se puede repetir todas las veces que se desee. Para desactivarlo, simplemente se debe presionar el botón **Disable next plays visualizer**, tras lo cual el usuario puede continuar jugando normalmente.

> [!IMPORTANT]  
> 💡Optimización: Una vez cliqueado el botón Enable next plays visualizer, las jugadas posibles de cada columna se calculan una sola vez, y luego cada click simplemente decide qué jugada mostrar y cuál ocultar, sin volver a computar en cada interacción, lo que incrementa notablemente la eficiencia. Además, si el botón se desactiva o reactiva sin que cambie el estado del juego, las consultas ya realizadas se reutilizan gracias al sistema de cacheo local, evitando repeticiones innecesarias, reduciendo el tráfico y permitiendo que el usuario acceda varias veces a la misma información sin costo computacional adicional.
 
La implementación del **booster hint jugada** es, en términos generales, sencilla: consiste en simular el disparo del bloque en cada columna, registrar el combo resultante y el valor máximo de merge alcanzado, y luego restaurar el estado del juego como si nada hubiese pasado.

Pero... ¿cómo se vuelve al estado anterior al disparo?  
Como nuestro juego utiliza una gran cantidad de **predicados dinámicos**, decidimos aprovechar esta característica para **guardar el estado del juego** antes del disparo, y luego **restaurarlo**.

**Funcionamiento del método principal: `hintShoot/2`**
Este predicado recibe un bloque y retorna una lista de pares `ComboInColumn-MaxMergeInColumn`, uno por cada columna de la grilla. El procedimiento es el siguiente:
Para cada columna de la grilla:
1. **Guardar el estado actual de los predicados dinámicos**: Se llama a un predicado auxiliar con la lista de todos los nombres de predicados dinámicos que queremos preservar. Este predicado intenta consultar el valor de cada uno. Si el predicado está inicializado (es decir, tiene un valor), la consulta tiene éxito y se guarda un par `PredicateName-Value` en la lista `Context`. Si la consulta falla, el predicado no está inicializado y simplemente se ignora.
2. **Simular el disparo en la columna correspondiente**: Se dispara el bloque y se analiza la lista de efectos generados por dicha acción. A partir del último efecto, se extraen los valores de combo y máximo merge alcanzados.  
Si el disparo no se puede realizar (por ejemplo, si la columna está llena), se devuelve por convención el par `0-0`.
3. **Restaurar el estado original del juego**: Utilizando la lista `Context` obtenida en el paso 1, se realiza la restauración de todos los predicados dinámicos:
	* Primero, se hace un `retractall/1` de **todos los predicados dinámicos**. Esto es crucial porque puede haber predicados que no estaban inicializados al inicio, pero que fueron creados durante el disparo. Si no se eliminan, podrían quedar "valores basura" que afecten futuros disparos.
	* Luego, se recorre la lista `Context`, y por cada par `PredicateName-Value` se invoca un método específico que realiza un `asserta/1`, restaurando su valor original.
>  [!NOTE] 
> Inicialmente, se implementó una versión más concisa de este mecanismo utilizando los predicados `=../2` (para construir llamadas dinámicamente) y `call/1`, lo que permitía reducir drásticamente la cantidad de líneas de código. Esta versión generaba automáticamente las llamadas a los predicados dinámicos, sin necesidad de definir un caso específico para cada uno.  
>Sin embargo, esta solución fue descartada debido a **restricciones del entorno sandbox de pengines**, donde el uso de llamadas dinámicas con `call/1` y términos construidos en tiempo de ejecución **no está permitido por razones de seguridad**.  
>Por este motivo, se optó por una versión más extensa pero segura, con cláusulas explícitas para cada predicado dinámico involucrado.

---

## **Booster  _Bloque siguiente_**

El juego mantiene en todo momento dos bloques aleatorios: uno que se utiliza para disparar (`shootBlock`) y otro que se presenta como el *bloque siguiente* (`nextRandomBlock`). Esta lógica anticipada permite una transición fluida entre jugadas y le da al jugador una pista visual sobre lo que se viene, si decide revelarlo haciendo uso del booster.

La sección inferior de la pantalla contiene una representación visual de estos bloques, con la posibilidad de alternar la visibilidad del bloque siguiente mediante un botón (+/−). Este detalle mejora la experiencia de usuario al brindar cierto grado de planificación sin sobrecargar la interfaz.
> [!IMPORTANT]
>  El juego original opta por activar este potenciador luego de desbloquear un nuevo bloque mayor en la grilla, manteniéndolo activo durante un tiempo considerable. Nosotros decidimos **omitir dicha implementación**, ya que consideramos que dificultaría en exceso los casos de prueba. En su lugar, optamos por mantenerlo siempre activo, con la posibilidad de ocultarlo manualmente. En caso de que fuera necesario implementar el comportamiento original, se eliminaría el botón (+/-) y la funcionalidad de mostrar u ocultar se gestionaría de forma automática.
### Mecánica de actualización

Cada vez que el jugador dispara un bloque, ocurre la siguiente secuencia:

1. El bloque que estaba almacenado como *siguiente random block* se convierte en el nuevo `shootBlock`.
2. Se solicita un nuevo bloque aleatorio al backend para reemplazar al siguiente.
3. Se actualiza el estado del tablero según el resultado de la jugada (colisiones, merges, eliminaciones, etc.).

>  [!NOTE]  
> La consulta al backend que obtiene el nuevo *bloque siguiente* (`randomBlock/1`) se realiza **después** de aplicar los efectos del disparo, lo que garantiza que esté basado en un estado actualizado del tablero.

### Caso especial: conflicto de bloques

Puede ocurrir una situación especial relacionada con el orden en que se solicitan los bloques aleatorios.  

Cuando se dispara un bloque (`shootBlock`), este acciona una serie de efectos visuales en el tablero.  

Al mismo tiempo, se realiza un intercambio: el bloque que hasta ese momento era el `nextRandomBlock` pasa a ocupar el rol de `shootBlock`, y se solicita un nuevo bloque para convertirse en el nuevo `nextRandomBlock`.  

Sin embargo, este `nextRandomBlock` nuevo `shootBlock` —que se obtuvo **antes de disparar**— puede coincidir con un bloque que acaba de ser eliminado como consecuencia del disparo. Esto genera una inconsistencia visual y lógica: el bloque que se muestra como el siguiente en dispararse estaría, en realidad, representando un bloque que ya no existe en el tablero.  

> [!IMPORTANT]  
> Para evitar esta inconsistencia, se realiza una verificación tras el disparo.  
> Si el `nextRandomBlock` coincide con un bloque eliminado, se intercambia por el nuevo bloque recién generado y se solicita inmediatamente **otro bloque aleatorio adicional** para completar el ciclo.  
> Este nuevo bloque nunca representará un valor inválido, ya que se genera después de que el tablero ha sido actualizado por completo con los efectos del disparo.  

Este mecanismo garantiza que los bloques que se muestran como próximos siempre estén en sincronía con el estado real del tablero, evitando errores causados por adelantar información sobre un entorno que aún no fue modificado.

---

## **Formateo de números**

El formateo convierte números grandes en una representación compacta con sufijos, facilitando su lectura.

| Rango de Valor                         | Sufijo | `formatCompactNumber`                | `formatScore`                      |
|--------------------------------------|--------|------------------------------------|----------------------------------|
| Menor a 10,000                       | —      | Número completo (sin cambios)       | Número completo (sin cambios)     |
| 10,000 a menos de 1,000,000          | k      | Valor / 1,000, sin decimales        | Valor / 1,000, con 1 decimal      |
| 1,000,000 a menos de 1,000,000,000   | M      | Valor / 1,000,000, 0 o 1 decimal    | Valor / 1,000,000, con 2 decimales|
| 1,000,000,000 a menos de 1T           | B      | Valor / 1,000,000,000, 0 o 1 decimal| Valor / 1,000,000,000, con 3 decimales |
| 1,000,000,000,000 a menos de 1Q        | T      | Valor / 1,000,000,000,000, 0 o 1 decimal | Valor / 1,000,000,000,000, con 3 decimales |
| 1,000,000,000,000,000 a menos de 1E    | Q      | Valor / 1,000,000,000,000,000, 0 o 1 decimal | Valor / 1,000,000,000,000,000, con 3 decimales |
| 1,000,000,000,000,000,000 y más        | e      | Valor / 1,000,000,000,000,000,000, con 2 decimales | Valor / 1,000,000,000,000,000,000, con 4 decimales |

> [!NOTE]  
> En `formatCompactNumber`, los decimales `.0` son eliminados para mostrar solo los significativos.  
> En `formatScore`, se mantiene la precisión decimal para un detalle mayor en el puntaje.

Esta tabla resume cómo se formatean los números para que sean compactos, legibles y consistentes en la interfaz del juego.

![Ejemplo de formateo de numeros](/docs/images/number_formatting.png)
---

## **Avisos de combo y nuevo bloque máximo logrado**

El juego cuenta con un sistema visual de notificaciones que indica al jugador si logró un combo destacado o alcanzó un nuevo bloque máximo en el tablero.

Estos avisos se presentan de forma animada y temporal en pantalla, utilizando la librería `framer-motion` para lograr transiciones suaves, modernas y no intrusivas. Los avisos aparecen durante 2.5 segundos y luego desaparecen automáticamente, proporcionando feedback visual sin interrumpir la jugabilidad.

La detección de un nuevo combo o bloque máximo ocurre durante la aplicación de los efectos luego de un disparo, controlados por el `AnimationService`, que se encarga de aplicar cambios al estado del juego de forma progresiva. A partir de estos efectos, se calcula el combo alcanzado y se determina si el nuevo bloque supera al mayor bloque obtenido hasta el momento. Si este último supera cierta magnitud (a partir de la potencia 10 en la base actual), se despliega también un aviso adicional de eliminación significativa.

> [!NOTE]  
> Esta funcionalidad mejora la experiencia del jugador al reforzar los logros dentro de una partida, sin requerir interacción adicional por parte del usuario.

---

## **Aspectos destacados del frontend**

A continuación se detallan los elementos más relevantes del desarrollo del frontend del juego:

### **Modos de juego disponibles**

Desde el menú principal, el jugador puede seleccionar entre:

- **Modo original**: basado en la potencia de 2.
- **Modo alternativo**: permite elegir cualquier base entre 3 y 10 (inclusive), estableciendo una variedad de reglas sin romper la mecánica general del juego. Este rango de valores fue definido de manera azarosa, podría ser **cualquier** base.

---

### **Sonido con control de volumen**

El juego cuenta con música de fondo regulable y la posibilidad de mutear el audio. Este control se encuentra disponible desde el menú de pausa, ya que la música solo se reproduce si se está jugando al juego.

---

### **Menú de pausa funcional**

Permite al jugador pausar la partida en curso, reanudarla más tarde o reiniciarla completamente. El reinicio lleva al menú principal, permitiendo elegir nuevamente el modo de juego.

---

### **Uso de Tailwind CSS**

> [!IMPORTANT]  
> Se utilizó Tailwind CSS por su enfoque basado en clases utilitarias, que facilita un desarrollo más ágil y consistente, permitiendo aplicar estilos directamente desde el JSX sin necesidad de archivos CSS separados.

Esto redujo considerablemente la cantidad de código redundante y aceleró la iteración visual de los componentes.

---

### **Uso de `framer-motion` para animaciones**

> [!NOTE]  
> `framer-motion` proporciona una forma elegante, fluida y declarativa de aplicar animaciones en React, lo que mejoró sustancialmente la estética del juego.

Se empleó para las animaciones de entrada/salida de modales, bloques en movimiento, efectos de fusión y eliminación.

---

### **Colores cíclicos para bloques**

Para evitar la repetición de colores entre bloques iguales que estén cerca visualmente, se definió una gama de colores superior a la cantidad máxima de valores posibles en el tablero. Esto mejora la claridad visual y previene confusión en partidas avanzadas.

---

### **Manejo de estado complejo con `useReducer`**

> [!NOTE]  
> Se optó por `useReducer` en lugar de `useState` para manejar el estado general del juego debido a la complejidad e interdependencia de sus distintas propiedades.

Esto permite un manejo más estructurado, predecible y escalable del estado del juego.

---

### **Contexto global con `useContext`**

La base seleccionada del juego es accedida por múltiples componentes. Para evitar prop-drilling y mejorar la organización, se utilizó `useContext` y así mantener un estado global limpio y accesible.

---

### **Modales modernos y dinámicos con animación**

Se diseñaron modales (como el menú de pausa o los avisos de eliminación) con un diseño moderno, animaciones de entrada/salida suaves y una estructura reutilizable, empleando `motion` y diseño responsivo.

---

### **Animaciones de disparo, fusión y caída**

Para lograr una experiencia visual atractiva y coherente, el sistema de animaciones fue diseñado siguiendo una arquitectura basada en servicios, centralizada en una clase llamada `AnimationService`. Esta clase coordina la progresión de efectos recibidos desde el backend (como fusiones o eliminaciones) y los aplica uno a uno de forma secuencial con `delays`, permitiendo que el jugador perciba claramente cada paso de la evolución del tablero.

> [!NOTE]  
> Esta separación entre lógica de estado y lógica visual permite mantener un código limpio y modular, donde el flujo de la animación está desacoplado de los componentes visuales.

---

#### **Control de efectos con `AnimationService`**

El método `animateEffect` de esta clase se encarga de:

- Aplicar los cambios del backend al grid actual (`SET_GRID`) paso a paso.
- Disparar actualizaciones de puntaje (`INCREMENT_SCORE`).
- Detectar y mostrar combos o nuevos bloques máximos con avisos temporales.
- Coordinar los efectos visuales correspondientes mediante flags como `movedUpColumns`, `mergedPositions` y `shotPosition`, que luego son utilizados para determinar qué celdas deben animarse.

Cada efecto se pausa 375 ms antes de pasar al siguiente. Esto permite observar de manera clara y animada cada bloque que sube, cae o se fusiona antes de continuar con el siguiente estado del juego.

> [!IMPORTANT]  
> Se guarda una copia del `grid` previo (`lastGrid`) manualmente en una variable local dentro del ciclo, en lugar de depender de `getState().grid`, para evitar inconsistencias por los renders asincrónicos de React. Esto asegura que las comparaciones entre estados (como en la animación de caída) se hagan correctamente en el orden real de ejecución.

Además, el sistema detecta cuándo el `shootMaxNumber` supera el mayor bloque logrado anteriormente. A partir del exponente alcanzado (calculado con logaritmos en la base actual), se activa un aviso visual personalizado mostrando qué bloque fue eliminado como consecuencia del nuevo merge.

---

#### **Identificación de celdas animadas**

La animación de bloques que suben o caen se controla a través del helper `calculateAnimatedIndices`, que compara el `currentGrid` con el `previousGrid`:

- Se filtran las columnas que subieron (`movedUpColumns`), excepto la del disparo.
- En cada columna afectada, se detectan nuevas apariciones de bloques en celdas que previamente estaban vacías.
- A partir de ahí, se marca toda la columna desde esa fila hacia abajo como animada.

Este set de índices se utiliza para decidir qué bloques deben tener clases especiales como `animate-slide-up`, simulando una animación de caída.

---

#### **Clases de animación por tipo de efecto**

A cada bloque se le asigna una clase según su rol en el ciclo de animación actual:

| Rol del bloque         | Clase CSS aplicada         | Efecto visual                       |
|------------------------|----------------------------|-------------------------------------|
| Bloque disparado       | `animate-shot-up`          | Movimiento hacia arriba             |
| Bloque caído           | `animate-slide-up`         | Desplazamiento suave desde arriba   |
| Bloque fusionado       | `animate-pop`              | Expansión y desaparición temporal   |

Estas clases se combinan de forma condicional en `getAnimationClass`, y permiten aplicar múltiples efectos sobre un mismo bloque si corresponde.

---

> [!NOTE]  
> Las animaciones no solo cumplen una función estética, sino también informativa. Cada movimiento refuerza visualmente la lógica interna del juego, ayudando al jugador a comprender mejor las consecuencias de sus acciones.

> [!TIP]  
> El uso de `framer-motion` en los modales y popups complementa estas animaciones con transiciones suaves para elementos que aparecen o desaparecen, como los avisos de combo o el bloque eliminado.

---

### Responsividad y jugabilidad en dispositivos móviles, tablets y laptops

La aplicación ahora cuenta con un diseño completamente responsive, logrado principalmente mediante Tailwind CSS. El juego puede ser disfrutado cómodamente desde cualquier dispositivo, ya sea desktop, tablet o móvil. 

Se optimizó especialmente la barra de navegación para dispositivos móviles, ajustando el orden, tamaño y espaciamiento de los botones de pausa, puntaje y visualizador de próximas jugadas, garantizando una experiencia clara, moderna y sin solapamientos.

Esta mejora amplía el alcance de la aplicación, permitiendo que los usuarios jueguen desde cualquier lugar y con cualquier tipo de pantalla sin perder funcionalidad ni estética.


![Muestra responsive desing](/docs/images/responsive_design.gif)

---

### Adversidades enfrentadas

Durante el desarrollo del juego nos encontramos con varios desafíos significativos que requirieron tiempo y dedicación para superar:

- **Dificultad en entender el sistema de fusiones del juego:**  
  Este fue un reto principal que nos tomó aproximadamente un mes descifrar. Cada vez que pensábamos haber encontrado una regla o patrón para las fusiones, aparecía un caso de test que desmentía esa hipótesis. El sistema de fusiones implementado en la versión actual es el resultado de un arduo trabajo de testing y comparación con el comportamiento del juego original. Esto último también fue complicado, ya que en ocasiones pasábamos horas esperando poder reproducir un tablero específico para analizar cómo reaccionaba el juego original en esa situación.

- **Limitaciones de la sandbox de Pengines:**  
  La sandbox no soportaba adecuadamente el uso de llamadas (`calls`) para guardar y restaurar predicados dinámicos, lo cual impactó directamente en la implementación del booster de hint para la siguiente jugada. Esto nos obligó a buscar alternativas y soluciones creativas para lograr que esta funcionalidad pudiera estar disponible y funcionar correctamente en la aplicación.

Estos obstáculos fortalecieron el proyecto y contribuyeron a que la solución final sea robusta y fiel a la experiencia original.

---

## **Fin de juego**
El fin del juego ocurre cuando la grilla está completamente llena y **no es posible disparar ningún bloque**. Para verificar esta condición, se implementó el predicado `isGridFull/1`, que recibe como argumento el bloque que se desea lanzar y realiza la siguiente lógica:

1. **Se extrae la última fila de la grilla.**
2. Se analiza el contenido de esa fila bajo los siguientes criterios:
  * **Si hay al menos una celda vacía** (es decir, si se encuentra el carácter `'-'`), entonces **la grilla no está llena** y el predicado **falla**.
  * **Si toda la fila está ocupada**, pero **existe al menos un número igual al bloque que se quiere lanzar**, todavía es posible hacer un disparo (por combinación), por lo tanto, la consulta también **falla**. 
  * El predicado **solo tiene éxito** si:
	  * **Toda la última fila está ocupada**, **y**
	  * **Ninguna celda contiene un valor igual al bloque a lanzar.**
En ese caso, significa que **no hay espacio ni posibilidad de combinación**, por lo que el juego debe finalizar. [Ver ejemplo](#caso-fin-del-juego)

Una vez finalizado el juego, se muestra una pantalla con un botón cuya funcionalidad es reiniciar la grilla y el puntaje a su estado inicial.

---

### **Casos de prueba significativos**

### **Modo alternativo**
![Ejemplo modo alternativo 1](/docs/images/custom_base_mode_1.gif)

![Ejemplo modo alternativo 2](/docs/images/custom_base_mode_2.gif)

### Caso mergeo en cadena
![Caso mergeo en cadena](/docs/images/chain_merges_shoot.gif)
##### Caso mergeo en posición con más adyacentes
![Caso mergeo en posición con más adyacentes](/docs/images/merge_at_block_with_most_neighbors.gif)
##### Caso mergeo en la posición de arriba
![Caso mergeo en la posición de arriba](/docs/images/merge_on_upper_position.gif)

Como se puede observar en este caso, la fusión de los bloques mantiene preferencia por la posición de arriba, que sobre la última actualizada, es decir, la más reciente mergeada.

##### Caso mergeo en última posición actualizada
![Caso mergeo en última posición actualizada](/docs/images/merge_at_last_updated_positions.gif)

Como se puede observar en este caso, la fusión de los dos ochos no ocurre en la posición en la que se disparo, sino que se lleva a cabo en la última posición actualizada, es decir, la más reciente mergeada.

##### Caso mergeo en posición actual
![Caso mergeo en posición actual](/docs/images/merge_at_insert_position.gif)
##### Caso colisiones en paralelo
![Caso colisiones en paralelo](/docs/images/parallel_collisions_merge.gif)
##### Caso eliminación del más chico
![Caso eliminación del más chico](/docs/images/smallest_removal.gif)
##### Caso eliminación del los dos más chicos
![Caso eliminación del los dos más chicos](/docs/images/two_smallest_removal.gif)
##### Caso eliminación del más chico en cadena
![Caso eliminación del más chico en cadena](/docs/images/chain_smallest_removal.gif)

##### Caso fin del juego
![Caso fin del juego](/docs/images/end_game.gif)
