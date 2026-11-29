import assert from "node:assert/strict";
import test from "node:test";

import { formatRupiah, parseRupiahInput } from "../lib/format/rupiah.ts";

test("formatRupiah formats zero, positive, and negative integer Rupiah values", () => {
  assert.equal(formatRupiah(0), "Rp0");
  assert.equal(formatRupiah(500), "Rp500");
  assert.equal(formatRupiah(15000), "Rp15.000");
  assert.equal(formatRupiah(1365000), "Rp1.365.000");
  assert.equal(formatRupiah(-50000), "-Rp50.000");
  assert.equal(formatRupiah(15000, { showPlus: true }), "+Rp15.000");
  assert.equal(formatRupiah(0, { showPlus: true }), "Rp0");
});

test("formatRupiah rejects floating-point and non-finite numbers", () => {
  assert.throws(() => formatRupiah(12.5), RangeError);
  assert.throws(() => formatRupiah(Number.NaN), RangeError);
  assert.throws(() => formatRupiah(Number.POSITIVE_INFINITY), RangeError);
  assert.throws(() => formatRupiah(Number.MAX_SAFE_INTEGER + 1), RangeError);
});

test("parseRupiahInput parses valid Indonesian Rupiah strings to safe integers", () => {
  assert.equal(parseRupiahInput("15000"), 15000);
  assert.equal(parseRupiahInput("15.000"), 15000);
  assert.equal(parseRupiahInput("Rp15.000"), 15000);
  assert.equal(parseRupiahInput("Rp 1.365.000"), 1365000);
  assert.equal(parseRupiahInput("  rp 250.000 "), 250000);
  assert.equal(parseRupiahInput("0", { allowZero: true }), 0);
  assert.equal(
    parseRupiahInput("-Rp 50.000", { allowNegative: true }),
    -50000,
  );
  assert.equal(
    parseRupiahInput("Rp -50.000", { allowNegative: true }),
    -50000,
  );
});

test("parseRupiahInput rejects zero/negative by default, decimals, invalid grouping, and junk", () => {
  assert.equal(parseRupiahInput(""), null);
  assert.equal(parseRupiahInput("   "), null);
  assert.equal(parseRupiahInput("0"), null);
  assert.equal(parseRupiahInput("-15000"), null);
  assert.equal(parseRupiahInput("15.5"), null);
  assert.equal(parseRupiahInput("15000,50"), null);
  assert.equal(parseRupiahInput("15..000"), null);
  assert.equal(parseRupiahInput("1.23"), null);
  assert.equal(parseRupiahInput("15k"), null);
  assert.equal(parseRupiahInput("abc"), null);
  assert.equal(parseRupiahInput("99999999999999999999"), null);
});
