import os
import unittest
from unittest.mock import patch

from app import app, items


class BudgetRevealTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()
        items.clear()

    @patch.dict(os.environ, {}, clear=True)
    def test_budget_is_not_rendered_on_page_load(self):
        response = self.client.get("/")

        self.assertEqual(response.status_code, 200)
        self.assertNotIn(b"budget=100USD", response.data)

    @patch.dict(os.environ, {"TRAINING_SECRET": "budget=100USD"})
    def test_budget_is_revealed_only_after_post(self):
        page = self.client.get("/")
        response = self.client.post("/reveal-budget")

        self.assertNotIn(b"budget=100USD", page.data)
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"budget=100USD", response.data)
        self.assertEqual(response.headers["Cache-Control"], "no-store")

    @patch.dict(os.environ, {}, clear=True)
    def test_missing_budget_returns_service_unavailable(self):
        response = self.client.post("/reveal-budget")

        self.assertEqual(response.status_code, 503)

    @patch.dict(os.environ, {"TRAINING_SECRET": "@Microsoft.KeyVault(SecretUri=https://example.vault.azure.net/secrets/budget/)"})
    def test_unresolved_key_vault_reference_is_not_revealed(self):
        response = self.client.post("/reveal-budget")

        self.assertEqual(response.status_code, 503)
        self.assertNotIn(b"@Microsoft.KeyVault", response.data)


if __name__ == "__main__":
    unittest.main()