/**
 * Pauses execution for the given amount of milliseconds.
 */

export const delay = (ms: number): Promise<void> =>
  new Promise(resolve => setTimeout(resolve, ms));
