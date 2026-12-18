import assert from "node:assert/strict";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import test from "node:test";

import { cn } from "../lib/utils.ts";

const frontendRoot = resolve(import.meta.dirname, "..");

test("Next.js foundation exposes user, admin, and shell entry points", () => {
  for (const relativePath of [
    "app/layout.tsx",
    "app/page.tsx",
    "app/(user)/layout.tsx",
    "app/(user)/dashboard/page.tsx",
    "app/admin/layout.tsx",
    "app/admin/page.tsx",
    "app/login/page.tsx",
    "app/register/page.tsx",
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
    "app/(user)/dashboard/page.tsx",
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
    resolve(frontendRoot, "app/(user)/dashboard/page.tsx"),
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

function walkSourceFiles(dir) {
  const results = [];
  if (!existsSync(dir)) return results;
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const fullPath = join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkSourceFiles(fullPath));
    } else if (entry.name.endsWith(".ts") || entry.name.endsWith(".tsx")) {
      results.push(fullPath);
    }
  }
  return results;
}

test("PH-03 Stage 2 Ritme Saku routes, user navigation, and server-only FastAPI boundaries hold", () => {
  for (const relativePath of [
    "app/(user)/insights/page.tsx",
    "app/(user)/insights/actions.ts",
    "app/(user)/insights/loading.tsx",
    "components/portal/insights-workspace.tsx",
    "lib/portal/insights-view.ts",
    "lib/portal/insights-loader-core.ts",
    "lib/portal/insights-loader.ts",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relativePath)),
      true,
      `${relativePath} should exist`,
    );
  }

  const insightsLoader = readFileSync(
    resolve(frontendRoot, "lib/portal/insights-loader.ts"),
    "utf8",
  );
  const loaderFirstLine = insightsLoader
    .split(/\r?\n/)
    .map((line) => line.trim())
    .find((line) => line.length > 0);
  assert.equal(
    loaderFirstLine === 'import "server-only";' ||
    loaderFirstLine === "import 'server-only';",
    true,
    "lib/portal/insights-loader.ts must enforce Next.js import 'server-only' isolation",
  );

  const insightsPage = readFileSync(
    resolve(frontendRoot, "app/(user)/insights/page.tsx"),
    "utf8",
  );
  assert.equal(
    insightsPage.includes('export const dynamic = "force-dynamic"'),
    true,
    "app/(user)/insights/page.tsx must opt out of static caching",
  );

  const appShell = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );
  assert.equal(
    appShell.includes('href: "/insights"'),
    true,
    "AppShell must expose /insights inside USER_PORTAL_NAV_ITEMS",
  );

  // Static server-only boundary check: no Client Component may import lib/api/* or reference FASTAPI_BASE_URL
  const clientSourceFiles = [
    ...walkSourceFiles(resolve(frontendRoot, "app")),
    ...walkSourceFiles(resolve(frontendRoot, "components")),
  ];
  for (const filePath of clientSourceFiles) {
    const content = readFileSync(filePath, "utf8");
    const firstNonEmptyLine = content
      .split(/\r?\n/)
      .map((line) => line.trim())
      .find((line) => line.length > 0);
    if (
      firstNonEmptyLine === '"use client";' ||
      firstNonEmptyLine === "'use client';"
    ) {
      for (const forbiddenImport of [
        "lib/api/client",
        "lib/api/server",
        "lib/portal/api",
        "lib/portal/server",
        "lib/portal/insights-loader",
        "lib/portal/insights-loader-core",
        "lib/portal/forecast-loader",
        "lib/portal/forecast-loader-core",
        "lib/portal/guidance-loader",
        "lib/portal/guidance-loader-core",
        "lib/admin/api",
        "lib/admin/server",
        "lib/admin/loaders",
        "lib/admin/loaders-core",
      ]) {
        assert.equal(
          content.includes(forbiddenImport),
          false,
          `Client component ${filePath} must never import server/loader module ${forbiddenImport}`,
        );
      }
      assert.equal(
        content.includes("FASTAPI_BASE_URL"),
        false,
        `Client component ${filePath} must never reference FASTAPI_BASE_URL`,
      );
    }
  }
});

