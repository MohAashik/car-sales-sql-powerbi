# Car Sales SQL Cleaning & Power BI Dashboard

An end-to-end data project on a used-car auction dataset of about **558,000 sales**. The raw data came in dirty, so this project takes it from a messy import all the way to a clean table, six business-question queries in SQL, and a four-visual Power BI dashboard.

**Tools:** SQL Server (SSMS), T-SQL, Power BI

---

## The Dataset

Used-car auction sales, roughly 558,000 rows, with columns for make, model, year, body type, transmission, state, condition, odometer, color, interior, seller, market value (MMR), selling price, and sale date.

After cleaning, the working table holds **548,400 rows**.

---

## Data Cleaning (SQL)

Every column was imported as text (`varchar`), and several had real quality issues. The cleaning was done column by column, with each decision documented.

**Key steps:**

- **Blank make/model rows removed.** Make and model are core to every question and can't be guessed, so about 10,300 rows missing them were deleted rather than filled in.
- **State column — hidden-character bug.** Converting state codes (CA, TX) to full names first failed and turned every row to "Unknown". The cause was invisible characters (carriage return, line feed and tab) stuck to the values during the CSV import, which broke the matching. These were stripped with `REPLACE` and `CHAR(13)/CHAR(10)/CHAR(9)` before the codes were mapped to full state and province names.
- **Sale date parsing.** Dates arrived as text like `Tue Dec 16 2014 12:30:00 GMT-0800 (PST)`. The weekday prefix and timezone suffix were stripped with `SUBSTRING` and `CHARINDEX`, and the result converted to a real `DATE` type. About 38 rows that weren't valid dates were removed.
- **Data types.** All numeric and date columns were converted from text to proper types (`INT`, `FLOAT`, `DECIMAL`, `DATE`) so they could be aggregated correctly.
- **Make, color, interior, body, transmission, condition** each cleaned for typos, blanks, and encoding-corrupted values.

---

## Business Questions (SQL)

Six questions answered in T-SQL, using `GROUP BY`, `HAVING`, and window functions (`RANK() OVER (PARTITION BY ...)`):

1. Most sold make by year
2. Most sold make/model by state
3. Least sold make/model by state (filtered to remove low-sample noise)
4. Seller performance: volume, how often they sold above market value, and average odometer
5. Total selling price by year, seller, and make
6. Condition range vs market-value performance

---

## Power BI Dashboard

The clean table was connected to Power BI and four visuals were built:

- **Cars sold by month** — line chart showing seasonality (clear peaks in February and June, dips in April and July).
- **Body type by state** — stacked bar; sedans dominate sales across every top state.
- **Transmission vs average price** — automatic and manual sell for almost the same average price (about $13.7K vs $13.6K), so transmission has little effect on price in this data.
- **Average price vs average odometer by state** — scatter plot showing the expected trend: states with higher average mileage have lower average prices.

---

## Key Findings

- Higher average mileage lines up with lower average selling price across states.
- Transmission type barely moves the average selling price.
- Sedans are the top-selling body type in every major state.
- Sales volume follows a seasonal pattern rather than being flat across the year.

---

## Known Limitations

- Rows with missing make or model were deleted, not recovered.
- A small number of rows had data that appeared shifted between columns (for example, numbers in the state field); these were routed to "Unknown".
- Blank transmission values were filled, and blank condition values were set to NULL rather than estimated.

---

## Files

- `Car_Sales_Cleaning_Final.sql` — full cleaning pipeline and the six business-question queries
- `dashboard.png` — screenshot of the Power BI dashboard
- `Car_Sales.pbix` — the Power BI file (open with Power BI Desktop)
