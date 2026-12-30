-- LOAD RAW DATA
-- Source: UCI Online Retail II (CSV)
-- Expected rows: about 1067371
CREATE TABLE raw_retail (
  invoice VARCHAR(20),
  stock_code VARCHAR(30),
  description VARCHAR(255),
  quantity VARCHAR(20),
  invoice_date VARCHAR(30),
  price VARCHAR(20),
  customer_id VARCHAR(20),
  country VARCHAR(60)
);
SET GLOBAL local_infile = 1;
LOAD DATA LOCAL INFILE 'C:/Users/Saleem/Documents/online_retail_II.csv'
INTO TABLE raw_retail
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;
SELECT COUNT(*)
FROM raw_retail;
SELECT COUNT(*) FROM raw_retail;
-- Actual rows loaded: '1067371'

-- CREATE STAGING TABLE
-- All cleaning is done on this copy, so the raw data stays untouched
CREATE TABLE stg_retail AS
SELECT *
FROM raw_retail;
-- Checking that the row count of the staging table matches the raw table ('1067371')
SELECT COUNT(*) FROM stg_retail;

-- STEP 1: Checking every column for blanks
-- Checking invoice for blanks
SELECT invoice
FROM stg_retail
WHERE invoice = '';
-- No blanks found in invoice
-- Checking stock_code for blanks
SELECT stock_code
FROM stg_retail
WHERE stock_code = '';
-- No blanks found in stock_code
-- Checking description for blanks
SELECT COUNT(`description`)
FROM stg_retail
WHERE `description` = '';
-- There are '4382' blanks in description
-- Checking quantity for blanks
SELECT quantity
FROM stg_retail
WHERE quantity = '';
-- No blanks found in quantity
-- Checking invoice_date for blanks
SELECT invoice_date
FROM stg_retail
WHERE invoice_date = '';
-- No blanks found in invoice_date
-- Checking price for blanks
SELECT price
FROM stg_retail
WHERE price = '';
-- No blanks found in price
-- Checking customer_id for blanks
SELECT COUNT(customer_id)
FROM stg_retail
WHERE customer_id = '';
-- There are '243007' blanks in customer_id
-- Checking country for blanks
SELECT country
FROM stg_retail
WHERE country = '';
-- No blanks found in country

-- STEP 2: Correcting data types
-- Changing quantity from text to INT
ALTER TABLE stg_retail
MODIFY COLUMN quantity INT;
DESCRIBE stg_retail;
-- Changing invoice_date to DATETIME
ALTER TABLE stg_retail
MODIFY COLUMN invoice_date DATETIME;
-- Changing price from text to DECIMAL
ALTER TABLE stg_retail
MODIFY COLUMN price DECIMAL(10,2);
-- Changing customer_id to INT
-- First change all blanks to NULL, so SQL treats them as missing values
UPDATE stg_retail
SET customer_id = NULLIF(TRIM(customer_id) , '');
-- Every customer_id also has '.0', so remove it
UPDATE stg_retail
SET customer_id = ROUND(customer_id)
WHERE customer_id IS NOT NULL;
-- Now customer_id can be changed to INT
ALTER TABLE stg_retail
MODIFY COLUMN customer_id INT;

-- STEP 3: Checking for cancelled orders (invoices starting with 'C')
SELECT invoice
FROM stg_retail
WHERE invoice LIKE 'C%';
SELECT COUNT(invoice)
FROM stg_retail
WHERE invoice LIKE 'C%';
-- There are exactly '19294' cancelled orders

-- STEP 4: Checking for zero or negative quantity
SELECT quantity
FROM stg_retail
WHERE quantity = 0;
-- There is no zero quantity
-- Checking for negative quantity
SELECT quantity
FROM stg_retail
WHERE quantity < 0;
SELECT COUNT(quantity)
FROM stg_retail
WHERE quantity < 0;
-- There are '22950' negative quantities

-- STEP 5: Checking for zero or negative prices
SELECT COUNT(Price)
FROM stg_retail
WHERE price = 0;
SELECT COUNT(Price)
FROM stg_retail
WHERE price < 0;
-- There are '6202' zero prices and '5' negative prices

