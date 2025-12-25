USE [Analizy]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[sp_CreateCalendarTable]
    @start_date date, -- start date from which the calendar is generated
    @for_years int, -- the number of years for which the calendar is generated
    @final_table nvarchar(255) -- the name of the destination table where the calendar will be saved
AS
BEGIN
    -- setting the isolation level and disabling automatic line reports
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
    SET NOCOUNT ON
    SET DATEFIRST 1; -- the first day of week is monday

/*
    DECLARE @start_date date = '2010-01-01'
    DECLARE @for_years int = 20
    DECLARE @final_table nvarchar(255) = 'JHO_TB_Kalendar'
*/

-- EXEC [dbo].[sp_CreateCalendarTable] '2010-01-01', 20, 'JHO_TB_Kalendar'

-- calculating the end date
DECLARE @end_date date;
SET @end_date = DATEADD(YEAR, @for_years, @start_date);

-- temporary table for holidays
DROP TABLE IF EXISTS #holidays;

CREATE TABLE #holidays (
    holiday_month int,
    holiday_day int,
    holiday_name nvarchar(255),
    date_from date,
    date_to date
);

-- insert national holidays in the Czech Republic
INSERT INTO #holidays VALUES
    (1, 1, 'Restoration Day of the Independent Czech State', '1952-01-01', NULL), -- Den obnovy samostatn�ho �esk�ho st�tu
    (5, 1, 'Labour Day', '1952-01-01', NULL), -- Sv�tek pr�ce
    (5, 8, 'Victory Day', '1990-05-11', NULL), -- Den v�t�zstv�
    (5, 9, 'Victory Day', '1952-01-01', '1990-05-10'), -- Den v�t�zstv�
    (7, 5, 'Saints Cyril and Methodius Day', '1990-05-10', NULL), -- Den slovansk�ch v�rozv�st� Cyrila a Metod�je
    (7, 6, 'Jan Hus Day', '1990-05-18', NULL), -- Den up�len� mistra Jana Husa
    (9, 28, 'Statehood Day', '2000-08-09', NULL), -- Den �esk� st�tnosti - zavra�d�n� kn�ete V�clava
    (10, 28, 'Independent Czechoslovak State Day', '1988-09-21', NULL), -- Den vzniku samostatn�ho �eskoslovensk�ho st�tu
    (11, 17, 'Struggle for Freedom and Democracy Day', '2000-08-09', NULL), -- Den boje za svobodu a demokracii a Mezin�rodn� den studentstva
    (12, 24, 'Christmas Eve', '1990-05-10', NULL), -- �t�dr� den
    (12, 25, 'Christmas Day', '1990-05-10', NULL), -- 1. sv�tek v�no�n�
    (12, 26, 'Second Day of Christmas', '1990-05-10', NULL) -- 2. sv�tek v�no�n�

-- temporary table for Easter holidays
DROP TABLE IF EXISTS #easters;

CREATE TABLE #easters (
    easter_day int,
    easter_name nvarchar(255),
    date_from date,
    date_to date
);

INSERT INTO #easters VALUES
    (5, 'Good Friday', '2015-12-21', NULL), -- Velk� p�tek
    (1, 'Easter Monday', '1952-01-01', NULL) -- Velikono�n� pond�l� 

-- temporary table for generated calendar
DROP TABLE IF EXISTS #calendar;

