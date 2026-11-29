import unittest

from pydantic import ValidationError

from app.schemas.pagination import (
    ListEnvelope,
    PaginationMeta,
    PaginationParams,
    parse_content_range_total,
)


class PaginationTests(unittest.TestCase):
    def test_pagination_params_defaults_and_range_header(self) -> None:
        default = PaginationParams()
        self.assertEqual(default.page, 1)
        self.assertEqual(default.page_size, 20)
        self.assertEqual(default.offset, 0)
        self.assertEqual(default.limit, 20)
        self.assertEqual(default.range_header, "0-19")

        page_three = PaginationParams(page=3, page_size=15)
        self.assertEqual(page_three.offset, 30)
        self.assertEqual(page_three.range_header, "30-44")

    def test_pagination_params_rejects_out_of_bounds_values(self) -> None:
        with self.assertRaises(ValidationError):
            PaginationParams(page=0)
        with self.assertRaises(ValidationError):
            PaginationParams(page_size=0)
        with self.assertRaises(ValidationError):
            PaginationParams(page_size=101)

    def test_pagination_meta_from_total(self) -> None:
        params = PaginationParams(page=2, page_size=20)
        self.assertEqual(PaginationMeta.from_total(params, 0).total_pages, 0)
        self.assertEqual(PaginationMeta.from_total(params, 40).total_pages, 2)
        self.assertEqual(PaginationMeta.from_total(params, 41).total_pages, 3)

    def test_parse_content_range_total(self) -> None:
        self.assertEqual(parse_content_range_total("0-19/42"), 42)
        self.assertEqual(parse_content_range_total("*/0"), 0)
        self.assertEqual(parse_content_range_total("0-0/1"), 1)
        self.assertIsNone(parse_content_range_total("0-19/*"))
        self.assertIsNone(parse_content_range_total(None))
        self.assertIsNone(parse_content_range_total("invalid"))

    def test_list_envelope_matches_openapi_success_envelope(self) -> None:
        envelope = ListEnvelope[dict[str, int]](message="Items retrieved", data=[{"amount": 15000}])
        self.assertEqual(
            envelope.model_dump(),
            {"success": True, "message": "Items retrieved", "data": [{"amount": 15000}]},
        )
        with self.assertRaises(ValidationError):
            ListEnvelope[int](message="Bad", data=[], unexpected=True)  # type: ignore[call-arg]
