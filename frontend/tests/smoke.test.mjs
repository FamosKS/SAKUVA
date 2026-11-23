import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";

const frontendRoot = resolve(import.meta.dirname, "..");

test("Next.js foundation exposes user, admin, and shell entry points", () => {
  for (const relativePath of [
    "app/layout.tsx",
    "app/(user)/layout.tsx",
    "app/(user)/page.tsx",
    "app/admin/layout.tsx",
    "app/admin/page.tsx",
    "app/login/page.tsx",
    "components/app-shell.tsx",
    "components/auth-shell.tsx",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relativePath)),
      true,
      `${relativePath} should exist`,
    );
  }
});

test("globals.css uses locked SAKUVA brand HEX tokens", () => {
  const css = readFileSync(resolve(frontendRoot, "app/globals.css"), "utf8");
  for (const token of ["#143D35", "#64D8A3", "#F2B95E", "#172B27"]) {
    assert.equal(css.includes(token), true, `globals.css must include ${token}`);
  }
});

test("logout controls live in app-shell.tsx and not in auth-shell.tsx", () => {
  const appShell = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );
  const authShell = readFileSync(
    resolve(frontendRoot, "components/auth-shell.tsx"),
    "utf8",
  );

  assert.equal(appShell.includes("logout"), true);
  assert.equal(authShell.includes("logout"), false);
});