CREATE TABLE #calendar (
    id int identity(1, 1) not null PRIMARY KEY,
    date_key AS CONVERT(int, CONVERT(char(8), full_date, 112)),
    full_date date,
    y AS DATEPART(YEAR, full_date),
    m AS DATEPART(MONTH, full_date),
    d AS DATEPART(DAY, full_date) ,
    day_suffix char(2),
    year_month AS CONVERT(char(7), full_date, 120),
    wkd AS DATEPART(WEEKDAY, full_date),
    wkd_name AS DATENAME(WEEKDAY, full_date),
    month_name AS DATENAME(MONTH, full_date),
    q AS DATEPART(QUARTER, full_date),
    year_quarter nvarchar(8),
    day_year AS DATEPART(DAYOFYEAR, full_date),
    w AS DATEPART(WEEK, full_date),
    iso_w AS DATEPART(ISO_WEEK, full_date),
    week_month int,
    is_weekend int,
    is_weekday int,
    previous_weekday date,
    next_weekday date,
    is_holiday int DEFAULT 0,
    holiday_name nvarchar(255),
    is_workday int DEFAULT 1,
    workday_id int,
    workday_date date,
    workday_number int,
    pwd date, -- previous_workday
    nwd date, -- next workday
    first_workday_in_month date,
    last_workday_in_month date,
    first_day_year date,
    first_day_quarter date,
    first_day_month date,
    first_day_week date,
    last_day_year date,
    last_day_quarter date,
    last_day_month date,
    last_day_week date,
    previous_day AS DATEADD(DAY, -1, full_date),
    next_day AS DATEADD(DAY, +1, full_date),
    previous_year_month AS CONVERT(char(7), DATEADD(MONTH, -1, full_date), 120),
    next_year_month AS CONVERT(char(7), DATEADD(MONTH, +1, full_date), 120),
    previous_quarter AS DATEPART(QUARTER, DATEADD(QUARTER, -1, full_date)),
    next_quarter AS DATEPART(QUARTER, DATEADD(QUARTER, +1, full_date)),
    previous_year AS DATEPART(YEAR, DATEADD(YEAR, -1, full_date)),
    next_year AS DATEPART(YEAR, DATEADD(YEAR, +1, full_date)),
    is_today int,
    is_report_day int,
    is_current_week int,
    is_current_month int,
    is_current_quarter int,
    is_current_year int,
    created AS GETDATE()
);

-- calendar days generation
WHILE @start_date < @end_date
    BEGIN
        INSERT INTO #calendar (full_date)
        VALUES (@start_date);

        SET @start_date = DATEADD(dd, 1, @start_date);
    END;

-- updating calendar data
UPDATE #calendar
SET
    day_suffix = CASE
                    WHEN d IN (1, 21, 31) THEN 'st'
                    WHEN d IN (2, 22) THEN 'nd'
                    WHEN d IN (3, 23) THEN 'rd'
                    ELSE 'th'
                END,
    year_quarter = CONCAT(CONVERT(char(4), y), '-', 
                            CASE q
                                WHEN 1 THEN 'Q1'
                                WHEN 2 THEN 'Q2'
                                WHEN 3 THEN 'Q3'
                                WHEN 4 THEN 'Q4'
                            END),
    is_weekend = CASE WHEN wkd IN (6, 7) THEN 1 ELSE 0 END,
    is_weekday = CASE WHEN wkd NOT IN (6, 7) THEN 1 ELSE 0 END,
    previous_weekday =  CASE
                            WHEN wkd = 1 THEN DATEADD(DAY, -3, full_date)
                            WHEN wkd = 7 THEN DATEADD(DAY, -2, full_date)
                            ELSE DATEADD(DAY, - 1, full_date)
                        END,
    next_weekday =  CASE
                        WHEN wkd = 5 THEN DATEADD(DAY, +3, full_date)
                        WHEN wkd = 6 THEN DATEADD(DAY, +2, full_date)
                        ELSE DATEADD(DAY, +1, full_date)
                    END;

UPDATE calendar
SET
    calendar.week_month = to_update.week_month,
    calendar.first_day_year = to_update.first_day_year,
    calendar.first_day_quarter = to_update.first_day_quarter,
    calendar.first_day_month = to_update.first_day_month,
    calendar.first_day_week = to_update.first_day_week,
    calendar.last_day_year = to_update.last_day_year,
    calendar.last_day_quarter = to_update.last_day_quarter,
    calendar.last_day_month = to_update.last_day_month,
    calendar.last_day_week = to_update.last_day_week
FROM #calendar AS calendar
INNER JOIN (
            SELECT
                date_key,

                DENSE_RANK() OVER (PARTITION BY y, m ORDER BY w) AS week_month,

                MIN(full_date) OVER (PARTITION BY y) AS first_day_year,
                MIN(full_date) OVER (PARTITION BY y, q) AS first_day_quarter,
                MIN(full_date) OVER (PARTITION BY y, m) AS first_day_month,
                MIN(full_date) OVER (PARTITION BY y, w) AS first_day_week,

                MAX(full_date) OVER (PARTITION BY y) AS last_day_year,
                MAX(full_date) OVER (PARTITION BY y, q) AS last_day_quarter,
                MAX(full_date) OVER (PARTITION BY y, m) AS last_day_month,
                MAX(full_date) OVER (PARTITION BY y, w) AS last_day_week

            FROM #calendar
) AS to_update ON to_update.date_key = calendar.date_key;

-- Marking of holidays
UPDATE calendar
SET
    is_holiday = 1,
    holiday_name = holidays.holiday_name
