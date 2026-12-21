"""A tiny copy of the thelook_ecommerce schema with hand-checkable answers."""
import duckdb

SCHEMA = """
CREATE TABLE distribution_centers (id INTEGER, name VARCHAR);
CREATE TABLE products (id INTEGER, cost DOUBLE, category VARCHAR, name VARCHAR, brand VARCHAR,
                       retail_price DOUBLE, department VARCHAR, distribution_center_id INTEGER);
CREATE TABLE orders (order_id INTEGER, user_id INTEGER, status VARCHAR, created_at TIMESTAMP,
                     shipped_at TIMESTAMP, delivered_at TIMESTAMP, returned_at TIMESTAMP, num_of_item INTEGER);
CREATE TABLE order_items (id INTEGER, order_id INTEGER, user_id INTEGER, product_id INTEGER, status VARCHAR,
                          created_at TIMESTAMP, shipped_at TIMESTAMP, delivered_at TIMESTAMP,
                          returned_at TIMESTAMP, sale_price DOUBLE);
CREATE TABLE events (id INTEGER, user_id INTEGER, sequence_number INTEGER, session_id VARCHAR,
                     created_at TIMESTAMP, traffic_source VARCHAR, event_type VARCHAR);
"""

DATA = """
INSERT INTO distribution_centers VALUES (1, 'Memphis TN'), (2, 'Chicago IL');

INSERT INTO products VALUES
  (1, 10, 'Jeans', 'Jeans A', 'BrandA', 40, 'Men', 1),
  (2,  5, 'Tops',  'Top B',   'BrandB', 20, 'Women', 2),
  (3,  8, 'Tops',  'Top C',   'BrandC', 25, 'Women', 1);

INSERT INTO orders VALUES
  (101, 1, 'Complete',  '2024-01-05 10:00', NULL, NULL, NULL, 1),
  (102, 2, 'Complete',  '2024-01-20 10:00', NULL, NULL, NULL, 2),
  (103, 1, 'Complete',  '2024-02-10 10:00', NULL, NULL, NULL, 1),
  (104, 3, 'Returned',  '2024-02-15 10:00', NULL, NULL, NULL, 1),
  (105, 4, 'Cancelled', '2024-02-18 10:00', NULL, NULL, NULL, 1),
  (106, 2, 'Complete',  '2024-03-03 10:00', NULL, NULL, NULL, 1);

-- shipped / delivered offsets chosen so SLA answers are easy to check by hand
INSERT INTO order_items VALUES
  (1, 101, 1, 1, 'Complete',  '2024-01-05 10:00', '2024-01-06 10:00', '2024-01-09 10:00', NULL, 40),
  (2, 102, 2, 2, 'Complete',  '2024-01-20 10:00', '2024-01-22 10:00', '2024-01-28 18:00', NULL, 20),
  (3, 102, 2, 3, 'Complete',  '2024-01-20 10:00', '2024-01-22 10:00', '2024-01-28 18:00', NULL, 25),
  (4, 103, 1, 2, 'Complete',  '2024-02-10 10:00', '2024-02-11 10:00', NULL, NULL, 20),
  (5, 104, 3, 1, 'Returned',  '2024-02-15 10:00', '2024-02-16 10:00', '2024-02-17 10:00', '2024-02-20 10:00', 40),
  (6, 105, 4, 3, 'Cancelled', '2024-02-18 10:00', NULL, NULL, NULL, 25),
  (7, 106, 2, 3, 'Complete',  '2024-03-03 10:00', NULL, NULL, NULL, 25);

INSERT INTO events VALUES
  (1, 1, 1, 's1', '2024-01-05 09:00', 'Search', 'home'),
  (2, 1, 2, 's1', '2024-01-05 09:01', 'Search', 'product'),
  (3, 1, 3, 's1', '2024-01-05 09:02', 'Search', 'cart'),
  (4, 1, 4, 's1', '2024-01-05 09:03', 'Search', 'purchase'),
  (5, 2, 1, 's2', '2024-01-06 09:00', 'Search', 'home'),
  (6, 2, 2, 's2', '2024-01-06 09:01', 'Search', 'product'),
  (7, 3, 1, 's3', '2024-01-07 09:00', 'Email',  'product'),
  (8, 3, 2, 's3', '2024-01-07 09:01', 'Email',  'cart'),
  (9, 4, 1, 's4', '2024-01-08 09:00', 'Email',  'home');
"""


def build() -> duckdb.DuckDBPyConnection:
    con = duckdb.connect(":memory:")
    con.execute(SCHEMA)
    con.execute(DATA)
    return con
