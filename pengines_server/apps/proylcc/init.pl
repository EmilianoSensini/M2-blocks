:- module(init, [ init/2 ]).

/**
 * init(-Grid, -NumOfColumns).
 * 
 * Predicado especificando la grilla inicial, que será mostrada al comienzo del juego, donde
 * Grid es una lista con los números que conforman la grilla, y NumOfColumns es la cantidad de columnas, 
 * determinando las dimensiones de la misma.
 */

init([
	-,-,32,2,32,
	-,-,2,-,8,
	-,-,-,-,-,
	-,-,-,-,-,
	-,-,-,-,-,
	-,-,-,-,-,
	-,-,-,-,-
], 5).

/**
 * Test Grids (tableros de prueba):
 * 
 * Caso 1:
 * [
 *  8, 4, -, 2, 4,
 *  4, -, -, 4, 2,
 *  -, -, -, 2, 4,
 *  -, -, -, 4, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -
 * ]
 *
 * Caso 2:
 * [
 *  8, -, 4, -, -,
 *  -, -, 8, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -
 * ]
 *
 * Caso 3 (igual al init):
 * [
 *  -, -, 4, 2, -,
 *  -, -, 2, 4, -,
 *  -, -, 4, 2, -,
 *  -, -, 2, 4, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -
 * ]
 *
 * Caso 4:
 * [
 *  -, -, 32, 2, 32,
 *  -, -, 2, -, 8,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -
 * ]
 *
 * Caso 5:
 * [
 *  -, -, 64, 256, 128,
 *  -, -, 2, -, 2,
 *  -, -, 8, -, 8,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -,
 *  -, -, -, -, -
 * ]
 *
 * Estos grids sirven como entradas de prueba para verificar la lógica del juego,
 * por ejemplo en colisiones, fusiones de bloques, generación de nuevos bloques,
 * o gravedad.
 */