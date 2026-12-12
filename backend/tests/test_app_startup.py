import unittest


class AppStartupTests(unittest.TestCase):
    def test_application_exposes_ph01_through_ph02d_routes(self) -> None:
        from app.main import app

        paths = app.openapi()["paths"]
        expected: dict[str, set[str]] = {
            "/api/v1/me": {"get"},
            "/api/v1/profile": {"get", "put"},
            "/api/v1/consents": {"get", "post"},
            "/api/v1/periods": {"get", "post"},
            "/api/v1/periods/{period_id}": {"get", "put", "delete"},
            "/api/v1/categories": {"get", "post"},
            "/api/v1/categories/{category_id}": {"put", "delete"},
            "/api/v1/incomes": {"get", "post"},
            "/api/v1/incomes/{income_id}": {"get", "put", "delete"},
            "/api/v1/expenses": {"get", "post"},
            "/api/v1/expenses/{expense_id}": {"get", "put", "delete"},
            "/api/v1/transaction-templates": {"get", "post"},
            "/api/v1/transaction-templates/suggestions": {"get"},
            "/api/v1/transaction-templates/{template_id}": {"patch", "delete"},
            "/api/v1/budgets": {"get", "post"},
            "/api/v1/budgets/{budget_id}": {"put", "delete"},
            "/api/v1/dashboard/summary": {"get"},
            "/api/v1/dashboard/categories": {"get"},
            "/api/v1/dashboard/trends": {"get"},
            "/api/v1/tracking/days/{tracking_date}": {"get", "put"},
            "/api/v1/tracking/days/{tracking_date}/summary": {"post"},
            "/api/v1/intelligence/behavior/analyze": {"post"},
            "/api/v1/intelligence/behavior/insights": {"get"},
            "/api/v1/intelligence/behavior/insights/{insight_id}": {"patch"},
            "/api/v1/intelligence/health-check": {"get"},
        }
        for path, methods in expected.items():
            self.assertIn(path, paths)
            self.assertTrue(methods.issubset(set(paths[path].keys())), msg=f"Missing methods on {path}")
        self.assertNotIn("/health", paths)

    def test_minimal_health_endpoint_returns_ok_and_is_hidden_from_openapi(self) -> None:
        from fastapi.testclient import TestClient

        from app.main import create_app

        probe_app = create_app()
        self.assertNotIn("/health", probe_app.openapi()["paths"])
        resp = TestClient(probe_app).get("/health")
        self.assertEqual(resp.status_code, 200)
        self.assertEqual(resp.json(), {"status": "ok"})

    def test_lifespan_startup_with_production_https_settings_and_health_probe(self) -> None:
        from unittest.mock import patch

        from fastapi.testclient import TestClient

        from app.main import create_app

        env = {
            "APP_ENV": "production",
            "ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE": "false",
            "SUPABASE_URL": "https://zustwhsvmpxkqkzwmhva.supabase.co",
            "SUPABASE_PUBLISHABLE_KEY": "synthetic-publishable-key",
            "SUPABASE_JWKS_URL": "https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
            "SUPABASE_ISSUER": "https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
            "SUPABASE_AUDIENCE": "authenticated",
            "CORS_ALLOWED_ORIGINS": "",
        }
        with patch.dict("os.environ", env, clear=True):
            probe_app = create_app()
            with TestClient(probe_app) as client:
                resp = client.get("/health")
                self.assertEqual(resp.status_code, 200)
                self.assertEqual(resp.json(), {"status": "ok"})
                self.assertNotIn("synthetic-publishable-key", resp.text)
                self.assertNotIn("zustwhsvmpxkqkzwmhva", resp.text)
                self.assertIsNotNone(getattr(probe_app.state, "jwt_verifier", None))
                shared_http = getattr(probe_app.state, "postgrest_http_client", None)
                self.assertIsNotNone(shared_http)
                self.assertFalse(shared_http.is_closed)
                self.assertNotIn(
                    "authorization",
                    {k.lower() for k in shared_http.headers.keys()},
                )
            # Lifespan shutdown closes and clears the shared pool cleanly
            self.assertTrue(shared_http.is_closed)
            self.assertIsNone(getattr(probe_app.state, "postgrest_http_client", None))

    def test_render_deployment_artifacts_enforce_port_binding_and_env_exclusion(self) -> None:
        from pathlib import Path

        repo_root = Path(__file__).resolve().parents[2]
        dockerfile = (repo_root / "backend" / "Dockerfile").read_text(encoding="utf-8")
        dockerignore = (repo_root / "backend" / ".dockerignore").read_text(encoding="utf-8")
        render_yaml = (repo_root / "render.yaml").read_text(encoding="utf-8")

        self.assertIn("--host 0.0.0.0", dockerfile)
        self.assertIn("${PORT:-8000}", dockerfile)
        self.assertIn("app.main:app", dockerfile)
        self.assertIn("USER appuser", dockerfile)
        self.assertNotIn("service_role", dockerfile.lower())

        self.assertIn(".env.*", dockerignore)
        self.assertIn(".env", dockerignore.splitlines())

        self.assertIn("rootDir: backend", render_yaml)
        self.assertIn("healthCheckPath: /health", render_yaml)
        self.assertIn("autoDeploy: false", render_yaml)
        self.assertIn("ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE", render_yaml)
        self.assertNotIn("service_role", render_yaml.lower())
        self.assertNotIn("SUPABASE_SECRET_KEY", render_yaml)
