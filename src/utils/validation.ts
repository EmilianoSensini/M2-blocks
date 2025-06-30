/**
 * Validates if a number is a valid base (between 2 and 10).
 */

const MIN_VALID_BASE = 3;
const MAX_VALID_BASE = 10;

export const isValidBase = (value: number): boolean =>
  value >= MIN_VALID_BASE && value <= MAX_VALID_BASE;
