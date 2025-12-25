USE Analizy

GO

IF OBJECT_ID (N'[dbo].[JHO_FN_Calculate_easter]', N'FN') IS NOT NULL  
   DROP FUNCTION [dbo].[JHO_FN_Calculate_easter]
GO

CREATE FUNCTION dbo.JHO_FN_Calculate_easter (@yy int)

RETURNS date

AS BEGIN 
    -- variables for intermediate calculations
    DECLARE
        @a int,                 -- Year modulo 19
        @b int,                 -- Year modulo 4
        @c int,                 -- Year modulo 7
        @k int,                 -- Century (yy / 100)
        @p int,                 -- Century correction
        @q int,                 -- Leap century correction
        @m int,                 -- Golden number (lunar cycle correction)
        @n int,                 -- Week correction
        @d int,                 -- Intermediate calculation for date
        @e int,                 -- Day of the week correction
        @date_of_easter date,   -- Day of Easter
        @day_of_easter int,     -- Month of Easter (March or April)
        @month_of_easter int;   -- Resulting date of Easter
 	
    -- Calculations using the algorithm for calculating Easter (Gaussian algorithm)
	SET @a = @yy % 19;                              -- Calculation of the cycle for the lunar year
	SET @b = @yy % 4;                               -- Calculation of the rest of the year modulo 4
	SET @c = @yy % 7;                               -- Calculation of the rest of the year modulo 7
	SET @k = FLOOR(@yy / 100);                      -- Century calculation
	SET @p = FLOOR((13 + 8 * @k) / 25);             -- Century correction by leap rule
	SET @q = FLOOR(@k / 4);                         -- Leap century correction
	SET @m = (15 - @p + @k - @q) % 30;              -- Calculation of Easter shift based on the lunar cycle
	SET @n = (4 + @k - @q) % 7;                     -- Day of the week correction
	SET @d = (19 * @a + @m) % 30;                   -- Intermediate calculation of Easter day
	SET @e = (2 * @b + 4 * @c + 6 * @d + @n) % 7;   -- Day of the week calculation

    -- Calculation of the day and month of Easter
	SET @day_of_easter = 22 + @d + @e;              -- Starting day of Easter in March
	SET @month_of_easter = 3;                       -- Default month is March

    -- If the day exceeds 31 (i.e. Easter falls in April)
	IF @day_of_easter > 31
        BEGIN
            SET @day_of_easter = @d + @e - 9;       -- Convert day to April
            SET @month_of_easter = 4;
	    END;

    -- Correction of special cases (exceptions in Gaussian algorithm)
	IF @d = 29 AND @e = 6
        BEGIN
		    SET @day_of_easter = 19;                -- Special case for d = 29, e = 6
	    END;

	IF @d = 28 AND @e = 6 AND (11 * @m + 11) % 30 < 19
        BEGIN
		    SET @day_of_easter = 18;                -- Special case for d = 28, e = 6
	    END;

    -- Constructing the date of Easter
	SET @date_of_easter = DATEFROMPARTS(@yy, @month_of_easter, @day_of_easter);

    -- Returning the resulting date
	RETURN @date_of_easter;

END