test("PH-04 Stage 2 Prediksi Saku routes, user navigation, admin isolation, and server-only FastAPI boundaries hold", () => {
  for (const relativePath of [
    "app/(user)/forecast/page.tsx",
    "app/(user)/forecast/actions.ts",
    "app/(user)/forecast/loading.tsx",
    "components/portal/forecast-workspace.tsx",
    "lib/portal/forecast-view.ts",
    "lib/portal/forecast-loader-core.ts",
    "lib/portal/forecast-loader.ts",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relativePath)),
      true,
      `${relativePath} should exist`,
    );
  }

  const forecastLoader = readFileSync(
    resolve(frontendRoot, "lib/portal/forecast-loader.ts"),
    "utf8",
  );
  const loaderFirstLine = forecastLoader
    .split(/\r?\n/)
    .map((line) => line.trim())
    .find((line) => line.length > 0);
  assert.equal(
    loaderFirstLine === 'import "server-only";' ||
    loaderFirstLine === "import 'server-only';",
    true,
    "lib/portal/forecast-loader.ts must enforce Next.js import 'server-only' isolation",
  );

  const forecastPage = readFileSync(
    resolve(frontendRoot, "app/(user)/forecast/page.tsx"),
    "utf8",
  );
  assert.equal(
    forecastPage.includes('export const dynamic = "force-dynamic"'),
    true,
    "app/(user)/forecast/page.tsx must opt out of static caching",
  );

  const appShell = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );
  assert.equal(
    appShell.includes('href: "/forecast"'),
    false,
    "Prediksi Saku must be reached contextually from Ritme Saku, not global navigation",
  );

  // Admin portal must remain strictly isolated from user-owned /forecast views
  const adminSourceFiles = walkSourceFiles(resolve(frontendRoot, "app/admin"));
  for (const filePath of adminSourceFiles) {
    const content = readFileSync(filePath, "utf8");
    assert.equal(
      content.includes("/forecast"),
      false,
      `Admin route ${filePath} must never link to or expose user /forecast data`,
    );
  }
});

test("PH-05 Stage 1B F5-01 Panduan Saku routes, user navigation, admin isolation, and server-only FastAPI boundaries hold", () => {
  for (const relativePath of [
    "app/(user)/guidance/page.tsx",
    "app/(user)/guidance/actions.ts",
    "app/(user)/guidance/loading.tsx",
    "components/portal/guidance-workspace.tsx",
    "components/portal/contextual-guidance-strip.tsx",
    "lib/portal/guidance-view.ts",
    "lib/portal/guidance-loader-core.ts",
    "lib/portal/guidance-loader.ts",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relativePath)),
      true,
      `${relativePath} should exist`,
    );
  }

  const guidanceLoader = readFileSync(
    resolve(frontendRoot, "lib/portal/guidance-loader.ts"),
    "utf8",
  );
  const loaderFirstLine = guidanceLoader
    .split(/\r?\n/)
    .map((line) => line.trim())
    .find((line) => line.length > 0);
  assert.equal(
    loaderFirstLine === 'import "server-only";' ||
    loaderFirstLine === "import 'server-only';",
    true,
    "lib/portal/guidance-loader.ts must enforce Next.js import 'server-only' isolation",
  );

  const guidancePage = readFileSync(
    resolve(frontendRoot, "app/(user)/guidance/page.tsx"),
    "utf8",
  );
  assert.equal(
    guidancePage.includes('export const dynamic = "force-dynamic"'),
    true,
    "app/(user)/guidance/page.tsx must opt out of static caching",
  );

  const appShell = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );
  assert.equal(
    appShell.includes('href: "/guidance"'),
    false,
    "Learning Companion must remain contextual and not occupy global navigation",
  );

  const adminSourceFiles = walkSourceFiles(resolve(frontendRoot, "app/admin"));
  for (const filePath of adminSourceFiles) {
    const content = readFileSync(filePath, "utf8");
    assert.equal(
      content.includes('href="/guidance"') || content.includes("/api/v1/learning/contextual"),
      false,
      `Admin route ${filePath} must never link to or expose user /guidance data`,
    );
  }
});

