import { AuthShell } from "../../components/auth-shell";
import { login } from "./actions";

type LoginPageProps = {
  searchParams?: Promise<{ error?: string | string[] }>;
};

export default async function LoginPage({ searchParams }: LoginPageProps) {
  const params = searchParams ? await searchParams : undefined;
  const errorMessage =
    typeof params?.error === "string" && params.error.trim().length > 0
      ? params.error
      : null;

  return (
    <AuthShell title="Masuk ke SAKUVA">
      <form action={login}>
        <label>
          Email
          <input name="email" type="email" required />
        </label>
        <label>
          Password
          <input name="password" type="password" required />
        </label>
        {errorMessage ? (
          <p className="alert-error" role="alert">
            {errorMessage}
          </p>
        ) : null}
        <button type="submit">Masuk</button>
      </form>
    </AuthShell>
  );
}
