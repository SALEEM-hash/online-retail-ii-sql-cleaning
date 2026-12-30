# Online Retail II: cleaning a messy sales table in MySQL

This project cleans the Online Retail II sales data (about 1.07 million rows) using only SQL in MySQL. I never change the raw table. Every row I take out of the working table goes into an audit table with a reason, so any row can be traced. At the end the numbers add up: nothing disappeared without a record.

## The data

- Source: [UCI Machine Learning Repository, Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii)(https://www.kaggle.com/datasets/mashlyn/online-retail-ii-uci)
- Sales lines from a UK-based online retailer, December 2009 to December 2011
- 1,067,371 rows and 8 columns: Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer ID, Country
- The data file is not in this repo. Download it from UCI and save it as one CSV (I joined both sheets).

## Tools

MySQL 8 and MySQL Workbench. MySQL 8 is needed because the script uses window functions.

## How it is set up

Three tables do the work:

- `raw_retail`: the file loaded as it is, every column as text, so a bad value can never break the import. I use `LOAD DATA LOCAL INFILE` because the Workbench import wizard was far too slow at this size.
- `stg_retail`: a copy of the raw table where all cleaning happens. At the end I rename it `cleaned_retail`.
- `audit_removed`: every row I move out of the working table, with a `reason` column.

## What I found

Counts are from the start of the project, before any rows were removed, unless noted.

| Problem | Rows | Note |
|---|---|---|
| Blank description | 4,382 | |
| Blank customer ID | 243,007 | about 23% of all rows |
| Exact duplicates | 34,335 | identical in all 8 columns |
| Cancelled invoices (start with C) | 19,294 | 19,104 after duplicates were removed |
| Negative quantity | 22,950 | most of it is the cancelled invoices |
| Zero price | 6,202 | 5,989 by the time I moved them |
| Negative price | 5 | |
| Stock codes that are not products | 11 codes, 4,496 rows | see below |

Invoice, stock code, quantity, invoice date, price and country had no blanks.

## What I did and why

**Data types.** Quantity became INT, price DECIMAL(10,2), invoice date DATETIME and customer ID INT. Customer IDs came in as `13085.0`, so I had to remove the `.0` first.

**Duplicates.** I added a `row_id` and removed rows that matched another row in all 8 columns, keeping the first one. My guess is that most are double scans, because the timestamps only go down to the minute. I cannot prove that. The raw table still holds them if anyone disagrees.

**Blank descriptions.** For 3,914 of the blank descriptions, the same stock code had a description on other rows. I filled the blank with the most common description for that code. If two descriptions were equally common, I took the first one alphabetically so the result is the same every run.

**Cancelled invoices.** I moved 19,104 rows to the audit table. They all have negative quantities and would pull sales totals down.

**Codes that are not products.** I checked the odd-looking stock codes one at a time and looked at their descriptions. These are delivery, discount, manual entry, bank fee, marketplace fee and adjustment lines, not products: POST, DOT, M, C2, C3, D, B, ADJUST, ADJUST2, BANK CHARGES and AMAZONFEE. I moved 4,496 rows. Two codes look odd but are real products (DCGS0058 and DCGSSGIRL), so I kept them.

**Zero prices.** I moved 5,989 rows to the audit table because a row with no price has no sales value.

**Blank customer IDs.** I kept these rows. They are real sales, they only cannot be linked to a customer.

## Result

| | Rows |
|---|---|
| Raw table | 1,067,371 |
| Duplicates removed | 34,335 |
| Audit: cancelled invoices | 19,104 |
| Audit: non-product stock codes | 4,496 |
| Audit: zero price | 5,989 |
| `cleaned_retail` | 1,003,447 |

34,335 + 19,104 + 4,496 + 5,989 + 1,003,447 = 1,067,371. Every row is accounted for. The step-by-step counts are in `cleaning_log.sql`.

## Limits of this clean-up

- I removed the cancelled invoices but not the original sales they cancelled. So `cleaned_retail` shows gross sales, not net sales. Matching each cancellation to its original order is the next step if net revenue matters.
- About a quarter of the raw rows have no customer ID, so any customer-level analysis must leave them out.
- The filled descriptions are a judgement call based on the most common wording.
- Apart from trimming and upper-casing stock codes, I did not standardise text, and I did not review very large quantities or prices.

## What I would do next

- Tidy the text in the description and country columns
- Look at the largest quantities and prices
- Use `cleaned_retail` for a monthly sales analysis and a dashboard

## Files

- `Cleaned_retail.sql`: the full script, from import to final rename
- `cleaning_log.sql`: the log table with the row counts for each step
- `README.md`: this file

## How to run it

1. Download the data from the link above and save it as one CSV.
2. Use MySQL 8 or later and allow local file loading (`local_infile` on the server, and `OPT_LOCAL_INFILE=1` in the Workbench connection settings).
3. Change the file path in the `LOAD DATA LOCAL INFILE` line to where your CSV is.
4. Run `Cleaned_retail.sql`, then `cleaning_log.sql`.


