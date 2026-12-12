import { AuthShell } from "../../components/auth-shell";
import { RegisterForm } from "../../components/auth/register-form";

export default function RegisterPage() {
  return (
    <AuthShell
      title="Buat Akun SAKUVA"
      subtitle="Mulai kelola uangmu dengan lebih terarah."
    >
      <RegisterForm />
    </AuthShell>
  );
}
