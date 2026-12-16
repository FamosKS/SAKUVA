import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import test from "node:test";

import { SAKUVA_TEAM_MEMBERS, SAKUVA_TEAM_PAGE } from "../lib/team.ts";

const frontendRoot = resolve(import.meta.dirname, "..");
const repoRoot = resolve(frontendRoot, "..");

test("TEAM-01: /tim-pengembang page exists, stays public, and renders verified team members with academic icons", () => {
  const pagePath = resolve(frontendRoot, "app/tim-pengembang/page.tsx");
  assert.equal(existsSync(pagePath), true, "app/tim-pengembang/page.tsx must exist");

  const pageSrc = readFileSync(pagePath, "utf8");
  assert.equal(pageSrc.includes("requireUser"), false, "Team page must stay publicly accessible without auth guard");
  assert.equal(pageSrc.includes("SAKUVA_TEAM_MEMBERS"), true);
  assert.equal(pageSrc.includes("GraduationCap"), true, "Must use consistent academic icon");
  assert.equal(pageSrc.includes("TeamBackButton"), true, "Must provide back navigation");
  assert.equal(pageSrc.includes("<img"), false, "Must not invent profile photos");

  assert.equal(SAKUVA_TEAM_PAGE.title, "Tim Pengembang");
  assert.equal(SAKUVA_TEAM_MEMBERS.length, 2);

  assert.deepEqual(SAKUVA_TEAM_MEMBERS[0], {
    fullName: "Famos Kinlyvent Sarumaha",
    nim: "24343034",
    studyProgram: "Informatika",
    role: "Pengembang",
    contribution:
      "Bertanggung jawab atas proses pengembangan SAKUVA secara menyeluruh, mulai dari perencanaan, perancangan UI/UX, implementasi aplikasi web dan Android, pengembangan backend dan database, integrasi sistem, hingga pengujian, debugging, dan penyempurnaan produk.",
  });

  assert.deepEqual(SAKUVA_TEAM_MEMBERS[1], {
    fullName: "Muhammad Zahran",
    nim: "24343077",
    studyProgram: "Informatika",
    role: "Pengembang",
    contribution:
      "Berkontribusi dalam proses pengembangan SAKUVA melalui diskusi kebutuhan sistem, pemberian masukan terhadap fitur dan pengalaman pengguna, serta dukungan dalam evaluasi dan pengujian aplikasi. Turut membantu memastikan solusi yang dikembangkan sesuai dengan tujuan dan kebutuhan pengguna.",
  });
});

test("TEAM-02: /tim-pengembang supports back navigation fallbacks and responsive two-column grid", () => {
  const pageSrc = readFileSync(
    resolve(frontendRoot, "app/tim-pengembang/page.tsx"),
    "utf8",
  );
  const backBtnSrc = readFileSync(
    resolve(frontendRoot, "components/team/team-back-button.tsx"),
    "utf8",
  );

  assert.equal(pageSrc.includes("md:grid-cols-2"), true, "Must render responsive grid on wider viewports");
  assert.equal(pageSrc.includes('fromParam === "settings"'), true);
  assert.equal(pageSrc.includes('"/settings"'), true);
  assert.equal(backBtnSrc.includes("router.back()"), true);
  assert.equal(backBtnSrc.includes("router.push(fallbackHref)"), true);
});

test("TEAM-03: Landing page and Settings page provide accessible entry points to /tim-pengembang", () => {
  const landingSrc = readFileSync(resolve(frontendRoot, "app/page.tsx"), "utf8");
  const settingsSrc = readFileSync(
    resolve(frontendRoot, "app/(user)/settings/page.tsx"),
    "utf8",
  );

  assert.equal(landingSrc.includes('href="/tim-pengembang"'), true);
  assert.equal(settingsSrc.includes('href="/tim-pengembang?from=settings"'), true);
});

test("TEAM-04: Flutter team_data.dart matches Web SAKUVA_TEAM_MEMBERS verbatim", () => {
  const dartSrc = readFileSync(
    resolve(repoRoot, "lib/features/team/team_data.dart"),
    "utf8",
  );

  for (const member of SAKUVA_TEAM_MEMBERS) {
    assert.equal(dartSrc.includes(member.fullName), true, `Missing ${member.fullName} in Dart`);
    assert.equal(dartSrc.includes(member.nim), true, `Missing ${member.nim} in Dart`);
    assert.equal(dartSrc.includes(member.studyProgram), true, `Missing ${member.studyProgram} in Dart`);
    assert.equal(dartSrc.includes(member.role), true, `Missing ${member.role} in Dart`);
    assert.equal(dartSrc.includes(member.contribution), true, `Contribution mismatch for ${member.fullName}`);
  }
});
