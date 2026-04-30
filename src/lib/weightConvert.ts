/** Weight stored internally in kg. */
export const KG_PER_LB = 0.45359237;

export function kgToDisplay(kg: number, unit: 'kg' | 'lbs'): number {
  if (unit === 'kg') return kg;
  return kg / KG_PER_LB;
}

export function displayToKg(value: number, unit: 'kg' | 'lbs'): number {
  if (unit === 'kg') return value;
  return value * KG_PER_LB;
}

export function formatWeight(kg: number, unit: 'kg' | 'lbs', digits = 1): string {
  const v = kgToDisplay(kg, unit);
  return v.toFixed(digits);
}