-- STEP 6: Checking for fake stock codes
SELECT stock_code,COUNT(stock_code) AS Rows_found
FROM stg_retail
WHERE stock_code NOT REGEXP '^[0-9]{5}[A-Za-z]{0,2}$'
GROUP BY stock_code
ORDER BY Rows_found DESC;
-- Checking the unusual stock codes with their descriptions
-- Checking 'POST'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "POST"
GROUP BY stock_code,`description`;
-- This is the postage or delivery charge
-- Checking 'DOT'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "DOT"
GROUP BY stock_code,`description`;
-- This is also postage, for the shop's "dotcom" online orders
-- Checking 'M'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "M"
GROUP BY stock_code,`description`;
-- This is a manual entry typed by a staff member
-- Checking 'C2'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "C2"
GROUP BY stock_code,`description`;
-- This is carriage, another delivery charge
-- Checking 'D'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "D"
GROUP BY stock_code,`description`;
-- This is a discount
-- Checking 'S'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "S"
GROUP BY stock_code,`description`;
-- This is for samples
-- Now checking the stock codes that look unusual
-- First 'DCGS0058'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "DCGS0058"
GROUP BY stock_code,`description`;
-- The description is 'MISO PRETTY  GUM', so this is the stock code of a real product
-- Checking 'gift_0001_20'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "gift_0001_20"
GROUP BY stock_code,`description`;
-- This is a gift voucher
-- Checking 'DCGSSGIRL'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "DCGSSGIRL"
GROUP BY stock_code,`description`;
-- The description is 'GIRLS PARTY BAG', so this is a real product code
-- Checking 'C3'
SELECT stock_code,`description`
FROM stg_retail
WHERE stock_code = "C3"
GROUP BY stock_code,`description`;
-- 'C3' has no description, so this is another delivery charge like 'C2'

-- STEP 7: Checking for duplicates
-- First turn all blanks into NULL, so SQL treats them as unknown and not as a value
-- There are no blanks in invoice and stock_code, but there are blanks in description
UPDATE stg_retail
SET `description`= NULLIF(`description`,'');
SELECT `description`
FROM stg_retail
WHERE `description` IS NULL;
-- There are also blanks in customer_id
-- customer_id is already INT here, so this line changes nothing
UPDATE stg_retail
SET customer_id = NULLIF(customer_id,'');
SELECT customer_id
FROM stg_retail
WHERE customer_id IS NULL;
-- Adding row_id so we can identify duplicates
ALTER TABLE stg_retail
ADD COLUMN row_id INT AUTO_INCREMENT PRIMARY KEY FIRST;
-- Checking for duplicates
SELECT COUNT(*) AS Total_duplicates
FROM (
SELECT ROW_NUMBER()
OVER(PARTITION BY invoice, stock_code, `description`, quantity, invoice_date, price, customer_id, country ORDER BY row_id) AS rn
FROM stg_retail) x
WHERE rn>1;
-- There are '34335' duplicate rows
-- All of these entries are within a short time, probably caused by scanning the same item twice
-- So we are going to delete these rows
SELECT COUNT(*)
FROM stg_retail;
-- Total rows before removing = '1067371'
DELETE FROM stg_retail
WHERE row_id IN ( SELECT row_id
FROM (
    SELECT row_id, ROW_NUMBER() OVER (
      PARTITION BY
      invoice,
      stock_code,
      `description`,
      quantity,
      invoice_date,
      price,
      customer_id,
      country
      ORDER BY row_id) AS rn
    FROM stg_retail
  ) x
  WHERE rn > 1
);
SELECT COUNT(*)
FROM stg_retail;
-- Total rows after removing duplicates = '1033036'

-- STEP 8: Filling NULL descriptions
-- There are '4382' NULL descriptions, to be filled from other rows with the same stock_code
-- Cleaning stock_code and creating an index, so matching works and queries do not crawl on a million rows
UPDATE stg_retail
SET stock_code = UPPER(TRIM(stock_code));
CREATE INDEX indx_stock_code ON stg_retail(stock_code);
-- Counting how many descriptions can be filled from other rows with the same stock_code
SELECT COUNT(*) AS fillable
FROM stg_retail s
WHERE s.`description` IS NULL
    AND EXISTS(SELECT 1
			   FROM stg_retail t
               WHERE s.stock_code = t.stock_code
               AND t.`description` IS NOT NULL);
-- There are '3914' rows that can be filled from other rows with the same stock_code
-- Creating a lookup table with one description for each stock_code (the most common one)
CREATE TABLE lookup_desc AS
SELECT stock_code,`description`
FROM(
      SELECT stock_code,`description`,
          row_number()
          over(PARTITION BY stock_code
               ORDER BY COUNT(*) DESC,`description`) as rn
		FROM stg_retail
        WHERE `description` IS NOT NULL
        GROUP BY stock_code,`description`) a
        WHERE rn=1;
