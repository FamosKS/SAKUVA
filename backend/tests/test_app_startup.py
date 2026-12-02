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
        }
        for path, methods in expected.items():
            self.assertIn(path, paths)
            self.assertTrue(methods.issubset(set(paths[path].keys())), msg=f"Missing methods on {path}")
