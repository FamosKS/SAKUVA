import { Lock } from "lucide-react";

import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Select } from "@/components/ui/select";
import type { Category } from "@/schemas/financial";

type FormAction = (formData: FormData) => void | Promise<void>;

type CategoryManagementListProps = {
  categories: Category[];
  updateCategoryAction: FormAction;
  deleteCategoryAction: FormAction;
};

export function CategoryManagementList({
  categories,
  updateCategoryAction,
  deleteCategoryAction,
}: CategoryManagementListProps) {
  if (categories.length === 0) {
    return (
      <p className="text-sm text-muted-foreground">
        Belum ada kategori terdaftar.
      </p>
    );
  }

  return (
    <div className="flex flex-col gap-3">
      {categories.map((category) => {
        const isSystem = category.is_system === true;
        return (
          <div
            key={category.id}
            data-category-origin={isSystem ? "system" : "user"}
            className="flex flex-col gap-2 rounded-lg border border-border p-3"
          >
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="font-medium text-foreground">
                {category.name}
              </span>
              <div className="flex flex-wrap gap-2">
                {isSystem ? (
                  <Badge variant="outline" className="gap-1">
                    <Lock className="h-3 w-3" aria-hidden="true" />
                    Bawaan Sistem
                  </Badge>
                ) : null}
                <Badge variant="outline">{category.transaction_type}</Badge>
                <Badge variant={category.is_active ? "secondary" : "accent"}>
                  {category.is_active ? "Aktif" : "Nonaktif"}
                </Badge>
              </div>
            </div>

            {isSystem ? (
              <p className="text-xs text-muted-foreground">
                Kategori bawaan sistem bersifat hanya-baca dan tidak dapat
                diubah atau dinonaktifkan.
              </p>
            ) : (
              <>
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
              </>
            )}
          </div>
        );
      })}
    </div>
  );
}
