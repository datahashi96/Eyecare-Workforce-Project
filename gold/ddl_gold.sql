/*
===============================================================================
DDL Script: Create and Load Gold Table
===============================================================================
Purpose:
    Creates the gold reporting table by joining the three silver tables and
    adding workforce access metrics. One row per PHN, ready for analysis
    and Power BI.

Table:
    gold.phn_eye_care_access

Source tables (joined on phn_code):
    silver.optometrist_phn
    silver.ophthalmologist_phn
    silver.population_phn

Derived columns:
    optom_per_100k - optometrists per 100,000 total population
    ophthal_per_100k - ophthalmologists per 100,000 total population
    over65_optom_per_100k - optometrists per 100,000 people aged 65+
    over65_ophthal_per_100k - ophthalmologists per 100,000 people aged 65+
    ophthal_referral_pressure - optometrists per ophthalmologist
    rank_referral_pressure - rank by referral pressure (1 = highest)
    no_ophthal - 1 where the PHN has no ophthalmologists

Design decisions:
    - Rates are calculated from headcounts, not AIHW FTE rates, because
      headcounts are never suppressed
    - Calculations multiply by a decimal before dividing (e.g. 100000.0)
      to avoid SQL Server integer division
    - NULLIF on ophthalmologist counts prevents divide-by-zero
    - Western Queensland (PHN305) has 0 ophthalmologists: its referral
      ratio and rank are NULL and no_ophthal = 1, so it is not shown as
      the "lowest pressure" PHN

Execution notes:
    Statements were run individually in order. The table was truncated
    manually before a reload to avoid duplicate rows.
===============================================================================
*/




CREATE SCHEMA gold
GO

CREATE TABLE gold.phn_eye_care_access (
	phn_name NVARCHAR(100),
	phn_code NVARCHAR(50),
	aus_state NVARCHAR(50),
	phn_type NVARCHAR(50),
	optom_number INT,
	optom_fte_rate DECIMAL(4,1),
	optom_rate_suppressed BIT,
	ophthal_number INT,
	ophthal_fte_rate DECIMAL(4,1),
	ophthal_rate_suppressed BIT,
	total_popn INT,
	age_above_65_number INT,
	age_above_65_percent DECIMAL(4,1),
	optom_per_100k DECIMAL (4,1),
	over65_optom_per_100k DECIMAL (4,1),
	ophthal_per_100k DECIMAL (4,1),
	over65_ophthal_per_100k DECIMAL (4,1),
	ophthal_referral_pressure DECIMAL (4,1),
	rank_referral_pressure INT,
	no_ophthal BIT
	)


INSERT INTO gold.phn_eye_care_access(
	phn_name, 
	phn_code,
	aus_state,
	phn_type,
	optom_number,
	optom_fte_rate,
	optom_rate_suppressed,
	ophthal_number,
	ophthal_fte_rate,
	ophthal_rate_suppressed,
	total_popn,
	age_above_65_number,
	age_above_65_percent,
	optom_per_100k,
	over65_optom_per_100k,
	ophthal_per_100k,
	over65_ophthal_per_100k,
	ophthal_referral_pressure,
	rank_referral_pressure,
	no_ophthal
	)
SELECT 
	ot.phn_name,
	ot.phn_code,
	ot.aus_state,
	ot.phn_type,
	ot.optom_number,
	ot.optom_fte_rate,
	ot.optom_rate_suppressed,
	oh.ophthal_number,
	oh.ophthal_fte_rate,
	oh.ophthal_rate_suppressed,
	op.total_popn,
	op.age_above_65_number,
	op.age_above_65_percent,
	ROUND(CAST(ot.optom_number * 100000.0 / op.total_popn AS DECIMAL(6,1)),1) as optom_per_100k,
	ROUND(CAST(ot.optom_number * 100000.0 / op.age_above_65_number AS DECIMAL(6,1)),1) as over65_optom_per_100k,
	ROUND(CAST(oh.ophthal_number * 100000.0 / op.total_popn AS DECIMAL(6,1)),1)  as ophthal_per_100k,
	ROUND(CAST(oh.ophthal_number * 100000.0 / op.age_above_65_number AS DECIMAL(6,1)),1)  as over65_ophthal_per_100k,
	CAST(ot.optom_number * 1.0/NULLIF(oh.ophthal_number,0) as DECIMAL(6,1)) as ophthal_referral_pressure,
	CASE WHEN oh.ophthal_number = 0 THEN NULL ELSE RANK () OVER (ORDER BY CAST(ot.optom_number*1.0/NULLIF(oh.ophthal_number,0) as DECIMAL(6,1)) desc) END as rank_referral_pressure,
	CASE WHEN oh.ophthal_number = 0 THEN 1 ELSE 0 END as no_ophthal
FROM silver.optometrist_phn as ot
LEFT JOIN silver.ophthalmologist_phn as oh
ON ot.phn_code = oh.phn_code
LEFT JOIN silver.population_phn as op
ON ot.phn_code = op.phn_code
