import unittest

from translate_catalog import missing
from validate_catalog import check_entry, check_text, plural_forms


class CatalogTests(unittest.TestCase):
    def test_position_and_type_matter(self):
        self.assertIsNone(check_text("%@ · %lld days", "%@ · %lld días"))
        self.assertIsNotNone(check_text("%@ · %lld days", "%lld días · %@"))
        self.assertIsNotNone(check_text("Score %lld", "Score %d"))
        self.assertIsNotNone(check_text("100%%", "100%"))

    def test_preserves_machine_instructions_and_siri_variable(self):
        self.assertIsNotNone(check_text("Use session_started", "Utiliza inicio"))
        self.assertIsNotNone(check_text("Open ${applicationName}", "Abre OpenSnooze"))
        self.assertIsNone(check_text("Open ${applicationName}", "Abre ${applicationName}"))

    def test_plural_coverage_and_review(self):
        self.assertEqual(plural_forms("zh-Hans"), {"other"})
        self.assertEqual(plural_forms("uk"), {"one", "few", "many", "other"})
        self.assertEqual(plural_forms("de"), {"one", "other"})
        item = {"localizations": {"de": {"stringUnit": {"state": "needs_review", "value": "Hilfe"}}}}
        errors = list(check_entry("Localizable", "Help", item))
        self.assertIn("de translation needs review", errors)
        self.assertTrue(any("language mismatch" in e for e in errors))

    def test_drafts_skip_plurals_and_existing_translations(self):
        strings = {
            "Help": {"localizations": {"de": {"stringUnit": {"value": "Hilfe"}}}},
            "%lld days": {"localizations": {"en": {"variations": {"plural": {}}}}},
            "Old": {"extractionState": "stale"},
        }
        self.assertEqual(list(missing(strings, ["de", "fr"])), [("Help", "fr", "Help")])
