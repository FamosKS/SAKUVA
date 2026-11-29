export type FormatRupiahOptions = {
  showPlus?: boolean;
};

export type ParseRupiahOptions = {
  allowZero?: boolean;
  allowNegative?: boolean;
};

function groupThousands(digits: string): string {
  return digits.replace(/\B(?=(\d{3})+(?!\d))/g, ".");
}

export function formatRupiah(
  amount: number,
  options: FormatRupiahOptions = {},
): string {
  if (!Number.isSafeInteger(amount)) {
    throw new RangeError("Rupiah amount must be a safe integer.");
  }

  const absFormatted = groupThousands(String(Math.abs(amount)));
  if (amount < 0) {
    return `-Rp${absFormatted}`;
  }
  if (amount > 0 && options.showPlus) {
    return `+Rp${absFormatted}`;
  }
  return `Rp${absFormatted}`;
}

export function parseRupiahInput(
  raw: string,
  options: ParseRupiahOptions = {},
): number | null {
  const trimmed = raw.trim();
  if (!trimmed) {
    return null;
  }

  let working = trimmed;
  let negative = false;

  if (working.startsWith("-")) {
    negative = true;
    working = working.slice(1).trim();
  }

  if (/^rp\b/i.test(working) || /^rp(?=[-0-9])/i.test(working)) {
    working = working.slice(2).trim();
    if (working.startsWith("-")) {
      if (negative) {
        return null;
      }
      negative = true;
      working = working.slice(1).trim();
    }
  }

  if (!working) {
    return null;
  }

  const validPlainDigits = /^\d+$/.test(working);
  const validGroupedDigits = /^\d{1,3}(\.\d{3})+$/.test(working);
  if (!validPlainDigits && !validGroupedDigits) {
    return null;
  }

  const normalizedDigits = working.replace(/\./g, "");
  const parsed = Number(normalizedDigits);
  if (!Number.isSafeInteger(parsed)) {
    return null;
  }

  const signed = negative && parsed !== 0 ? -parsed : parsed;
  if (signed < 0 && !options.allowNegative) {
    return null;
  }
  if (signed === 0 && !options.allowZero) {
    return null;
  }

  return signed;
}
