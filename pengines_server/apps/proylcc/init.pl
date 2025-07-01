:- module(init, [ init/2 ]).

/**
 * init(-Grid, -NumOfColumns).
 * 
 * Predicado especificando la grilla inicial, que será mostrada al comienzo del juego, donde
 * Grid es una lista con los números que conforman la grilla, y NumOfColumns es la cantidad de columnas, 
 * determinando las dimensiones de la misma.
 */

init([
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -
], 5).

% Molde incial
/*init([
	4, 2, 8, 64, 32,
	2, -, -, 4, 16,
	-, -, -, -, 2,
	-, -, -, -, 16,
	-, -, -, -, 2,
	-, -, -, -, -,
	-, -, -, -, -
], 5).*/

% Caso eliminacion del más chico en base 3
/*init([
	19683, -, 9, 3, 9,
	6561, -, -, 9, 3,
	2187, -, -, -, -,
	729, -, -, -, -,
	243, -, -, -, -,
	81, -, -, -, -,
	27, -, -, -, -
], 5).*/


% Caso mergeo en cadena
/*init([
	512, 256, 16, 4, 512,
	16, 8, 4, 512,256 ,
	512, 4, 2, 32, 2,
	-, 8, -, 16, 256,
	-, -, -, 32, 16,
	-, -, -, -, 32,
	-, -, -, -, -
], 5).*/

% Caso mergeo en posición con más adyacentes
/*init([
	4, 64, 32, 8, 32,
	64, 8, 2, 4, 8,
	32, -, -, 8, -,
	16, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -
], 5).*/ 

% Caso mergeo en la posición de arriba
/*init([
	-, -, 32, -, -,
	-, -, 16, -, -,
	-, -, 8, -, -,
	-, -, 4, -, -,
	-, -, 2, -, -,
	-, -, -, -, -,
	-, -, -, -, -
], 5).*/ 

% Caso mergeo en última posición actualizada
/*init([
	-, -, 4, 2, -,
	-, -, 2, 4, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -
], 5).*/

%Caso mergeo en posición actual
/*init([
	-, 4, 2, -, 4,
	-, -, 4, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -,
	-, -, -, -, -
], 5). */

% Caso colisiones en paralelo
/*init([
	4, 2, -, 2, 4,
	2, 4, -, 4, 2,
	4, 2, -, 2, 4,
	8, 4, -, 4, 8,
	-, 8, -, 8, -,
	-, -, -, -, -,
	-, -, -, -, -
], 5).*/

% Caso eliminación del más chico
/* init([
	512, -, 8, 2, 4,
	256, -, 2, 4, 2,
	128, -, -, 2, 4,
	64, -, -, -, -,
	32, -, -, -, -,
	16, -, -, -, -,
	8, -, -, -, -
], 5). */

% Caso eliminación del los dos más chicos
/*init([
	512, 16, 8, 2, 4,
	256, 512, 2, 4, 2,
	128, -, 16, 2, 4,
	64, -, -, 8, -,
	32, -, -, -, -,
	16, -, -, -, -,
	8, -, -, -, -
], 5). */ 

% Caso eliminación del más chico en cadena
/* init([
	512, -, 512, 2, 512,
	256, -, 4, 512, 16,
	128, -, 8, -, 8,
	64, -, -, -, -,
	32, -, -, -, -,
	16, -, -, -, -,
	8, -, -, -, -
], 5). */

% Caso fin del juego
/*init([
	512, 4, 2, 4, 16,
	256, 2, 4, 2, 8,
	64, 4, 2, 4, 32,
	128, 2, 4, 2, 4,
	256, 4, 2, 4, 2,
	512, 128, 4, 2, 4,
	256, 512, 128, 512, -
], 5).*/

%Caso para visualizar formateo de numeros
/*init([
	8589934592, 4294967296, 2147483648, 1073741824, 536870912,
	268435456, 134217728, 67018864, 33554432, 16777216,
	8388608, 4194304, 2097152, 1048576, 524288,
	262144, 131072, 65536, 32768, 16384,
	8192, 4096, 2048, 1024, 512,
	256, 128, 64, 32, 16,
	8, 4, 2, -, -
], 5).*/