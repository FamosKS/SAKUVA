import type { Metadata } from "next";

import { AuthShell } from "@/components/auth-shell";
import { ForgotPasswordForm } from "@/components/auth/forgot-password-form";

export const metadata: Metadata = {
  title: "Lupa Kata Sandi",
  description: "Minta tautan pemulihan kata sandi untuk akun SAKUVA Anda.",
};

export default function ForgotPasswordPage() {
  return (
    <AuthShell
      title="Lupa Kata Sandi"
      subtitle="Masukkan alamat email akun SAKUVA Anda. Kami akan mengirimkan tautan pemulihan untuk mengatur kata sandi baru."
    >
      <ForgotPasswordForm />
    </AuthShell>
  );
}