FROM #calendar AS calendar
INNER JOIN #holidays AS holidays
    ON holidays.holiday_day = calendar.d
        AND holidays.holiday_month = calendar.m
        AND calendar.full_date BETWEEN holidays.date_from AND ISNULL(holidays.date_to, @end_date)

UPDATE calendar
SET
    is_holiday = 1,
    calendar.holiday_name = easter_name
FROM #calendar AS calendar
INNER JOIN (
            SELECT DISTINCT
                DATEADD(DAY, +1, Analizy.[dbo].[JHO_FN_Calculate_easter] (y)) AS easter_holiday,
                easter_name,
                CASE
                    WHEN DATEADD(DAY, +1, Analizy.[dbo].[JHO_FN_Calculate_easter] (y)) BETWEEN date_from AND ISNULL(date_to, @end_date) THEN 1
                    ELSE 0
                END AS include_in_calendar
            FROM #calendar
            INNER JOIN #easters ON easter_day = 1
            
            UNION ALL
            
            SELECT DISTINCT
                DATEADD(DAY, -2, Analizy.[dbo].[JHO_FN_Calculate_easter] (y)) AS easter_holiday,
                easter_name,
                CASE
                    WHEN DATEADD(DAY, -2, Analizy.[dbo].[JHO_FN_Calculate_easter] (y)) BETWEEN date_from AND ISNULL(date_to, @end_date) THEN 1
                    ELSE 0
                END AS include_in_calendar
            FROM #calendar
            INNER JOIN #easters ON easter_day = 5
            ) AS easters ON easters.easter_holiday = calendar.full_date
                            AND easters.include_in_calendar = 1;

-- marking working days
UPDATE #calendar
SET
    is_workday = 0
WHERE
        is_weekend = 1
    OR is_holiday = 1;

DROP TABLE IF EXISTS #workdays;

SELECT
    date_key,
    full_date,
    year_month,
    ROW_NUMBER() OVER(ORDER BY full_date ASC) AS workday_id,
    ROW_NUMBER() OVER(PARTITION BY year_month ORDER BY full_date ASC) AS day_order,
    ROW_NUMBER() OVER(ORDER BY full_date ASC) - 1 AS pwd_id,
    ROW_NUMBER() OVER(ORDER BY full_date ASC) + 1 AS nwd_id
INTO --SELECT * FROM 
#workdays
FROM #calendar
WHERE
    is_workday = 1;

DROP TABLE IF EXISTS #workdays_months;

SELECT
    year_month,
    MIN(workday_id) AS id_min,
    MAX(workday_id) AS id_max,
    MIN(full_date) AS date_min,
    MAX(full_date) AS date_max
INTO --SELECT * FROM 
#workdays_months
FROM #workdays
GROUP BY
    year_month;


UPDATE calendar
SET
    calendar.workday_ID =   CASE
                                WHEN workdays.workday_id IS NOT NULL THEN workdays.workday_id
                                WHEN calendar.full_date < date_min THEN id_min
                                WHEN calendar.full_date > date_max THEN id_max
                            END 
FROM #calendar AS calendar
LEFT JOIN #workdays AS workdays ON workdays.date_key = calendar.date_key
LEFT JOIN #workdays_months AS wm ON wm.year_month = calendar.year_month;

DECLARE
    @counter int,
    @max_counter int;

SELECT
    @counter = MIN(id),
    @max_counter = MAX(id)
FROM #calendar;

WHILE @counter <= @max_counter
    BEGIN

        DECLARE @workday_id int = (
            SELECT workday_id
            FROM #calendar
            WHERE
                id = @counter
        )

        IF @workday_id IS NULL
            BEGIN

                DECLARE @previous_id int = @counter - 1

                WHILE @workday_id IS NULL
                    BEGIN
                        SELECT
                            @workday_id = workday_id
                        FROM #calendar
                        WHERE
                            id = @previous_id

                        SET @previous_id = @previous_id - 1
                    END

                UPDATE #calendar
                SET
                    workday_id = @workday_id
                WHERE
                    id = @counter

                SET @counter = @counter + 1

            END

        ELSE
            BEGIN

                SET @counter = @counter + 1

            END

    END

UPDATE calendar
SET
    calendar.workday_date = workdays.full_date,
    calendar.workday_number = workdays.day_order,
    calendar.pwd = pwd.full_date,
    calendar.nwd = nwd.full_date,
    calendar.first_workday_in_month = wd_months.date_min,
    calendar.last_workday_in_month = wd_months.date_max
