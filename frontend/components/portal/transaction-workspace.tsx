"use client";

import { useActionState, useState } from "react";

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
import { Textarea } from "@/components/ui/textarea";
import { formatRupiah } from "@/lib/format/rupiah";
import type { PortalActionResult } from "@/lib/portal/actions-core";
import type { Category, Period, Template } from "@/schemas/financial";

type TransactionWorkspaceProps = {
  periods: Period[];
  categories: Category[];
  templates: Template[];
  suggestions: Template[];
  defaultPeriodId: string;
  todayIso: string;
  createExpenseAction: (
    prevState: PortalActionResult | null,
    formData: FormData,
  ) => Promise<PortalActionResult>;
  createIncomeAction: (
    prevState: PortalActionResult | null,
    formData: FormData,
  ) => Promise<PortalActionResult>;
};

export function TransactionWorkspace({
  periods,
  categories,
  templates,
  suggestions,
  defaultPeriodId,
  todayIso,
  createExpenseAction,
  createIncomeAction,
}: TransactionWorkspaceProps) {
  const expenseCategories = categories.filter(
    (item) => item.is_active && item.transaction_type === "EXPENSE",
  );
  const incomeCategories = categories.filter(
    (item) => item.is_active && item.transaction_type === "INCOME",
  );

  // Expense form state supports confirmed-only template prefill (never auto-saves).
  const [expensePeriodId, setExpensePeriodId] = useState(defaultPeriodId);
  const [expenseCategoryId, setExpenseCategoryId] = useState(
    expenseCategories[0]?.id ?? "",
  );
  const [expenseAmount, setExpenseAmount] = useState("");
  const [expenseDate, setExpenseDate] = useState(todayIso);
  const [expenseDescription, setExpenseDescription] = useState("");
  const [selectedTemplateId, setSelectedTemplateId] = useState("");
  const [selectedTemplateName, setSelectedTemplateName] = useState<
    string | null
  >(null);

  const [expenseState, expenseFormAction, expensePending] = useActionState(
    createExpenseAction,
    null,
  );
  const [prevExpenseState, setPrevExpenseState] = useState(expenseState);
  if (expenseState !== prevExpenseState) {
    setPrevExpenseState(expenseState);
    if (expenseState?.ok) {
      setExpenseAmount("");
      setExpenseDescription("");
      setSelectedTemplateId("");
      setSelectedTemplateName(null);
    }
  }
  const [incomeState, incomeFormAction, incomePending] = useActionState(
    createIncomeAction,
    null,
  );

  function applyTemplatePrefill(template: Template) {
    // Template is strictly a suggestion: prefill fields only, never submit automatically.
    setExpenseCategoryId(template.category_id);
    setExpenseAmount(
      template.suggested_amount !== null
        ? String(template.suggested_amount)
        : "",
    );
    setExpenseDescription(template.name);
    setSelectedTemplateId(template.id);
    setSelectedTemplateName(template.name);
  }

  function clearTemplatePrefill() {
    setSelectedTemplateId("");
    setSelectedTemplateName(null);
  }

  const quickTemplates = suggestions.length > 0 ? suggestions : templates;
  const categoryNameById = new Map(categories.map((cat) => [cat.id, cat.name]));

  return (
    <div className="flex flex-col gap-6">
      {quickTemplates.length > 0 ? (
        <Card>
          <CardHeader>
            <CardTitle>Saran Template Pengeluaran</CardTitle>
            <CardDescription>
              Klik template untuk mengisi formulir pengeluaran secara cepat.
              Template hanya bersifat saran—Anda tetap perlu meninjau nominal
              dan menekan Simpan Pengeluaran.
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-wrap gap-2">
            {quickTemplates.map((template) => (
              <Button
                key={template.id}
                type="button"
                variant={
                  selectedTemplateId === template.id ? "default" : "outline"
                }
                onClick={() => applyTemplatePrefill(template)}
              >
                <span>{template.name}</span>
                {template.suggested_amount !== null ? (
                  <Badge variant="secondary">
                    {formatRupiah(template.suggested_amount)}
                  </Badge>
                ) : null}
                <span className="text-xs opacity-75">
                  ({categoryNameById.get(template.category_id) ?? "Kategori"})
                </span>
              </Button>
            ))}
          </CardContent>
        </Card>
      ) : null}

      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>Catat Pengeluaran</CardTitle>
            <CardDescription>
              Masukkan nominal dalam bilangan bulat Rupiah dan konfirmasi
              sebelum menyimpan.
            </CardDescription>
          </CardHeader>
          <CardContent>
            {selectedTemplateName ? (
              <Alert variant="info" className="mb-4">
                <AlertTitle>Formulir Diisi dari Template</AlertTitle>
                <AlertDescription className="flex flex-wrap items-center justify-between gap-2">
                  <span>
                    Menggunakan saran <strong>{selectedTemplateName}</strong>.
                    Belum tersimpan sampai Anda menekan tombol simpan.
                  </span>
                  <Button
                    type="button"
                    variant="ghost"
                    size="sm"
                    onClick={clearTemplatePrefill}
                  >
                    Lepas template
                  </Button>
                </AlertDescription>
              </Alert>
            ) : null}

            {expenseState ? (
              <Alert
                variant={expenseState.ok ? "info" : "destructive"}
                className="mb-4"
              >
                <AlertTitle>
                  {expenseState.ok ? "Tersimpan" : "Gagal Menyimpan"}
                </AlertTitle>
                <AlertDescription>
                  {expenseState.ok ? expenseState.message : expenseState.error}
                </AlertDescription>
              </Alert>
            ) : null}

            <form action={expenseFormAction} className="flex flex-col gap-3">
              <input
                type="hidden"
                name="entry_mode"
                value={selectedTemplateId ? "TEMPLATE_CONFIRMED" : "QUICK_ADD"}
              />
              {selectedTemplateId ? (
                <input
                  type="hidden"
                  name="template_id"
                  value={selectedTemplateId}
                />
              ) : null}

              <div className="flex flex-col gap-1.5">
                <Label htmlFor="expense-period">Periode</Label>
                <Select
                  id="expense-period"
                  name="period_id"
                  value={expensePeriodId}
                  onChange={(event) => setExpensePeriodId(event.target.value)}
                  required
                >
                  {periods.map((period) => (
                    <option key={period.id} value={period.id}>
                      {period.name} ({period.start_date} s.d. {period.end_date})
                    </option>
                  ))}
                </Select>
              </div>

              <div className="flex flex-col gap-1.5">
                <Label htmlFor="expense-category">Kategori pengeluaran</Label>
                <Select
                  id="expense-category"
                  name="category_id"
                  value={expenseCategoryId}
                  onChange={(event) => setExpenseCategoryId(event.target.value)}
                  required
                >
                  {expenseCategories.map((category) => (
                    <option key={category.id} value={category.id}>
                      {category.name}
                    </option>
                  ))}
                </Select>
              </div>

              <div className="grid gap-3 sm:grid-cols-2">
                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="expense-amount">Nominal (Rp)</Label>
                  <Input
                    id="expense-amount"
                    name="amount"
                    inputMode="numeric"
                    value={expenseAmount}
                    onChange={(event) => setExpenseAmount(event.target.value)}
                    placeholder="Contoh: 25000"
                    required
                  />
                </div>
                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="expense-date">Tanggal</Label>
                  <Input
                    id="expense-date"
                    name="transaction_date"
                    type="date"
                    value={expenseDate}
                    onChange={(event) => setExpenseDate(event.target.value)}
                    required
                  />
                </div>
              </div>

              <div className="flex flex-col gap-1.5">
                <Label htmlFor="expense-description">Catatan (opsional)</Label>
                <Textarea
                  id="expense-description"
                  name="description"
                  value={expenseDescription}
                  onChange={(event) =>
                    setExpenseDescription(event.target.value)
                  }
                  placeholder="Contoh: Makan siang di kantin"
                  maxLength={500}
                />
              </div>

              <Button
                type="submit"
                disabled={
                  expensePending ||
                  periods.length === 0 ||
                  expenseCategories.length === 0
                }
              >
                {expensePending ? "Menyimpan..." : "Simpan Pengeluaran"}
              </Button>
            </form>
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Catat Pemasukan</CardTitle>
            <CardDescription>
              Catat uang saku, beasiswa, atau pemasukan tambahan yang diterima.
            </CardDescription>
          </CardHeader>
          <CardContent>
            {incomeState ? (
              <Alert
                variant={incomeState.ok ? "info" : "destructive"}
                className="mb-4"
              >
                <AlertTitle>
                  {incomeState.ok ? "Tersimpan" : "Gagal Menyimpan"}
                </AlertTitle>
                <AlertDescription>
                  {incomeState.ok ? incomeState.message : incomeState.error}
                </AlertDescription>
              </Alert>
            ) : null}

            <form action={incomeFormAction} className="flex flex-col gap-3">
              <div className="flex flex-col gap-1.5">
                <Label htmlFor="income-period">Periode</Label>
                <Select
                  id="income-period"
                  name="period_id"
                  defaultValue={defaultPeriodId}
                  required
                >
                  {periods.map((period) => (
                    <option key={period.id} value={period.id}>
                      {period.name} ({period.start_date} s.d. {period.end_date})
                    </option>
                  ))}
                </Select>
              </div>

              <div className="flex flex-col gap-1.5">
                <Label htmlFor="income-category">Kategori pemasukan</Label>
                <Select
                  id="income-category"
                  name="category_id"
                  defaultValue={incomeCategories[0]?.id ?? ""}
                  required
                >
                  {incomeCategories.map((category) => (
                    <option key={category.id} value={category.id}>
                      {category.name}
                    </option>
                  ))}
                </Select>
              </div>

              <div className="grid gap-3 sm:grid-cols-2">
                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="income-amount">Nominal (Rp)</Label>
                  <Input
                    id="income-amount"
                    name="amount"
                    inputMode="numeric"
                    placeholder="Contoh: 1500000"
                    required
                  />
                </div>
                <div className="flex flex-col gap-1.5">
                  <Label htmlFor="income-date">Tanggal</Label>
                  <Input
                    id="income-date"
                    name="transaction_date"
                    type="date"
                    defaultValue={todayIso}
                    required
                  />
                </div>
              </div>

              <div className="flex flex-col gap-1.5">
                <Label htmlFor="income-note">Catatan (opsional)</Label>
                <Textarea
                  id="income-note"
                  name="note"
                  placeholder="Contoh: Uang saku bulanan"
                  maxLength={500}
                />
              </div>

              <Button
                type="submit"
                variant="secondary"
                disabled={
                  incomePending ||
                  periods.length === 0 ||
                  incomeCategories.length === 0
                }
              >
                {incomePending ? "Menyimpan..." : "Simpan Pemasukan"}
              </Button>
            </form>
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
