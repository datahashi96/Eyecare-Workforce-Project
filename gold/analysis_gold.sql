/*
===============================================================================
Analysis: Eye Care Workforce Access by PHN
===============================================================================
Purpose:
    Answers the project question: where are optometrists and
    ophthalmologists most unevenly spread, and where is referral
    pressure highest?

Source:
    gold.phn_eye_care_access (one row per PHN, 31 rows)

Queries:
    1. Top 10 PHNs by referral pressure (optometrists per ophthalmologist)
    2. Top 10 PHNs with the lowest ophthalmologist access per 100,000
    3. Metro vs regional comparison (all ages and aged 65+)

Method:
    - PHN comparisons use the per-PHN rates from the gold table
    - Metro vs regional sums headcounts and populations first, then
      calculates rates, so larger PHNs are weighted correctly
      (averaging PHN rates would give small PHNs too much weight)

Key findings:
    - The top 7 PHNs for referral pressure are all regional
    - 9 of the 10 highest-pressure PHNs also have the lowest
      ophthalmologist access: pressure is driven by low specialist
      supply, not optometrist oversupply
    - Brisbane South is the exception: high pressure from high
      optometrist supply rather than low ophthalmologist supply
    - Western Queensland has no ophthalmologists at all (excluded
      from the ranking; the most extreme gap)
    - Ophthalmologists per 100,000 people: metro 4.5, regional 2.4
    - Ophthalmologists per 100,000 aged 65+: metro 29.5, regional 11.5
    - Regional Australia has 41% of people aged 65+ but only 22% of
      ophthalmologists

Limitations:
    - Single year (2023) snapshot
    - Headcount, not FTE or clinic hours
    - Counts are by where practitioners work, not where patients
      are seen; PHN averages hide variation within large regions
===============================================================================
*/

SELECT *
FROM gold.phn_eye_care_access


-- TOP 10 Referral Pressure
SELECT 
	phn_name,
	aus_state,
	phn_type,
	optom_per_100k,
	ophthal_per_100k,
	ophthal_referral_pressure,
	rank_referral_pressure
FROM gold.phn_eye_care_access
WHERE rank_referral_pressure > 0 AND rank_referral_pressure < 11
ORDER BY rank_referral_pressure asc
-- Top 7 are all Regional. Pressure driven by low ophthalmologist supply (1.3-2.6 per 100k). Not optometrist oversupply

-- Lowest Ophthalmologist Access (Top 10)
SELECT TOP 10
	phn_name,
	aus_state,
	phn_type,
	optom_per_100k,
	ophthal_per_100k,
	ophthal_referral_pressure,
	rank_referral_pressure
FROM gold.phn_eye_care_access
ORDER BY ophthal_per_100k ASC 
-- 9/10 overlap with top referral pressure. Pressure is driven by low ophthalmologist supply. 
-- Western Queensland is lowest. Brisbane South is the exception -- high pressure from high optometrist supply

-- Metro vs Regional
SELECT 
	SUM(optom_number) total_optom,
	SUM(ophthal_number) total_ophthal,
	SUM(total_popn) total_population,
	SUM(age_above_65_number) above_65_population,
	CAST(SUM(ophthal_number) * 100000.0/ SUM(total_popn) AS DECIMAL(6,1)) as ophthal_per_100k,
	CAST(SUM(ophthal_number) * 100000.0/ SUM(age_above_65_number)AS DECIMAL(6,1)) as ophthal_per_100k_over65,
	phn_type
FROM gold.phn_eye_care_access
GROUP BY phn_type
-- Metro: 787 ophthalmologists, 17.6M people (2.7M aged 65+)
-- Regional: 217 ophthalmologists, 9.1M people (1.9M aged 65+)
-- Ophthalmologists per 100k people: metro 4.5, regional 2.4 (regional about half)
-- Ophthalmologists per 100k aged 65+: metro 29.5, regional 11.5 (regional about 40%)
-- Finding: regional areas are older but have far fewer specialists per older person

