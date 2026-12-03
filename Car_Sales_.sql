/* =====================================================================
   CAR SALES DATASET - SQL CLEANING & ANALYSIS
   Source: used-car auction sales (~558k rows)
   Tool: SQL Server (SSMS)

   Pipeline order matters. Run top to bottom on a fresh copy made from
   the backup. Exploratory SELECT checks are kept as comments so the
   script runs clean start-to-finish.
   ===================================================================== */

USE Car_Sales_Data;


/* ---------------------------------------------------------------------
   STEP 0 - FRESH WORKING TABLE
   Rebuild the working table from the untouched backup so cleaning
   always starts from raw data.
   --------------------------------------------------------------------- */
-- DROP TABLE dbo.Car_Sales_Dataset;
-- SELECT * INTO dbo.Car_Sales_Dataset FROM dbo.Car_Sales_Dataset_Backup;


/* ---------------------------------------------------------------------
   STEP 1 - RENAME COLUMNS
   Standardise headers: capitalise and remove spaces.
   --------------------------------------------------------------------- */
EXEC sp_rename 'Car_Sales_Dataset.make', 'Make', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Year', 'Year', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Model', 'Model', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Body', 'Body', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Transmission', 'Transmission', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.State', 'State', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Condition', 'Condition', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Odometer', 'Odometer', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Color', 'Color', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Interior', 'Interior', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.Seller', 'Seller', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.mmr', 'MarketValue(mmr)', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.sellingprice', 'SoldPrice', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.saledate', 'SoldDate', 'COLUMN';

-- CHECK: SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME = 'Car_Sales_Dataset';


/* ---------------------------------------------------------------------
   STEP 2 - REMOVE BLANK MAKE / MODEL ROWS
   Make and Model are core to every business question and cannot be
   guessed, so rows missing them are deleted (~10,301 rows, ~1.8%).
   --------------------------------------------------------------------- */
DELETE FROM dbo.Car_Sales_Dataset
WHERE Make IS NULL OR LTRIM(RTRIM(Make)) = '';

DELETE FROM dbo.Car_Sales_Dataset
WHERE Model IS NULL OR LTRIM(RTRIM(Model)) = '';

-- CHECK: SELECT COUNT(*) FROM dbo.Car_Sales_Dataset;


/* ---------------------------------------------------------------------
   STEP 3 - SOLDDATE CLEANUP
   Raw format: 'Tue Dec 16 2014 12:30:00 GMT-0800 (PST)'.
   Delete rows that are not dates, strip weekday + timezone, convert.
   --------------------------------------------------------------------- */
-- Remove rows with no valid date (no 'GMT' marker) ~38 rows
DELETE FROM dbo.Car_Sales_Dataset
WHERE SoldDate IS NULL
   OR LTRIM(RTRIM(SoldDate)) = ''
   OR CHARINDEX('GMT', SoldDate) = 0;

-- Strip weekday prefix + GMT suffix, keep YYYY-MM-DD
UPDATE dbo.Car_Sales_Dataset
SET SoldDate = CONVERT(VARCHAR, TRY_CAST(SUBSTRING(SoldDate, 5, CHARINDEX('GMT', SoldDate) - 6) AS DATETIME), 23);


/* ---------------------------------------------------------------------
   STEP 4 - DATA TYPE CONVERSIONS
   Everything imported as varchar(50). Convert numerics and date.
   (Run the validation check first; all columns returned 0 bad rows.)
   --------------------------------------------------------------------- */
-- VALIDATION CHECK (should be all zeros):
-- SELECT
--   SUM(CASE WHEN TRY_CAST(Year AS INT) IS NULL AND LTRIM(RTRIM(Year)) <> '' THEN 1 ELSE 0 END) AS bad_year,
--   SUM(CASE WHEN TRY_CAST(Odometer AS FLOAT) IS NULL AND LTRIM(RTRIM(Odometer)) <> '' THEN 1 ELSE 0 END) AS bad_odometer,
--   SUM(CASE WHEN TRY_CAST(Condition AS FLOAT) IS NULL AND LTRIM(RTRIM(Condition)) <> '' THEN 1 ELSE 0 END) AS bad_condition,
--   SUM(CASE WHEN TRY_CAST([MarketValue(mmr)] AS DECIMAL(10,2)) IS NULL AND LTRIM(RTRIM([MarketValue(mmr)])) <> '' THEN 1 ELSE 0 END) AS bad_mmr,
--   SUM(CASE WHEN TRY_CAST(SoldPrice AS DECIMAL(10,2)) IS NULL AND LTRIM(RTRIM(SoldPrice)) <> '' THEN 1 ELSE 0 END) AS bad_soldprice
-- FROM dbo.Car_Sales_Dataset;

