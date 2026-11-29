-- M-04: Seed default system categories (P11-D07 Option A)
-- Idempotent starter student categories with user_id IS NULL.

insert into public.categories(id, user_id, name, transaction_type, is_active)
values
  ('21000000-0000-4000-8000-000000000001', null, 'Makanan & Minuman', 'EXPENSE', true),
  ('21000000-0000-4000-8000-000000000002', null, 'Transportasi', 'EXPENSE', true),
  ('21000000-0000-4000-8000-000000000003', null, 'Kebutuhan Kuliah & Sekolah', 'EXPENSE', true),
  ('21000000-0000-4000-8000-000000000004', null, 'Hiburan & Sosial', 'EXPENSE', true),
  ('21000000-0000-4000-8000-000000000005', null, 'Pengeluaran Lainnya', 'EXPENSE', true),
  ('21000000-0000-4000-8000-000000000006', null, 'Uang Saku', 'INCOME', true),
  ('21000000-0000-4000-8000-000000000007', null, 'Beasiswa & Bonus', 'INCOME', true),
  ('21000000-0000-4000-8000-000000000008', null, 'Pemasukan Lainnya', 'INCOME', true)
on conflict (id) do nothing;
