import type { ReactNode } from "react";

type AuthShellProps = {
  title: string;
  children: ReactNode;
};

export function AuthShell({ title, children }: AuthShellProps) {
  return (
    <main className="auth-shell-main">
      <h1>{title}</h1>
      <p>Uangmu, Lebih Terarah.</p>
      {children}
    </main>
  );
}