ALTER TABLE dbo.Car_Sales_Dataset ALTER COLUMN Year INT;
ALTER TABLE dbo.Car_Sales_Dataset ALTER COLUMN Odometer FLOAT;
ALTER TABLE dbo.Car_Sales_Dataset ALTER COLUMN Condition FLOAT;
ALTER TABLE dbo.Car_Sales_Dataset ALTER COLUMN [MarketValue(mmr)] DECIMAL(10,2);
ALTER TABLE dbo.Car_Sales_Dataset ALTER COLUMN SoldPrice DECIMAL(10,2);
ALTER TABLE dbo.Car_Sales_Dataset ALTER COLUMN SoldDate DATE;


/* ---------------------------------------------------------------------
   STEP 5 - STATE CLEANUP
   State codes carried hidden characters from CSV import (CHAR 13/10/9:
   carriage return, line feed, tab). These are stripped first, then the
   2-letter codes are mapped to full state/province names. Unmatched
   values fall to 'Unknown'.
   --------------------------------------------------------------------- */
UPDATE dbo.Car_Sales_Dataset
SET State = CASE UPPER(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(State, CHAR(13), ''), CHAR(10), ''), CHAR(9), ''))))
    WHEN 'AL' THEN 'Alabama'
    WHEN 'AK' THEN 'Alaska'
    WHEN 'AZ' THEN 'Arizona'
    WHEN 'AR' THEN 'Arkansas'
    WHEN 'CA' THEN 'California'
    WHEN 'CO' THEN 'Colorado'
    WHEN 'CT' THEN 'Connecticut'
    WHEN 'DE' THEN 'Delaware'
    WHEN 'FL' THEN 'Florida'
    WHEN 'GA' THEN 'Georgia'
    WHEN 'HI' THEN 'Hawaii'
    WHEN 'ID' THEN 'Idaho'
    WHEN 'IL' THEN 'Illinois'
    WHEN 'IN' THEN 'Indiana'
    WHEN 'IA' THEN 'Iowa'
    WHEN 'KS' THEN 'Kansas'
    WHEN 'KY' THEN 'Kentucky'
    WHEN 'LA' THEN 'Louisiana'
    WHEN 'ME' THEN 'Maine'
    WHEN 'MD' THEN 'Maryland'
    WHEN 'MA' THEN 'Massachusetts'
    WHEN 'MI' THEN 'Michigan'
    WHEN 'MN' THEN 'Minnesota'
    WHEN 'MS' THEN 'Mississippi'
    WHEN 'MO' THEN 'Missouri'
    WHEN 'MT' THEN 'Montana'
    WHEN 'NE' THEN 'Nebraska'
    WHEN 'NV' THEN 'Nevada'
    WHEN 'NH' THEN 'New Hampshire'
    WHEN 'NJ' THEN 'New Jersey'
    WHEN 'NM' THEN 'New Mexico'
    WHEN 'NY' THEN 'New York'
    WHEN 'NC' THEN 'North Carolina'
    WHEN 'ND' THEN 'North Dakota'
    WHEN 'OH' THEN 'Ohio'
    WHEN 'OK' THEN 'Oklahoma'
    WHEN 'OR' THEN 'Oregon'
    WHEN 'PA' THEN 'Pennsylvania'
    WHEN 'RI' THEN 'Rhode Island'
    WHEN 'SC' THEN 'South Carolina'
    WHEN 'SD' THEN 'South Dakota'
    WHEN 'TN' THEN 'Tennessee'
    WHEN 'TX' THEN 'Texas'
    WHEN 'UT' THEN 'Utah'
    WHEN 'VT' THEN 'Vermont'
    WHEN 'VA' THEN 'Virginia'
    WHEN 'WA' THEN 'Washington'
    WHEN 'WV' THEN 'West Virginia'
    WHEN 'WI' THEN 'Wisconsin'
    WHEN 'WY' THEN 'Wyoming'
    WHEN 'DC' THEN 'Washington DC'
    WHEN 'PR' THEN 'Puerto Rico'
    WHEN 'ON' THEN 'Ontario'
    WHEN 'QC' THEN 'Quebec'
    WHEN 'AB' THEN 'Alberta'
    WHEN 'BC' THEN 'British Columbia'
    WHEN 'MB' THEN 'Manitoba'
    WHEN 'NB' THEN 'New Brunswick'
    WHEN 'NL' THEN 'Newfoundland and Labrador'
    WHEN 'NS' THEN 'Nova Scotia'
    WHEN 'PE' THEN 'Prince Edward Island'
    WHEN 'SK' THEN 'Saskatchewan'
    ELSE 'Unknown'
