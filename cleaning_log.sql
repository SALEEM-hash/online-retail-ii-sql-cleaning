DROP TABLE IF EXISTS cleaning_log;

CREATE TABLE cleaning_log (
  step_no      INT,
  step_name    VARCHAR(100),
  rows_changed INT,
  rows_after   INT,
  note         VARCHAR(255)
);

INSERT INTO cleaning_log VALUES
(1, 'Load raw data',                          1067371, 1067371, 'All columns loaded as text'),
(2, 'Convert column types',                   1067371, 1067371, 'quantity, price, invoice_date, customer_id'),
(3, 'Blank customer_id to NULL',               243007, 1067371, 'Rows kept'),
(4, 'Blank description to NULL',                 4382, 1067371, 'Counted before duplicates were removed'),
(5, 'Remove exact duplicates',                  34335, 1033036, 'Same in all 8 columns, first row kept'),
(6, 'Fill NULL description from same stock code', 3914, 1033036, 'Most common description per code'),
(7, 'Move cancelled invoices to audit',         19104, 1013932, 'Invoice starts with C'),
(8, 'Move non-product stock codes to audit',     4496, 1009436, '11 codes, mostly fees and adjustments'),
(9, 'Move zero-price rows to audit',             5989, 1003447, 'No sales value'),
(10,'Rename stg_retail to cleaned_retail',          0, 1003447, 'Final table');

SELECT * FROM cleaning_log ORDER BY step_no;