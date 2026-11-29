import Link from "next/link";

import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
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
import { formatRupiah } from "@/lib/format/rupiah";
import { formatPortalError } from "@/lib/portal/api";
import {
  AGE_GROUP_OPTIONS,
  EDUCATION_LEVEL_OPTIONS,
} from "@/lib/portal/consent";
import { requireOnboardingComplete } from "@/lib/portal/server";
import type { Category, Period } from "@/schemas/financial";

import {
  createCategoryAction,
  createPeriodAction,
  deleteCategoryAction,
  deletePeriodAction,
  updateCategoryAction,
  updatePeriodAction,
  updateProfileAction,
} from "./actions";

export const dynamic = "force-dynamic";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

function getParam(
  params: Record<string, string | string[] | undefined>,
  key: string,
): string | undefined {
  const value = params[key];
  return typeof value === "string" ? value : undefined;
}

export default async function SettingsPage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const access = await requireOnboardingComplete();
  if (!access.ready) {
    return (
      <main className="flex flex-col gap-4">
        <h1 className="text-2xl font-bold text-sakuva-dark">Pengaturan</h1>
        <Alert variant="destructive">
          <AlertTitle>Data Belum Dapat Diverifikasi</AlertTitle>
          <AlertDescription>{access.errorMessage}</AlertDescription>
        </Alert>
      </main>
    );
  }

  const resolvedParams = await searchParams;
  const feedbackStatus = getParam(resolvedParams, "status");
  const feedbackCode = getParam(resolvedParams, "code");
  const feedbackMessage = getParam(resolvedParams, "message");

  let periods: Period[] = [];
  let categories: Category[] = [];
  let loadError: string | null = null;

  try {
    [periods, categories] = await Promise.all([
      access.api.listPeriods(),
      access.api.listCategories(),
    ]);
  } catch (error) {
    loadError = formatPortalError(error);
  }

  return (
    <main className="flex flex-col gap-6">
      <div className="flex flex-col gap-1">
        <h1 className="text-2xl font-bold tracking-tight text-sakuva-dark">
          Pengaturan Profil, Periode &amp; Kategori
        </h1>
        <p className="text-sm text-muted-foreground">
          Sesuaikan profil akun, rentang periode uang saku, serta kategori
          pemasukan dan pengeluaran Anda.
        </p>
      </div>

      {feedbackMessage ? (
        <Alert variant={feedbackStatus === "error" ? "destructive" : "info"}>
          <AlertTitle>
            {feedbackStatus === "error" ? "Perlu Perhatian" : "Tersimpan"}
          </AlertTitle>
          <AlertDescription className="flex flex-wrap items-center justify-between gap-3">
            <span>{feedbackMessage}</span>
            {feedbackCode === "GUARDIAN_CONSENT_REQUIRED" ? (
              <Link
                href="/onboarding"
                className="inline-flex min-h-11 items-center rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground no-underline hover:bg-sakuva-dark"
              >
                Lengkapi Persetujuan Wali di Onboarding
              </Link>
            ) : null}
          </AlertDescription>
        </Alert>
      ) : null}

      {loadError ? (
        <Alert variant="destructive">
          <AlertTitle>Gagal Memuat Pengaturan</AlertTitle>
          <AlertDescription>{loadError}</AlertDescription>
        </Alert>
      ) : null}

      <Card>
        <CardHeader>
          <CardTitle>Profil Pengguna</CardTitle>
          <CardDescription>
            Perubahan kelompok usia ke bawah 18 tahun memerlukan persetujuan
            wali secara eksplisit melalui halaman{" "}
            <Link href="/onboarding" className="underline">
              Onboarding
            </Link>{" "}
            terlebih dahulu.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <form
            action={updateProfileAction}
            className="grid gap-4 sm:grid-cols-3"
          >
            <div className="flex flex-col gap-1.5">
              <Label htmlFor="settings-display-name">Nama tampilan</Label>
              <Input
                id="settings-display-name"
                name="display_name"
                defaultValue={access.profile.display_name ?? ""}
                maxLength={120}
                required
              />
            </div>
            <div className="flex flex-col gap-1.5">
              <Label htmlFor="settings-education-level">
                Jenjang pendidikan
              </Label>
              <Select
                id="settings-education-level"
                name="education_level"
                defaultValue={access.profile.education_level ?? "Mahasiswa"}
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
              <Label htmlFor="settings-age-group">Kelompok usia</Label>
              <Select
                id="settings-age-group"
                name="age_group"
                defaultValue={access.profile.age_group ?? "19-20"}
                required
              >
                {AGE_GROUP_OPTIONS.map((option) => (
                  <option key={option.value} value={option.value}>
                    {option.label}
                  </option>
                ))}
              </Select>
            </div>
            <div className="sm:col-span-3">
              <Button type="submit">Simpan Profil</Button>
            </div>
          </form>
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>Periode Keuangan</CardTitle>
          <CardDescription>
            Rentang periode tidak boleh saling tumpang tindih.
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-5">
          <form
            action={createPeriodAction}
            className="grid gap-3 sm:grid-cols-4"
          >
            <div className="flex flex-col gap-1">
              <Label htmlFor="settings-new-period-name">Nama periode</Label>
              <Input
                id="settings-new-period-name"
                name="name"
                placeholder="Contoh: Desember 2026"
                required
              />
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="settings-new-period-start">Mulai</Label>
              <Input
                id="settings-new-period-start"
                name="start_date"
                type="date"
                required
              />
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="settings-new-period-end">Selesai</Label>
              <Input
                id="settings-new-period-end"
                name="end_date"
                type="date"
                required
              />
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="settings-new-period-balance">
                Saldo awal (Rp)
              </Label>
              <Input
                id="settings-new-period-balance"
                name="opening_balance"
                inputMode="numeric"
                defaultValue="0"
                required
              />
            </div>
            <div className="sm:col-span-4">
              <Button type="submit">Tambah Periode</Button>
            </div>
          </form>

          {periods.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Belum ada periode keuangan.
            </p>
          ) : (
            <div className="flex flex-col gap-3">
              {periods.map((period) => (
                <div
                  key={period.id}
                  className="flex flex-col gap-3 rounded-lg border border-border p-4"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="font-semibold text-foreground">
                      {period.name} ({formatRupiah(period.opening_balance)})
                    </span>
                    <Badge variant="secondary">{period.status}</Badge>
                  </div>
                  <form
                    action={updatePeriodAction}
                    className="grid gap-2 sm:grid-cols-5"
                  >
                    <input type="hidden" name="period_id" value={period.id} />
                    <Input
                      name="name"
                      aria-label="Nama periode"
                      defaultValue={period.name}
                      required
                    />
                    <Input
                      name="start_date"
                      aria-label="Tanggal mulai"
                      type="date"
                      defaultValue={period.start_date}
                      required
                    />
                    <Input
                      name="end_date"
                      aria-label="Tanggal selesai"
                      type="date"
                      defaultValue={period.end_date}
                      required
                    />
                    <Input
                      name="opening_balance"
                      aria-label="Saldo awal"
                      inputMode="numeric"
                      defaultValue={String(period.opening_balance)}
                      required
                    />
                    <Select
                      name="status"
                      aria-label="Status periode"
                      defaultValue={period.status}
                    >
                      <option value="ACTIVE">ACTIVE</option>
                      <option value="CLOSED">CLOSED</option>
                      <option value="ARCHIVED">ARCHIVED</option>
                    </Select>
                    <div className="flex flex-wrap gap-2 sm:col-span-5">
                      <Button type="submit" variant="outline" size="sm">
                        Perbarui Periode
                      </Button>
                    </div>
                  </form>
                  <form action={deletePeriodAction}>
                    <input type="hidden" name="period_id" value={period.id} />
                    <Button type="submit" variant="destructive" size="sm">
                      Hapus Periode
                    </Button>
                  </form>
                </div>
              ))}
            </div>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>Kategori Transaksi</CardTitle>
          <CardDescription>
            Tambahkan kategori kustom atau nonaktifkan kategori yang tidak lagi
            dipakai.
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-5">
          <form
            action={createCategoryAction}
            className="grid gap-3 sm:grid-cols-3"
          >
            <div className="flex flex-col gap-1">
              <Label htmlFor="settings-new-category-name">Nama kategori</Label>
              <Input
                id="settings-new-category-name"
                name="name"
                placeholder="Contoh: Buku & Alat Tulis"
                required
              />
            </div>
            <div className="flex flex-col gap-1">
              <Label htmlFor="settings-new-category-type">Jenis</Label>
              <Select
                id="settings-new-category-type"
                name="transaction_type"
                defaultValue="EXPENSE"
              >
                <option value="EXPENSE">Pengeluaran (EXPENSE)</option>
                <option value="INCOME">Pemasukan (INCOME)</option>
              </Select>
            </div>
            <div className="flex items-end">
              <Button type="submit">Tambah Kategori</Button>
            </div>
          </form>

          {categories.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Belum ada kategori terdaftar.
            </p>
          ) : (
            <div className="flex flex-col gap-3">
              {categories.map((category) => (
                <div
                  key={category.id}
                  className="flex flex-col gap-2 rounded-lg border border-border p-3"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="font-medium text-foreground">
                      {category.name}
                    </span>
                    <div className="flex gap-2">
                      <Badge variant="outline">
                        {category.transaction_type}
                      </Badge>
                      <Badge
                        variant={category.is_active ? "secondary" : "accent"}
                      >
                        {category.is_active ? "Aktif" : "Nonaktif"}
                      </Badge>
                    </div>
                  </div>
                  <form
                    action={updateCategoryAction}
                    className="grid gap-2 sm:grid-cols-3"
                  >
                    <input
                      type="hidden"
                      name="category_id"
                      value={category.id}
                    />
                    <Input
                      name="name"
                      aria-label="Nama kategori"
                      defaultValue={category.name}
                      required
                    />
                    <Select
                      name="transaction_type"
                      aria-label="Jenis kategori"
                      defaultValue={category.transaction_type}
                    >
                      <option value="EXPENSE">EXPENSE</option>
                      <option value="INCOME">INCOME</option>
                    </Select>
                    <div className="flex gap-2">
                      <Button type="submit" variant="outline" size="sm">
                        Perbarui
                      </Button>
                    </div>
                  </form>
                  {category.is_active ? (
                    <form action={deleteCategoryAction}>
                      <input
                        type="hidden"
                        name="category_id"
                        value={category.id}
                      />
                      <Button type="submit" variant="destructive" size="sm">
                        Nonaktifkan
                      </Button>
                    </form>
                  ) : null}
                </div>
              ))}
            </div>
          )}
        </CardContent>
      </Card>
    </main>
  );
}
