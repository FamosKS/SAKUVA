# SAKUVA — AI Agent Operations v1.2

## Tujuan
Menjaga Codex dan GitHub Copilot bekerja pada codebase yang sama tanpa perbedaan keputusan arsitektur, konflik migration, atau kebocoran secret.

## Pembagian tugas
- **Codex:** task lintas modul, arsitektur, debugging kompleks, review RLS/JWT, dan implementasi/validasi algoritma.
- **GitHub Copilot:** implementasi UI/CRUD, komponen, integrasi endpoint, refactoring kecil, dan test tambahan.
- **Developer manusia:** pemilik keputusan, review diff, persetujuan migration, pengujian pada perangkat, dan keputusan deployment.

Pembagian ini fleksibel; kedua agent wajib mengikuti `AGENTS.md`.

## Handoff antagent
1. Agent pertama menutup task dengan ringkasan perubahan, file, keputusan, test yang dijalankan, dan risiko.
2. Developer memastikan working tree bersih atau menyimpan perubahan dalam commit sebelum pindah agent.
3. Agent berikutnya membaca `AGENTS.md`, PRD, TDD, architecture spec, status Git, dan diff terbaru.
4. Agent berikutnya tidak mengulang atau menimpa pekerjaan yang sudah selesai tanpa alasan.
5. Satu task hanya memiliki satu agent utama pada satu waktu untuk menghindari konflik edit.

## Perubahan Supabase
- Perubahan schema dibuat sebagai file baru di `supabase/migrations/`.
- AI agent boleh membuat migration lokal dan test, tetapi tidak menjalankan perubahan remote/production tanpa persetujuan eksplisit developer.
- AI agent tidak boleh meminta atau mencetak secret key, database password, token, atau isi `.env`.
- Jangan memasukkan service-role/secret key pada Flutter atau Next.js public env.
- Sebelum migration di-merge: jalankan `supabase db reset`, verifikasi policies dan foreign keys, lalu tes skenario user A/user B/admin/anon.
- Hanya satu operator manusia yang melakukan `supabase db push --remote` setelah review.

## Task completion report
Setiap agent harus memberikan:
- Goal/task yang diselesaikan.
- File yang dibuat/diubah.
- Ringkasan keputusan teknis.
- Test/lint/build command dan hasil aktual.
- Risiko atau batasan yang belum terselesaikan.
- Cara verifikasi manual.
- Rekomendasi commit message.

## Jangan lakukan
- Mengganti Supabase Auth dengan custom JWT.
- Menambahkan SQLAlchemy/Alembic sebagai migration system kedua.
- Menggunakan service-role untuk request user biasa.
- Menonaktifkan RLS agar query lolos.
- Membuat admin dapat membaca detail transaksi.
- Menganggap UNKNOWN tracking day sebagai zero spending.
- Membuat transaksi dari template tanpa konfirmasi.
- Menambahkan fitur di luar MVP enam minggu tanpa revisi scope.
