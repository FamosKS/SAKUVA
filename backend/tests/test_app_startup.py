import unittest


class AppStartupTests(unittest.TestCase):
    def test_application_exposes_me_route(self) -> None:
        from app.main import app

        self.assertIn("/api/v1/me", app.openapi()["paths"])
