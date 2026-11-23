import type { ReactNode } from "react";

import { logout } from "../app/logout/actions";

type AppShellProps = {
  role: "user" | "admin";
  children: ReactNode;
};

export function AppShell({ role, children }: AppShellProps) {
  return (
    <div className="app-shell">
      <header className="app-shell-header">
        <div>
          <strong>SAKUVA</strong>{" "}
          <span>{role === "admin" ? "Admin Portal" : "Portal Pengguna"}</span>
        </div>
        <form action={logout}>
          <button type="submit">Keluar</button>
        </form>
      </header>
      <div className="app-shell-main">{children}</div>
    </div>
  );
}