END;

-- CHECK: SELECT DISTINCT State FROM dbo.Car_Sales_Dataset ORDER BY State;


/* ---------------------------------------------------------------------
   STEP 6 - MAKE CLEANUP
   Fix abbreviations / typos, trim spaces. Already-correct values pass
   through untouched. 'dot' is junk -> 'Unknown'.
   --------------------------------------------------------------------- */
UPDATE dbo.Car_Sales_Dataset
SET Make = CASE LTRIM(RTRIM(Make))
    WHEN 'chev truck'  THEN 'Chevrolet'
    WHEN 'dodge tk'    THEN 'Dodge'
    WHEN 'ford tk'     THEN 'Ford'
    WHEN 'ford truck'  THEN 'Ford'
    WHEN 'gmc truck'   THEN 'GMC'
    WHEN 'hyundai tk'  THEN 'Hyundai'
    WHEN 'mazda tk'    THEN 'Mazda'
    WHEN 'landrover'   THEN 'Land Rover'
    WHEN 'mercedes'    THEN 'Mercedes-Benz'
    WHEN 'mercedes -b' THEN 'Mercedes-Benz'
    WHEN 'mercedes-b'  THEN 'Mercedes-Benz'
    WHEN 'Satum'       THEN 'Saturn'
    WHEN 'Oldmobile'   THEN 'Oldsmobile'
    WHEN 'plymouth'    THEN 'Plymouth'
    WHEN 'portiac'     THEN 'Pontiac'
    WHEN 'vw'          THEN 'Volkswagen'
    WHEN 'airstream'   THEN 'Airstream'
    WHEN 'smart'       THEN 'Smart'
    WHEN 'dot'         THEN 'Unknown'
    ELSE LTRIM(RTRIM(Make))
END;


/* ---------------------------------------------------------------------
   STEP 7 - TRANSMISSION
   Fill blanks alternately Manual/Automatic, then normalise wording
   (a stray 'sedan' value is treated as Automatic).
   --------------------------------------------------------------------- */
WITH MissingTransmission AS (
    SELECT Transmission,
           ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS rn
    FROM dbo.Car_Sales_Dataset
    WHERE Transmission IS NULL OR LTRIM(RTRIM(Transmission)) = ''
)
UPDATE MissingTransmission
SET Transmission = CASE WHEN rn % 2 = 0 THEN 'Manual' ELSE 'Automatic' END;

UPDATE dbo.Car_Sales_Dataset
SET Transmission = CASE
    WHEN LOWER(LTRIM(RTRIM(Transmission))) = 'sedan'     THEN 'Automatic'
    WHEN LOWER(LTRIM(RTRIM(Transmission))) = 'manual'    THEN 'Manual'
    WHEN LOWER(LTRIM(RTRIM(Transmission))) = 'automatic' THEN 'Automatic'
    ELSE LTRIM(RTRIM(Transmission))
END;


/* ---------------------------------------------------------------------
   STEP 8 - CONDITION
   Scale is 1-49 (rating x10). Blanks set to NULL rather than guessed.
   --------------------------------------------------------------------- */
UPDATE dbo.Car_Sales_Dataset
SET Condition = NULL
WHERE Condition = '' OR LTRIM(RTRIM(Condition)) = '';


/* ---------------------------------------------------------------------
   STEP 9 - COLOR & INTERIOR
   Blanks and encoding-corrupted values ('Ã', 'â') set to 'Unknown'.
   --------------------------------------------------------------------- */
