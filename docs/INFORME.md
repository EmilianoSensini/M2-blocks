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
* `currentGrid`: Es la grilla actual, y es accedida y actulaizada a lo largo de todo el codigo.
* `gridNumColumns`: Es la cantidad de columnas de la grilla. Se inicializa en el predicado `init/2` y mantiene un valor constante durante la ejecución. De esta forma evitamos pasarlo como parámetro en todos los métodos.
* `gridLength`: Representa el tamaño de la grilla (cantidad total de celdas). Se inicializa al pasar la grilla en `init/2`, y luego se mantiene constante. Tener este valor almacenado como predicado dinámico nos permite evitar calcularlo repetidamente, mejorando así la eficiencia.
* `maxGridNumber`: Corresponde al número del bloque más grande presente en la grilla. Se actualiza durante el juego conforme se generan merges.
Todos estos predicados se inicializan en un método `initGame/2` dentro del archivo proylcc. Además de estos, hay otros predicados dinámicos que se utilizan en niveles más bajos de programación, los cuales se detallarán en sus secciones correspondientes cuando sea necesario.
> [!NOTE]  
>  * La programacion del juego **no esta atada a base dos**, esta generalizada a cualquier base. Es posible ver esto en el modo alternativo que presentamos.
>  
> * El código es **adaptable a cualquier tamaño de grilla y cantidad de columnas**, siempre y cuando sean consistentes (es decir, la longitud de la grilla debe ser múltiplo de la cantidad de columnas).

> [!WARNING]  
> Si estás testeando casos de grillas en una base específica, es necesario que el modo corresponda con esa base.

## Lógica de gereración de bloque para lanzar

Primero se detallará la lógica utilizada para la creación de bloques aleatorios que son lanzados en el juego, para realizar esto es importante tener en cuenta la base en la que se esta jugando. Para ello, es fundamental considerar la base sobre la que se está jugando; a partir de este momento, la base del juego se simbolizará con la letra **b**.

El metodo principal es `randomBlock/1`, el cual en base al numero mas grande de la grilla generara un numero random.
* Si la grilla está vacía, es decir, al comienzo del juego, el número generado será siempre $b^1$ (por defecto 2 si la base es 2).
*  De lo contrario, se obtiene el número máximo actual (`maxGridNumber`), y en base a ese valor, se calcula un rango permitido para generar un nuevo bloque aleatorio, y se genera un número aleatorio que es una potencia de la base dentro de ese rango.

Para determinar los límites superior e inferior del rango desde el cual se puede generar un número aleatorio, se procede de la siguiente manera: Conociendo la base del juego (que permanece constante a lo largo de todo el juego y se accede a través de un predicado dinámico), se extrae el exponente, y con ese exponente se puede establecer el rango de generación. Esto se lleva a cabo según la siguiente tabla.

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
