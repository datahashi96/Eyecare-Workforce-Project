
/*
===============================================================================
Quality Checks: Gold Layer
===============================================================================
Purpose:
    Confirms gold.phn_eye_care_access is complete, joined correctly and
    produces sensible, verified metrics.

Summary of findings:
    - 31 rows, 31 distinct PHN codes (no duplicates from joins)
    - No NULLs in population or ophthalmologist columns: every PHN joined
    - Totals reconcile to silver and source:
        optometrists 6,267 (AIHW 2023)
        ophthalmologists 1,004 (AIHW 2023)
        population 26,643,901 (ABS 2023 estimated resident population)
    - Sensible ranges per 100,000 population:
        optometrists 12.4 - 36.0
        ophthalmologists 0.0 - 8.6 (0.0 = Western Queensland)
    - Western Queensland (PHN305) is the only row with no_ophthal = 1;
      its referral ratio and rank are NULL as intended
    - Manual spot check, South Eastern Melbourne (PHN203):
        365 / 1,649,721 x 100,000 = 22.12, rounds to 22.1, matches table

Conclusion:
    Gold table verified and ready for analysis and Power BI.
===============================================================================
*/

SELECT *
FROM gold.phn_eye_care_access

SELECT COUNT(*)
FROM gold.phn_eye_care_access -- 31, matches PHN total

SELECT COUNT(DISTINCT phn_code)
FROM gold.phn_eye_care_access -- 31, no duplicate PHN

SELECT *
FROM gold.phn_eye_care_access -- 0 rows, every PHN joined
WHERE total_popn IS NULL or ophthal_number IS NULL

SELECT SUM(optom_number) -- 6267 Optometrists
FROM gold.phn_eye_care_access

SELECT SUM(ophthal_number) -- 1004 Ophthalmologists
FROM gold.phn_eye_care_access


SELECT SUM(total_popn) -- 26,643,901 2023 Population
FROM gold.phn_eye_care_access

SELECT
	MIN(optom_per_100k),
	MAX(optom_per_100k),
	MIN(ophthal_per_100k),
	MAX(ophthal_per_100k)
FROM gold.phn_eye_care_access -- optometrists 12.4 - 36, ophthalmologists 0 - 8.6 Sensibile ranges for optom and ophthals per 100k population

SELECT *
FROM gold.phn_eye_care_access
WHERE no_ophthal = 1

SELECT *
FROM gold.phn_eye_care_access
WHERE phn_code = 'PHN203' -- calculate manually, 365/1649721 * 100000 = 22.12 which rounds to 22.1 and matches optom_per_100k