ALTER TABLE lookup_desc ADD INDEX(stock_code);
-- Looking at a few rows before changing anything
SELECT s.stock_code,x.`description` as to_be_filled_with
FROM stg_retail s
JOIN lookup_desc x ON s.stock_code=x.stock_code
WHERE s.`description` IS NULL
GROUP BY s.stock_code,x.`description`
LIMIT 10;
-- It is working perfectly
-- Filling the NULL descriptions with the help of lookup_desc
UPDATE stg_retail s
JOIN lookup_desc x ON s.stock_code=x.stock_code
SET s.`description` = x.`description`
WHERE s.`description` IS NULL;
-- Checking if anything is still fillable
SELECT COUNT(*) AS still_fillable
FROM stg_retail s
WHERE s.`description` IS NULL
  AND EXISTS (SELECT 1 FROM stg_retail t
              WHERE t.stock_code = s.stock_code
                AND t.`description` IS NOT NULL);
-- Checking how many descriptions are still NULL
SELECT COUNT(*) AS still_null
FROM stg_retail
WHERE `description` IS NULL;
-- Write the result here after running

-- STEP 9: Moving cancelled invoices to the audit table
-- Checking for cancelled invoices
SELECT COUNT(invoice)
FROM stg_retail
WHERE invoice LIKE 'C%';
-- There are '19104' cancelled invoices (after removing duplicates)
-- Checking if the cancelled invoices have negative quantity
SELECT invoice,quantity
FROM stg_retail
WHERE (invoice LIKE 'C%')
AND (quantity<0);
-- All cancelled invoices have negative quantity
-- Creating an audit table to move these rows into
CREATE TABLE audit_removed LIKE stg_retail;
ALTER TABLE audit_removed ADD COLUMN reason varchar(100);
-- Moving cancelled invoices to the audit table
INSERT INTO audit_removed
(row_id, invoice, stock_code, `description`, quantity, invoice_date, price, customer_id, country, reason)
SELECT row_id, invoice, stock_code, `description`, quantity, invoice_date, price, customer_id, country, 'Cancelled Invoices'
FROM stg_retail
WHERE invoice LIKE 'C%';
-- Checking that these rows are in the audit table
SELECT reason, COUNT(*) FROM audit_removed GROUP BY reason;
-- Now removing the cancelled invoices from the staging table
DELETE
FROM stg_retail
WHERE invoice LIKE 'C%';

-- STEP 10: Moving non-product stock codes to the audit table
SELECT stock_code,
       COUNT(*)         AS rows_found,
       MIN(`description`) AS sample_description
FROM stg_retail
WHERE stock_code NOT REGEXP '^[0-9]{5}[A-Za-z]{0,2}$'
GROUP BY stock_code
ORDER BY rows_found DESC;
-- POST, DOT, M, C2, ADJUST, BANK CHARGES, B, D, ADJUST2, AMAZONFEE and C3 are not products
INSERT INTO audit_removed
(row_id, invoice, stock_code, `description`, quantity, invoice_date, price, customer_id, country, reason)
SELECT row_id, invoice, stock_code, `description`, quantity, invoice_date, price, customer_id, country, 'fake stock codes'
FROM stg_retail
WHERE stock_code IN ('POST','DOT','M','C2','ADJUST','BANK CHARGES','B','D','ADJUST2','AMAZONFEE','C3');
-- '4496' rows moved to the audit table
-- Deleting them from the staging table
DELETE
FROM stg_retail
WHERE stock_code IN ('POST','DOT','M','C2','ADJUST','BANK CHARGES','B','D','ADJUST2','AMAZONFEE','C3');

-- STEP 11: Moving zero prices to the audit table
-- Now there are '5989' zero prices
INSERT INTO audit_removed
(row_id, invoice, stock_code, `description`, quantity, invoice_date, price, customer_id, country, reason)
SELECT row_id, invoice, stock_code, `description`, quantity, invoice_date, price, customer_id, country, 'Zero Prices'
FROM stg_retail
WHERE price=0;
-- '5989' rows added to the audit table
-- Deleting these rows from the staging table
DELETE
FROM stg_retail
WHERE price=0;
-- Dropping lookup_desc because we do not need it anymore
DROP TABLE lookup_desc;

-- FINAL CHECK: Rows before and after cleaning
-- There were '1067371' rows before cleaning
SELECT COUNT(*) as rows_after_cleaning
FROM stg_retail;
-- Now there are '1003447' rows
-- Counting rows in the audit table
SELECT COUNT(*) as total_rows
FROM audit_removed;
-- There are '29589' rows in the audit table
-- '1003447' after cleaning + '29589' in the audit table + '34335' duplicates = '1067371' rows before cleaning
RENAME TABLE stg_retail TO cleaned_retail;