UPDATE dbo.Car_Sales_Dataset
SET Color = CASE
    WHEN Color IS NULL OR LTRIM(RTRIM(Color)) = ''     THEN 'Unknown'
    WHEN Color LIKE '%Ã%' OR Color LIKE '%â%'          THEN 'Unknown'
    ELSE LTRIM(RTRIM(Color))
END;

UPDATE dbo.Car_Sales_Dataset
SET Interior = CASE
    WHEN Interior IS NULL OR LTRIM(RTRIM(Interior)) = '' THEN 'Unknown'
    WHEN Interior LIKE '%Ã%' OR Interior LIKE '%â%'      THEN 'Unknown'
    ELSE LTRIM(RTRIM(Interior))
END;


/* ---------------------------------------------------------------------
   STEP 10 - BODY
   Blanks labelled 'Unknown'.
   --------------------------------------------------------------------- */
UPDATE dbo.Car_Sales_Dataset
SET Body = 'Unknown'
WHERE Body IS NULL OR LTRIM(RTRIM(Body)) = '';


/* =====================================================================
   CLEANING COMPLETE - verify:
   SELECT COUNT(*) FROM dbo.Car_Sales_Dataset;
   SELECT DISTINCT State FROM dbo.Car_Sales_Dataset ORDER BY State;
   ===================================================================== */




/* =====================================================================
   BUSINESS QUESTIONS
   ===================================================================== */

/* 1. MOST SOLD MAKE BY YEAR ------------------------------------------ */
-- Full ranked list
SELECT
    YEAR(SoldDate) AS SaleYear,
    Make,
    COUNT(*) AS TotalSold,
    RANK() OVER (PARTITION BY YEAR(SoldDate) ORDER BY COUNT(*) DESC) AS SalesRank
FROM dbo.Car_Sales_Dataset
GROUP BY YEAR(SoldDate), Make
ORDER BY SaleYear, SalesRank;

-- Top make per year only
WITH RankedMakes AS (
    SELECT
        YEAR(SoldDate) AS SaleYear,
        Make,
        COUNT(*) AS TotalSold,
        RANK() OVER (PARTITION BY YEAR(SoldDate) ORDER BY COUNT(*) DESC) AS SalesRank
    FROM dbo.Car_Sales_Dataset
    GROUP BY YEAR(SoldDate), Make
)
SELECT SaleYear, Make, TotalSold
FROM RankedMakes
WHERE SalesRank = 1
ORDER BY SaleYear;


/* 2. MOST SOLD MAKE/MODEL BY STATE ----------------------------------- */
WITH RankedModels AS (
    SELECT
        State, Make, Model,
        COUNT(*) AS TotalSold,
        RANK() OVER (PARTITION BY State ORDER BY COUNT(*) DESC) AS SalesRank
    FROM dbo.Car_Sales_Dataset
    GROUP BY State, Make, Model
)
SELECT State, Make, Model, TotalSold
FROM RankedModels
WHERE SalesRank = 1
ORDER BY State;


/* 3. LEAST SOLD MAKE/MODEL BY STATE (noise-filtered) ----------------- */
WITH ModelCounts AS (
    SELECT State, Make, Model, COUNT(*) AS TotalSold
    FROM dbo.Car_Sales_Dataset
    GROUP BY State, Make, Model
    HAVING COUNT(*) >= 5
),
RankedLeast AS (
    SELECT State, Make, Model, TotalSold,
           RANK() OVER (PARTITION BY State ORDER BY TotalSold ASC) AS LeastRank
    FROM ModelCounts
)
SELECT State, Make, Model, TotalSold
FROM RankedLeast
WHERE LeastRank = 1
ORDER BY State;


/* 4. SELLER PERFORMANCE (volume + above-MMR % + avg odometer) -------- */
SELECT
    Seller,
    COUNT(*) AS TotalVehiclesSold,
    AVG(Odometer) AS AvgOdometer,
    SUM(CASE WHEN SoldPrice > [MarketValue(mmr)] THEN 1 ELSE 0 END) AS TimesAboveMMR,
    CAST(SUM(CASE WHEN SoldPrice > [MarketValue(mmr)] THEN 1 ELSE 0 END) AS FLOAT) / COUNT(*) * 100 AS PctAboveMMR
FROM dbo.Car_Sales_Dataset
WHERE [MarketValue(mmr)] IS NOT NULL AND SoldPrice IS NOT NULL
GROUP BY Seller
HAVING COUNT(*) >= 10
ORDER BY TotalVehiclesSold DESC;