test("PH-05 Admin governance routes (WS-3, WS-4, WS-5, WS-6) and isolation invariants hold", () => {
  for (const relativePath of [
    "app/admin/page.tsx",
    "app/admin/analytics/page.tsx",
    "app/admin/analytics/loading.tsx",
    "app/admin/guidance/page.tsx",
    "app/admin/guidance/actions.ts",
    "app/admin/guidance/loading.tsx",
    "app/admin/audit/page.tsx",
    "app/admin/audit/loading.tsx",
    "app/admin/rules/page.tsx",
    "app/admin/rules/loading.tsx",
    "components/admin/admin-analytics-workspace.tsx",
    "components/admin/admin-guidance-workspace.tsx",
    "components/admin/admin-audit-viewer.tsx",
    "components/admin/admin-rules-viewer.tsx",
    "lib/admin/api.ts",
    "lib/admin/forms.ts",
    "lib/admin/actions-core.ts",
    "lib/admin/admin-view.ts",
    "lib/admin/loaders-core.ts",
    "lib/admin/loaders.ts",
    "lib/admin/server.ts",
    "schemas/admin.ts",
  ]) {
    assert.equal(
      existsSync(resolve(frontendRoot, relativePath)),
      true,
      `${relativePath} should exist`,
    );
  }

  for (const serverOnlyFile of ["lib/admin/loaders.ts", "lib/admin/server.ts"]) {
    const source = readFileSync(resolve(frontendRoot, serverOnlyFile), "utf8");
    const firstLine = source
      .split(/\r?\n/)
      .map((line) => line.trim())
      .find((line) => line.length > 0);
    assert.equal(
      firstLine === 'import "server-only";' || firstLine === "import 'server-only';",
      true,
      `${serverOnlyFile} must enforce Next.js import 'server-only'`,
    );
  }

  for (const adminPage of [
    "app/admin/page.tsx",
    "app/admin/analytics/page.tsx",
    "app/admin/guidance/page.tsx",
    "app/admin/audit/page.tsx",
    "app/admin/rules/page.tsx",
  ]) {
    const source = readFileSync(resolve(frontendRoot, adminPage), "utf8");
    assert.equal(
      source.includes('export const dynamic = "force-dynamic"'),
      true,
      `${adminPage} must opt out of static caching`,
    );
  }

  // AppShell separates user nav and admin nav cleanly
  const appShell = readFileSync(
    resolve(frontendRoot, "components/app-shell.tsx"),
    "utf8",
  );
  for (const href of [
    "/admin",
    "/admin/analytics",
    "/admin/guidance",
    "/admin/rules",
    "/admin/audit",
  ]) {
    assert.equal(
      appShell.includes(`href: "${href}"`),
      true,
      `AppShell ADMIN_PORTAL_NAV_ITEMS must include ${href}`,
    );
  }
  const userNavBlock = appShell.slice(
    appShell.indexOf("USER_PORTAL_NAV_ITEMS"),
    appShell.indexOf("ADMIN_PORTAL_NAV_ITEMS"),
  );
  assert.equal(
    userNavBlock.includes("/admin"),
    false,
    "USER_PORTAL_NAV_ITEMS must never leak admin routes",
  );

  // Quiz features must remain absent across all frontend sources (M-06)
  const allFrontendSources = [
    ...walkSourceFiles(resolve(frontendRoot, "app")),
    ...walkSourceFiles(resolve(frontendRoot, "components")),
    ...walkSourceFiles(resolve(frontendRoot, "lib")),
    ...walkSourceFiles(resolve(frontendRoot, "schemas")),
  ];
  for (const filePath of allFrontendSources) {
    const content = readFileSync(filePath, "utf8");
    assert.equal(
      content.includes("quiz_attempts") || content.includes("submit_quiz_lesson"),
      false,
      `Quiz feature must not appear in ${filePath}`,
    );
  }

  // Admin API client implements WS-5 PATCH and WS-6 GET analytics endpoints
  const adminApiSrc = readFileSync(
    resolve(frontendRoot, "lib/admin/api.ts"),
    "utf8",
  );
  assert.equal(
    adminApiSrc.includes("/api/v1/admin/behavior-rules/") &&
    adminApiSrc.includes("client.patch("),
    true,
    "lib/admin/api.ts must implement WS-5 PATCH behavior-rule mutations under approved P5-D06",
  );
  assert.equal(
    adminApiSrc.includes("/api/v1/admin/dashboard/overview") &&
    adminApiSrc.includes("/api/v1/admin/dashboard/learning"),
    true,
    "lib/admin/api.ts must implement WS-6 admin aggregate analytics endpoints",
  );
  assert.equal(
    existsSync(resolve(frontendRoot, "app/admin/rules/actions.ts")),
    true,
    "WS-5 Admin Rule Editor Server Action must exist",
  );
});

test("User and Admin route groups provide graceful error boundaries and layout fault guards", () => {
  for (const relativePath of [
    "app/(user)/error.tsx",
    "app/admin/error.tsx",
  ]) {
    const fullPath = resolve(frontendRoot, relativePath);
    assert.equal(existsSync(fullPath), true, `${relativePath} should exist`);
    const source = readFileSync(fullPath, "utf8");
    assert.equal(source.includes('role="alert"'), true, `${relativePath} should declare role="alert"`);
    assert.equal(source.includes("reset"), true, `${relativePath} should provide retry reset action`);
  }

  const adminLayout = readFileSync(resolve(frontendRoot, "app/admin/layout.tsx"), "utf8");
  assert.equal(adminLayout.includes("catch"), true, "app/admin/layout.tsx must catch non-auth errors gracefully");

  const userLayout = readFileSync(resolve(frontendRoot, "app/(user)/layout.tsx"), "utf8");
  assert.equal(userLayout.includes("catch"), true, "app/(user)/layout.tsx must catch non-auth errors gracefully");
});