FROM #calendar AS calendar
INNER JOIN #workdays AS workdays ON workdays.workday_id = calendar.workday_id
LEFT JOIN #workdays AS pwd ON pwd.workday_id = workdays.pwd_id
LEFT JOIN #workdays AS nwd ON nwd.workday_id = workdays.nwd_id
LEFT JOIN #workdays_months AS wd_months ON wd_months.year_month = calendar.year_month;

-- get missing values for PWD and NWD

DECLARE @is_match int;

-- get pwd from not generated year
SET @is_match = 0
DECLARE @fdy date = (SELECT MIN(first_day_year) FROM #calendar);
DECLARE @pwd date = DATEADD(day, -1, @fdy)


WHILE @is_match = 0
    BEGIN
        IF DATEPART(WEEKDAY, @pwd) IN (6, 7)
            BEGIN
                SET @pwd = DATEADD(day, -1, @pwd)
            END

        ELSE
            BEGIN
                SET @is_match = 1
            END
    END

UPDATE #calendar
SET
    pwd = @pwd
WHERE
    pwd IS NULL;

-- get nwd from not generated year
SET @is_match = 0
DECLARE @ldy date = (SELECT MAX(last_day_year) FROM #calendar);
DECLARE @nwd date = DATEADD(day, +2, @ldy) -- exclude 01.01.

WHILE @is_match = 0
    BEGIN
        IF DATEPART(WEEKDAY, @nwd) IN (6, 7)
            BEGIN
                SET @nwd = DATEADD(day, +1, @nwd)
            END

        ELSE
            BEGIN
                SET @is_match = 1
            END
    END

UPDATE #calendar
SET
    nwd = @nwd
WHERE
    nwd IS NULL;

DECLARE @stop int = 0
DECLARE @date date = @end_date

WHILE @stop = 0
    BEGIN

        DECLARE @next_date date = DATEADD(DAY, +1, @date)
        DECLARE @is_weekend int =   CASE
                                        WHEN DATEPART(WEEKDAY, @next_date) IN (6, 7) THEN 1
                                        ELSE 0
                                    END
        DECLARE @is_holiday int = (
                                    SELECT DISTINCT 1
                                    FROM #holidays
                                    WHERE
                                            holiday_month = DATEPART(MONTH, @next_date)
                                        AND holiday_day = DATEPART(DAY, @next_date)
                                        AND @next_date BETWEEN date_from AND ISNULL(date_to, @end_date))

        IF  @is_weekend = 1 OR  @is_holiday = 1
            BEGIN
                SET @date = @next_date
            END

        ELSE
            BEGIN
                UPDATE #calendar
                SET
                    nwd = @next_date
                WHERE
                    nwd IS NULL;

                SET @stop = 1;
            END
    END

-- marking today, current week, current month, current quarter and current year
UPDATE #calendar -- set default values
SET 
    is_today = 0,
    is_current_week = 0,
    is_current_month = 0,
    is_current_quarter = 0,
    is_current_year = 0;

UPDATE #calendar
SET
    is_today = CASE
                    WHEN full_date = CONVERT(date, GETDATE()) THEN 1
                    ELSE 0
                END,
    is_current_week = CASE
                            WHEN w = DATEPART(WEEK, GETDATE()) AND y = DATEPART(YEAR, GETDATE()) THEN 1
                            ELSE 0
                        END,
    is_current_month = CASE
                            WHEN m = DATEPART(MONTH, GETDATE()) AND y = DATEPART(YEAR, GETDATE()) THEN 1
                            ELSE 0
                        END,
    is_current_quarter = CASE
                            WHEN q = DATEPART(QUARTER, GETDATE()) AND y = DATEPART(YEAR, GETDATE()) THEN 1
                            ELSE 0
                        END,
    is_current_year = CASE
                            WHEN y = DATEPART(YEAR, GETDATE()) THEN 1
                            ELSE 0
                        END;

-- marking current report day (= previous workday)
UPDATE #calendar -- set default value
SET
    is_report_day = 0;

UPDATE #calendar
SET
    is_report_day = 1
WHERE
        workday_date = (
                        SELECT
                            pwd
                        FROM #calendar
                        WHERE
                            full_date = CONVERT(date , GETDATE())
                        );

-- inserting the results into the target table
DECLARE @sql nvarchar(MAX);
SET @sql = '
            DROP TABLE IF EXISTS ' + QUOTENAME(@final_table) + ';
            
            SELECT
            *
            INTO ' + QUOTENAME(@final_table) + '
            FROM #calendar;
            ';
EXEC (@sql);


END