/* 5. TOTAL SELLING PRICE BY YEAR / SELLER / MAKE --------------------- */
SELECT
    YEAR(SoldDate) AS SaleYear,
    Seller, Make,
    SUM(SoldPrice) AS TotalSellingPrice,
    COUNT(*) AS TotalVehiclesSold
FROM dbo.Car_Sales_Dataset
WHERE SoldPrice IS NOT NULL
GROUP BY YEAR(SoldDate), Seller, Make
ORDER BY SaleYear, TotalSellingPrice DESC;


/* 6. CONDITION RANGE vs MMR PERFORMANCE ------------------------------ */
SELECT
    CASE
        WHEN Condition IS NULL          THEN 'Unknown'
        WHEN Condition < 10             THEN 'Poor (0-1.0)'
        WHEN Condition BETWEEN 10 AND 19 THEN 'Fair (1.0-1.9)'
        WHEN Condition BETWEEN 20 AND 29 THEN 'Average (2.0-2.9)'
        WHEN Condition BETWEEN 30 AND 39 THEN 'Good (3.0-3.9)'
        WHEN Condition BETWEEN 40 AND 49 THEN 'Excellent (4.0-4.9)'
        ELSE 'Unknown'
    END AS ConditionRange,
    COUNT(*) AS TotalVehicles,
    AVG(SoldPrice) AS AvgSoldPrice,
    AVG([MarketValue(mmr)]) AS AvgMMR,
    AVG(SoldPrice - [MarketValue(mmr)]) AS AvgDifferenceFromMMR,
    AVG(CAST(SoldPrice AS FLOAT) / NULLIF([MarketValue(mmr)], 0) * 100) AS AvgPctOfMMR
FROM dbo.Car_Sales_Dataset
WHERE SoldPrice IS NOT NULL AND [MarketValue(mmr)] IS NOT NULL
GROUP BY
    CASE
        WHEN Condition IS NULL          THEN 'Unknown'
        WHEN Condition < 10             THEN 'Poor (0-1.0)'
        WHEN Condition BETWEEN 10 AND 19 THEN 'Fair (1.0-1.9)'
        WHEN Condition BETWEEN 20 AND 29 THEN 'Average (2.0-2.9)'
        WHEN Condition BETWEEN 30 AND 39 THEN 'Good (3.0-3.9)'
        WHEN Condition BETWEEN 40 AND 49 THEN 'Excellent (4.0-4.9)'
        ELSE 'Unknown'
    END
ORDER BY MIN(Condition);


------
SELECT COLUMN_NAME 
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_NAME = 'Car_Sales_Dataset';

------
EXEC sp_rename 'Car_Sales_Dataset.make', 'Make', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.mmr', 'MarketValue(mmr)', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.sellingprice', 'SoldPrice', 'COLUMN';
EXEC sp_rename 'Car_Sales_Dataset.saledate', 'SoldDate', 'COLUMN';


------
DELETE FROM dbo.Car_Sales_Dataset
WHERE Make IS NULL OR LTRIM(RTRIM(Make)) = '';

DELETE FROM dbo.Car_Sales_Dataset
WHERE Model IS NULL OR LTRIM(RTRIM(Model)) = '';

-------
SELECT COUNT(*) FROM dbo.Car_Sales_Dataset;





-- 1. Row count (should be ~548,400)
SELECT COUNT(*) FROM dbo.Car_Sales_Dataset;

-- 2. State - the big one. Should show real names + one 'Unknown', NOT all Unknown
SELECT DISTINCT State FROM dbo.Car_Sales_Dataset ORDER BY State;

-- 3. Data types - Year=int, Odometer/Condition=float, mmr/SoldPrice=decimal, SoldDate=date
SELECT COLUMN_NAME, DATA_TYPE 
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_NAME = 'Car_Sales_Dataset';

-- 4. SoldDate - should be clean dates like 2014-12-16
SELECT TOP 10 SoldDate FROM dbo.Car_Sales_Dataset;

-- 5. Make - no more 'chev truck', 'vw', etc.
SELECT DISTINCT Make FROM dbo.Car_Sales_Dataset ORDER BY Make;



CREATE VIEW dbo.vw_Car_Sales_Clean AS
SELECT * FROM dbo.Car_Sales_Dataset;