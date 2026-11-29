import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";

import { cn } from "../lib/utils.ts";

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

test("Tailwind CSS v4 and minimal shadcn/ui foundation are configured without oklch overrides", () => {
  const css = readFileSync(resolve(frontendRoot, "app/globals.css"), "utf8");
  assert.equal(css.includes('@import "tailwindcss";'), true);
  assert.equal(css.includes("oklch("), false);
  assert.equal(css.includes("min-height: 44px"), true);
  assert.equal(css.includes(":focus-visible"), true);

  for (const relativePath of [
    "postcss.config.mjs",
    "components.json",
    "lib/utils.ts",
    "components/ui/button.tsx",
    "components/ui/card.tsx",
    "components/ui/input.tsx",
    "components/ui/label.tsx",
    "components/ui/badge.tsx",
    "components/ui/alert.tsx",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relativePath)),
      true,
      `${relativePath} should exist`,
    );
  }

  assert.equal(cn("px-2 py-1", "px-4"), "py-1 px-4");
});

test("PH-02F user portal routes, Safe-to-Spend placeholder, and admin isolation invariants hold", () => {
  for (const relativePath of [
    "app/(user)/onboarding/page.tsx",
    "app/(user)/onboarding/actions.ts",
    "app/(user)/transactions/page.tsx",
    "app/(user)/transactions/actions.ts",
    "app/(user)/budgets/page.tsx",
    "app/(user)/budgets/actions.ts",
    "app/(user)/tracking/page.tsx",
    "app/(user)/tracking/actions.ts",
    "app/(user)/settings/page.tsx",
    "app/(user)/settings/actions.ts",
    "components/ui/select.tsx",
    "components/ui/textarea.tsx",
    "components/portal/onboarding-form.tsx",
    "components/portal/transaction-workspace.tsx",
    "components/portal/dashboard-charts.tsx",
    "lib/portal/consent.ts",
    "lib/portal/forms.ts",
    "lib/portal/api.ts",
    "lib/portal/actions-core.ts",
    "lib/portal/server.ts",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relativePath)),
      true,
      `${relativePath} should exist`,
    );
  }

  for (const pagePath of [
    "app/(user)/page.tsx",
    "app/(user)/onboarding/page.tsx",
    "app/(user)/transactions/page.tsx",
    "app/(user)/budgets/page.tsx",
    "app/(user)/tracking/page.tsx",
    "app/(user)/settings/page.tsx",
  ]) {
    const source = readFileSync(resolve(frontendRoot, pagePath), "utf8");
    assert.equal(
      source.includes('export const dynamic = "force-dynamic"'),
      true,
      `${pagePath} must opt out of static caching`,
    );
  }

  const dashboard = readFileSync(
    resolve(frontendRoot, "app/(user)/page.tsx"),
    "utf8",
  );
  assert.equal(
    dashboard.includes("Belum tersedia — anggaran fleksibel belum dikonfigurasi"),
    true,
    "Dashboard must render explicit Safe-to-Spend placeholder per P11-D03",
  );
  assert.equal(
    dashboard.includes("Data aktual"),
    true,
    "Dashboard must label actual data explicitly",
  );

  const appShell = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );
  assert.equal(
    appShell.includes('role === "user"'),
    true,
    "User portal navigation in AppShell must be strictly scoped to role === 'user'",
  );
});
