"use client";

import { useActionState, useState } from "react";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import type { PortalActionResult } from "@/lib/portal/actions-core";
import {
  AGE_GROUP_OPTIONS,
  CONSENT_POLICY_VERSION,
  EDUCATION_LEVEL_OPTIONS,
  UNDER_18_POLICY_VALIDATION_NOTE,
  isUnder18AgeGroup,
} from "@/lib/portal/consent";
import type { Profile } from "@/schemas/financial";

type OnboardingFormProps = {
  initialProfile: Profile | null;
  hasPeriods: boolean;
  consentSatisfied: boolean;
  defaultStartDate: string;
  defaultEndDate: string;
  saveProfileAndConsent: (
    prevState: PortalActionResult | null,
    formData: FormData,
  ) => Promise<PortalActionResult>;
  createInitialPeriod: (
    prevState: PortalActionResult | null,
    formData: FormData,
  ) => Promise<PortalActionResult>;
};

export function OnboardingForm({
  initialProfile,
  hasPeriods,
  consentSatisfied,
  defaultStartDate,
  defaultEndDate,
  saveProfileAndConsent,
  createInitialPeriod,
}: OnboardingFormProps) {
  const [ageGroup, setAgeGroup] = useState<string>(
    initialProfile?.age_group ?? "19-20",
  );
  // Consent checkboxes MUST default to unchecked (no automatic consent).
  const [privacyChecked, setPrivacyChecked] = useState<boolean>(false);
  const [guardianChecked, setGuardianChecked] = useState<boolean>(false);

  const [profileState, profileFormAction, profilePending] = useActionState(
    saveProfileAndConsent,
    null,
  );
  const [periodState, periodFormAction, periodPending] = useActionState(
    createInitialPeriod,
    null,
  );

  const requiresGuardian = isUnder18AgeGroup(ageGroup);
  const effectiveConsentSatisfied =
    consentSatisfied || (profileState !== null && profileState.ok);

  return (
    <div className="flex flex-col gap-6">
      <Card>
        <CardHeader>
          <CardTitle>Langkah 1 — Profil &amp; Persetujuan Privasi</CardTitle>
          <CardDescription>
            Lengkapi profil dasar Anda dan berikan persetujuan secara eksplisit
            sebelum mulai mencatat keuangan di SAKUVA.
          </CardDescription>
        </CardHeader>
        <CardContent>
          {profileState ? (
            <Alert
              variant={profileState.ok ? "info" : "destructive"}
              className="mb-4"
            >
              <AlertTitle>
                {profileState.ok
                  ? "Profil & Persetujuan Tersimpan"
                  : "Perlu Perhatian"}
              </AlertTitle>
              <AlertDescription>
                {profileState.ok ? profileState.message : profileState.error}
              </AlertDescription>
            </Alert>
          ) : null}

          <form action={profileFormAction} className="flex flex-col gap-4">
            <div className="flex flex-col gap-1.5">
              <Label htmlFor="onboarding-display-name">Nama tampilan</Label>
              <Input
                id="onboarding-display-name"
                name="display_name"
                defaultValue={initialProfile?.display_name ?? ""}
                placeholder="Contoh: Dira Pratama"
                maxLength={120}
                required
              />
            </div>

            <div className="grid gap-4 sm:grid-cols-2">
              <div className="flex flex-col gap-1.5">
                <Label htmlFor="onboarding-education-level">
                  Jenjang pendidikan
                </Label>
                <Select
                  id="onboarding-education-level"
                  name="education_level"
                  defaultValue={initialProfile?.education_level ?? "Mahasiswa"}
                  required
                >
                  {EDUCATION_LEVEL_OPTIONS.map((option) => (
                    <option key={option.value} value={option.value}>
                      {option.label}
                    </option>
                  ))}
                </Select>
              </div>

              <div className="flex flex-col gap-1.5">
                <Label htmlFor="onboarding-age-group">Kelompok usia</Label>
                <Select
                  id="onboarding-age-group"
                  name="age_group"
                  value={ageGroup}
                  onChange={(event) => {
                    const nextValue = event.target.value;
                    setAgeGroup(nextValue);
                    if (!isUnder18AgeGroup(nextValue)) {
                      setGuardianChecked(false);
                    }
                  }}
                  required
                >
                  {AGE_GROUP_OPTIONS.map((option) => (
                    <option key={option.value} value={option.value}>
                      {option.label}
                    </option>
                  ))}
                </Select>
              </div>
            </div>

            <div className="flex flex-col gap-3 rounded-xl border border-border bg-muted/40 p-4">
              <p className="text-sm font-semibold text-foreground">
                Persetujuan Wajib (Kebijakan v{CONSENT_POLICY_VERSION})
              </p>

              <label className="flex min-h-11 cursor-pointer items-start gap-3 text-sm leading-relaxed text-foreground">
                <input
                  type="checkbox"
                  name="privacy_notice"
                  value="true"
                  checked={privacyChecked}
                  onChange={(event) => setPrivacyChecked(event.target.checked)}
                  className="mt-1 h-5 w-5 shrink-0 accent-sakuva-forest"
                />
                <span>
                  Saya telah membaca dan menyetujui{" "}
                  <strong>Pemberitahuan Privasi SAKUVA</strong> untuk pencatatan
                  keuangan pribadi saya. Data transaksi hanya digunakan untuk
                  kebutuhan akun saya sendiri.
                </span>
              </label>

              {requiresGuardian ? (
                <div className="flex flex-col gap-3 rounded-lg border border-sakuva-amber bg-sakuva-amber/15 p-3">
                  <p className="text-xs font-medium text-sakuva-dark">
                    {UNDER_18_POLICY_VALIDATION_NOTE}
                  </p>
                  <label className="flex min-h-11 cursor-pointer items-start gap-3 text-sm leading-relaxed text-sakuva-dark">
                    <input
                      type="checkbox"
                      name="guardian_acknowledgement"
                      value="true"
                      checked={guardianChecked}
                      onChange={(event) =>
                        setGuardianChecked(event.target.checked)
                      }
                      className="mt-1 h-5 w-5 shrink-0 accent-sakuva-forest"
                    />
                    <span>
                      <strong>Pengakuan / Persetujuan Wali (Terpisah):</strong>{" "}
                      Orang tua atau wali saya mengetahui dan menyetujui
                      penggunaan SAKUVA untuk pencatatan uang saku pribadi saya.
                    </span>
                  </label>
                </div>
              ) : null}
            </div>

            <div className="flex flex-wrap items-center gap-3">
              <Button type="submit" disabled={profilePending}>
                {profilePending
                  ? "Menyimpan..."
                  : "Simpan Profil & Persetujuan"}
              </Button>
            </div>
          </form>
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>Langkah 2 — Buat Periode Keuangan Pertama</CardTitle>
          <CardDescription>
            {hasPeriods
              ? "Anda sudah memiliki periode keuangan. Anda dapat menambahkan periode baru atau langsung menuju Dashboard."
              : "Tentukan rentang periode uang saku (misalnya bulanan atau mingguan) agar transaksi dan anggaran terorganisasi."}
          </CardDescription>
        </CardHeader>
        <CardContent>
          {!effectiveConsentSatisfied ? (
            <Alert variant="warning">
              <AlertTitle>Selesaikan Langkah 1 Terlebih Dahulu</AlertTitle>
              <AlertDescription>
                Pembuatan periode keuangan baru akan aktif setelah profil dan
                seluruh persetujuan wajib pada Langkah 1 tersimpan.
              </AlertDescription>
            </Alert>
          ) : (
            <>
              {periodState ? (
                <Alert
                  variant={periodState.ok ? "info" : "destructive"}
                  className="mb-4"
                >
                  <AlertTitle>
                    {periodState.ok ? "Periode Tersimpan" : "Belum Berhasil"}
                  </AlertTitle>
                  <AlertDescription>
                    {periodState.ok ? periodState.message : periodState.error}
                  </AlertDescription>
                </Alert>
              ) : null}

              <form action={periodFormAction} className="flex flex-col gap-4">
                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="period-name">Nama periode</Label>
                  <Input
                    id="period-name"
                    name="name"
                    placeholder="Contoh: Uang Saku November 2026"
                    maxLength={120}
                    required
                  />
                </div>

                <div className="grid gap-4 sm:grid-cols-3">
                  <div className="flex flex-col gap-1.5">
                    <Label htmlFor="period-start-date">Tanggal mulai</Label>
                    <Input
                      id="period-start-date"
                      name="start_date"
                      type="date"
                      defaultValue={defaultStartDate}
                      required
                    />
                  </div>
                  <div className="flex flex-col gap-1.5">
                    <Label htmlFor="period-end-date">Tanggal selesai</Label>
                    <Input
                      id="period-end-date"
                      name="end_date"
                      type="date"
                      defaultValue={defaultEndDate}
                      required
                    />
                  </div>
                  <div className="flex flex-col gap-1.5">
                    <Label htmlFor="period-opening-balance">
                      Saldo awal (Rp)
                    </Label>
                    <Input
                      id="period-opening-balance"
                      name="opening_balance"
                      inputMode="numeric"
                      defaultValue="0"
                      placeholder="Contoh: 500000"
                      required
                    />
                  </div>
                </div>

                <div className="flex flex-wrap items-center gap-3">
                  <Button type="submit" disabled={periodPending}>
                    {periodPending
                      ? "Membuat Periode..."
                      : "Buat Periode & Buka Dashboard"}
                  </Button>
                </div>
              </form>
            </>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
