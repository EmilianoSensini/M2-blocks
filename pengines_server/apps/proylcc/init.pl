:- module(init, [ init/2 ]).

/**
 * init(-Grid, -NumOfColumns).
 * 
 * Predicado especificando la grilla inicial, que será mostrada al comienzo del juego, donde
 * Grid es una lista con los números que conforman la grilla, y NumOfColumns es la cantidad de columnas, 
 * determinando las dimensiones de la misma.
 */

init([
	2,-,512,8,2,
	4,-,256,-,8,
	2,-,128,-,-,
	4,-,64,-,-,
	-,-,32,-,-,
	-,-,16,-,-,
	-,-,-,-,-
], 5).

/* [
	-,-,4,2,-,
	-,-,2,4,-,
	-,-,4,2,-,
	-,-,2,4,-,
	-,-,4,2,-,
	-,-,-,-,-,
	-,-,-,-,-
] */