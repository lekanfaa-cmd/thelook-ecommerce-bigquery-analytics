import unittest
from datetime import date

from bq_local import run
from fixtures import build


def by(rows, key):
    return {r[key]: r for r in rows}


class DataQuality(unittest.TestCase):
    def test_clean_data_passes_every_rule(self):
        rows = run(build(), "00_data_quality.sql")
        self.assertEqual(len(rows), 8)
        self.assertTrue(all(r["failed_rows"] == 0 for r in rows), rows)

    def test_rules_catch_injected_errors(self):
        con = build()
        con.execute("INSERT INTO orders VALUES (101, 1, 'Complete', '2024-01-05', NULL, NULL, NULL, 1)")
        con.execute("INSERT INTO order_items VALUES (99, 999, 1, 1, 'Complete', '2024-01-05', NULL, NULL, NULL, 40)")
        con.execute("INSERT INTO order_items VALUES (98, 103, 1, 77, 'Complete', '2024-01-05', NULL, NULL, NULL, -1)")
        rows = by(run(con, "00_data_quality.sql"), "check_name")
        self.assertEqual(rows["orders: duplicate order_id"]["failed_rows"], 1)
        self.assertEqual(rows["order_items: orphan order_id (no matching order)"]["failed_rows"], 1)
        self.assertEqual(rows["order_items: unknown product_id"]["failed_rows"], 1)
        self.assertEqual(rows["order_items: sale_price <= 0"]["failed_rows"], 1)


class MonthlyKpis(unittest.TestCase):
    def setUp(self):
        self.rows = by(run(build(), "01_monthly_kpis.sql"), "month")

    def test_january(self):
        jan = self.rows[date(2024, 1, 1)]
        self.assertEqual(jan["orders"], 2)
        self.assertEqual(jan["customers"], 2)
        self.assertAlmostEqual(jan["net_revenue"], 85.0)
        self.assertAlmostEqual(jan["gross_profit"], 62.0)
        self.assertAlmostEqual(jan["avg_order_value"], 42.5)
        self.assertIsNone(jan["revenue_mom_growth"])

    def test_february_excludes_returns_and_cancellations(self):
        feb = self.rows[date(2024, 2, 1)]
        self.assertAlmostEqual(feb["net_revenue"], 20.0)
        self.assertAlmostEqual(feb["return_rate"], 0.5)
        self.assertAlmostEqual(feb["revenue_mom_growth"], round((20 - 85) / 85, 4))

    def test_march_growth(self):
        self.assertAlmostEqual(self.rows[date(2024, 3, 1)]["revenue_mom_growth"], 0.25)


class CohortRetention(unittest.TestCase):
    def test_january_cohort(self):
        rows = run(build(), "02_cohort_retention.sql")
        jan = {r["month_number"]: r for r in rows if r["cohort_month"] == date(2024, 1, 1)}
        self.assertEqual(jan[0]["cohort_customers"], 2)
        self.assertAlmostEqual(jan[0]["retention_rate"], 1.0)
        self.assertAlmostEqual(jan[1]["retention_rate"], 0.5)
        self.assertAlmostEqual(jan[2]["retention_rate"], 0.5)
        self.assertEqual(len(rows), 3)  # returned / cancelled buyers form no cohort


class Rfm(unittest.TestCase):
    def test_segments_cover_every_customer_once(self):
        rows = run(build(), "03_rfm_segmentation.sql")
        self.assertEqual(sum(r["customers"] for r in rows), 2)
        self.assertAlmostEqual(sum(r["share_of_customers"] for r in rows), 1.0)
        self.assertAlmostEqual(sum(r["total_spend"] for r in rows), 130.0)


class Funnel(unittest.TestCase):
    def test_funnel_by_source(self):
        rows = by(run(build(), "04_funnel_by_traffic_source.sql"), "traffic_source")
        s, e = rows["Search"], rows["Email"]
        self.assertEqual((s["sessions"], s["product_view_sessions"], s["cart_sessions"], s["purchase_sessions"]), (2, 2, 1, 1))
        self.assertAlmostEqual(s["view_to_cart_rate"], 0.5)
        self.assertAlmostEqual(s["session_conversion_rate"], 0.5)
        self.assertEqual(e["purchase_sessions"], 0)
        self.assertAlmostEqual(e["cart_to_purchase_rate"], 0.0)


class Categories(unittest.TestCase):
    def test_scorecard(self):
        rows = by(run(build(), "05_category_performance.sql"), "category")
        tops, jeans = rows["Tops"], rows["Jeans"]
        self.assertEqual(tops["revenue_rank"], 1)
        self.assertEqual(tops["units_sold"], 4)
        self.assertAlmostEqual(tops["net_revenue"], 90.0)
        self.assertAlmostEqual(tops["gross_profit"], 64.0)
        self.assertEqual(tops["top_brand"], "BrandC")
        self.assertAlmostEqual(jeans["return_rate"], 0.5)
        self.assertAlmostEqual(tops["share_of_revenue"], round(90 / 130, 4))


class Fulfilment(unittest.TestCase):
    def test_sla_by_centre(self):
        rows = by(run(build(), "06_fulfilment_sla.sql"), "distribution_center")
        mem, chi = rows["Memphis TN"], rows["Chicago IL"]
        self.assertEqual(mem["items_shipped"], 3)
        self.assertAlmostEqual(mem["avg_hours_to_ship"], 32.0)
        self.assertAlmostEqual(mem["delivered_within_7_days"], round(2 / 3, 4))
        self.assertEqual(chi["items_shipped"], 2)
        self.assertEqual(chi["items_delivered"], 1)
        self.assertAlmostEqual(chi["delivered_within_7_days"], 0.0)


if __name__ == "__main__":
    unittest.main()
