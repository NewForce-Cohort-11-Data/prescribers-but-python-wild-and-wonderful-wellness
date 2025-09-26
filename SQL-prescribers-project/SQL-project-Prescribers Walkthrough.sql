-- 1. a. Which prescriber had the highest total number of claims (totaled over all drugs)? Report the npi and the total number of claims.
SELECT
	 npi
	,SUM(total_claim_count) AS total_claims
FROM prescription
GROUP BY npi
ORDER BY total_claims DESC;
-- b. Repeat the above, but this time report the nppes_provider_first_name, nppes_provider_last_org_name, specialty_description, and the total number of claims.

SELECT
	nppes_provider_first_name
	,nppes_provider_last_org_name
	,specialty_description
	,SUM(total_claim_count) AS total_claims
FROM prescription
	INNER JOIN prescriber
	USING(npi)
GROUP BY nppes_provider_first_name
	,nppes_provider_last_org_name
	,specialty_description
ORDER BY total_claims DESC;

-- 2. a. Which specialty had the most total number of claims (totaled over all drugs)?

SELECT 
	specialty_description
	,SUM(total_claim_count) AS total_claims
FROM prescriber
INNER JOIN prescription 
USING (npi)
GROUP BY specialty_description
ORDER BY total_claims DESC;

-- b. Which specialty had the most total number of claims for opioids?
SELECT 
	specialty_description
	,SUM(total_claim_count) AS total_claims
FROM prescriber
INNER JOIN prescription
USING (npi)
INNER JOIN drug 
USING(drug_name)
WHERE opioid_drug_flag = 'Y'
GROUP BY specialty_description
ORDER BY total_claims DESC;

-- SELECT * FROM drug

-- c. Challenge Question: Are there any specialties that appear in the prescriber table that have no associated prescriptions in the prescription table?

SELECT 
	specialty_description
	,SUM(total_claim_count) AS total_claims
FROM prescriber
LEFT JOIN prescription 
USING (npi)
GROUP BY specialty_description
HAVING SUM(total_claim_count) IS NULL;


-- USING EXCEPT
SELECT
  specialty_description
FROM
  prescriber
EXCEPT
SELECT
  p.specialty_description
FROM
  prescriber AS p
  JOIN prescription AS rx USING (npi);


-- d. Difficult Bonus: Do not attempt until you have solved all other problems! For each specialty, report the percentage of total claims by that specialty which are for opioids. Which specialties have a high percentage of opioids?

SELECT
	specialty_description
	,ROUND((SUM(CASE WHEN opioid_drug_flag = 'Y' THEN total_claim_count END)/ 			 
     SUM(total_claim_count)), 2) * 100 		AS percent_opioid
FROM prescriber
LEFT JOIN prescription
USING(npi)
LEFT JOIN drug
USING (drug_name)
GROUP BY  specialty_description
ORDER BY percent_opioid DESC NULLS LAST;


-- USING CTE
WITH claims AS (
	SELECT
		specialty_description,
		COALESCE(SUM(CASE WHEN opioid_drug_flag = 'Y' THEN total_claim_count END), 0) AS opioid_claims,
		COALESCE(SUM(total_claim_count), 0) AS total_claims
	FROM prescriber
	LEFT JOIN prescription
		USING(npi)
	LEFT JOIN drug
		USING(drug_name)
	GROUP BY specialty_description
)
SELECT 
	specialty_description,
	CASE
		WHEN total_claims = 0 THEN 0
		ELSE ROUND(((opioid_claims / total_claims)*100), 2)
	END AS opioid_percentage
FROM claims
ORDER BY opioid_percentage DESC;


-- 3.a. Which drug (generic_name) had the highest total drug cost?
SELECT 
	generic_name
	, SUM(total_drug_cost)::MONEY AS total_cost
FROM drug
INNER JOIN prescription
USING(drug_name)
GROUP BY generic_name
ORDER BY total_cost DESC;


-- b. Which drug (generic_name) has the hightest total cost per day? Bonus: Round your cost per day column to 2 decimal places. Google ROUND to see how this works.

SELECT 
	generic_name
	, (SUM(total_drug_cost)/SUM(total_day_supply))::MONEY AS total_cost
FROM drug
INNER JOIN prescription
USING(drug_name)
GROUP BY generic_name
ORDER BY total_cost DESC;

-- 4.	a. For each drug in the drug table, return the drug name and then a column named 'drug_type' which says 'opioid' for drugs which have opioid_drug_flag = 'Y', says 'antibiotic' for those drugs which have antibiotic_drug_flag = 'Y', and says 'neither' for all other drugs. Hint: You may want to use a CASE expression for this. See https://www.postgresqltutorial.com/postgresql-tutorial/postgresql-case/
SELECT
	drug_name
	, CASE
			WHEN opioid_drug_flag = 'Y' THEN 'opioid'
			WHEN antibiotic_drug_flag = 'Y' THEN 'antibiotic'
			ELSE 'neither'
		END drug_type
FROM drug;
	

-- b. Building off of the query you wrote for part a, determine whether more was spent (total_drug_cost) on opioids or on antibiotics. Hint: Format the total costs as MONEY for easier comparision.

SELECT
		 CASE
			WHEN opioid_drug_flag = 'Y' THEN 'opioid'
			WHEN antibiotic_drug_flag = 'Y' THEN 'antibiotic'
			ELSE 'neither'
		END drug_type
	, SUM(total_drug_cost)::MONEY AS total_cost
FROM drug
INNER JOIN prescription
USING(drug_name)
GROUP BY drug_type
ORDER BY total_cost DESC;

WITH new_drug_table AS (
	SELECT drug_name,
	CASE 
		WHEN opioid_drug_flag = 'Y' THEN 'opioid'
		WHEN antibiotic_drug_flag = 'Y' THEN 'antibiotic'
		ELSE 'neither'
		END AS drug_type,
	total_drug_cost::money
FROM drug
LEFT JOIN prescription
USING(drug_name)
)
SELECT 
	SUM(CASE WHEN drug_type = 'opioid' THEN total_drug_cost END) AS opioid_total,
	SUM(CASE WHEN drug_type = 'antibiotic' THEN total_drug_cost END) AS antibiotic_total
FROM new_drug_table;

-- 5. a. How many CBSAs are in Tennessee? Warning: The cbsa table contains information for all states, not just Tennessee.

SELECT 
	Count(DISTINCT cbsa)
FROM cbsa
INNER JOIN fips_county
USING(fipscounty)
WHERE state = 'TN';
-- b. Which cbsa has the largest combined population? Which has the smallest? Report the CBSA name and total population.

SELECT 
	cbsaname
	,SUM(population) AS total_pop
FROM cbsa
INNER JOIN POPULATION 
USING(fipscounty)
GROUP BY cbsaname
ORDER BY total_pop DESC;


-- c. What is the largest (in terms of population) county which is not included in a CBSA? Report the county name and population.

SELECT
	 county
	,population 
FROM fips_county
INNER JOIN population
USING(fipscounty)
WHERE fipscounty NOT IN (SELECT fipscounty FROM cbsa)
ORDER BY population DESC;

-- USING EXCEPT

SELECT county, MAX(population) AS max_pop
FROM cbsa
RIGHT JOIN fips_county
USING (fipscounty)
INNER JOIN population
USING (fipscounty)
WHERE cbsa IS NULL
GROUP BY county
ORDER BY max_pop DESC;


-- 6. a. Find all rows in the prescription table where total_claims is at least 3000. Report the drug_name and the total_claim_count.

SELECT 
	 drug_name
	,total_claim_count
FROM prescription
WHERE total_claim_count >= 3000;


-- b. For each instance that you found in part a, add a column that indicates whether the drug is an opioid.


SELECT 
	 drug_name
	,total_claim_count
	, opioid_drug_flag
FROM prescription
INNER JOIN drug
USING(drug_name)
WHERE total_claim_count >= 3000;

-- c. Add another column to you answer from the previous part which gives the prescriber first and last name associated with each row.

SELECT 
	nppes_provider_first_name
	,nppes_provider_last_org_name
	,drug_name
	,total_claim_count
	, opioid_drug_flag
FROM prescription
INNER JOIN drug
USING(drug_name)
INNER JOIN prescriber
USING(npi)
WHERE total_claim_count >= 3000;

-- USING CASE

SELECT 
	CONCAT(nppes_provider_last_org_name, ', ', nppes_provider_first_name) AS prescriber_name, 
	drug_name, 
	total_claim_count,
CASE 
		WHEN opioid_drug_flag = 'Y' THEN 'opioid'
		WHEN antibiotic_drug_flag = 'Y' THEN 'antibiotic'
		WHEN opioid_drug_flag = 'N' OR antibiotic_drug_flag = 'N' THEN 'neither'
	END AS drug_type
FROM prescription
LEFT JOIN prescriber
USING (npi)
INNER JOIN drug
USING (drug_name)
WHERE total_claim_count >= 3000
ORDER BY total_claim_count DESC;


SELECT pr.nppes_provider_first_name, pr.nppes_provider_last_org_name, drug.drug_name, total_claim_count,
CASE
	WHEN opioid_drug_flag = 'Y'  THEN 'opioid'
	ELSE 'not_an_opioid'
END drug_opioid
FROM prescription ps
INNER JOIN drug ON drug.drug_name = ps.drug_name
INNER JOIN prescriber pr ON pr.npi = ps.npi
WHERE total_claim_count >= 3000
GROUP BY drug.drug_name, total_claim_count,opioid_drug_flag,  pr.nppes_provider_first_name, pr.nppes_provider_last_org_name
ORDER BY total_claim_count DESC;



-- The goal of this exercise is to generate a full list of all pain management specialists in Nashville and the number of claims they had for each opioid. Hint: The results from all 3 parts will have 637 rows.

-- 7. a. First, create a list of all npi/drug_name combinations for pain management specialists (specialty_description = 'Pain Management) in the city of Nashville (nppes_provider_city = 'NASHVILLE'), where the drug is an opioid (opioid_drug_flag = 'Y'). Warning: Double-check your query before running it. You will only need to use the prescriber and drug tables since you don't need the claims numbers yet.

SELECT
	*
FROM prescriber
CROSS JOIN drug
WHERE specialty_description = 'Pain Management'
	AND nppes_provider_city = 'NASHVILLE'
	AND opioid_drug_flag = 'Y';

-- b. Next, report the number of claims per drug per prescriber. Be sure to include all combinations, whether or not the prescriber had any claims. You should report the npi, the drug name, and the number of claims (total_claim_count).

SELECT
	npi
	,drug.drug_name
	,total_claim_count
FROM prescriber
CROSS JOIN drug
LEFT JOIN prescription
USING(npi, drug_name)
WHERE specialty_description = 'Pain Management'
	AND nppes_provider_city = 'NASHVILLE'
	AND opioid_drug_flag = 'Y';



-- c. Finally, if you have not done so already, fill in any missing values for total_claim_count with 0. Hint - Google the COALESCE function.

SELECT
	npi
	,drug.drug_name
	,COALESCE(total_claim_count, 0) AS total_claims
FROM prescriber
CROSS JOIN drug
LEFT JOIN prescription
USING(npi, drug_name)
WHERE specialty_description = 'Pain Management'
	AND nppes_provider_city = 'NASHVILLE'
	AND opioid_drug_flag = 'Y'
ORDER BY total_claims DESC;


-- USING CTE

WITH pain_specialists AS (
SELECT 
	npi,
	drug_name
FROM 
	drug
CROSS JOIN 
	prescriber
WHERE 
	specialty_description = 'Pain Management'
	AND nppes_provider_city = 'NASHVILLE'
	AND opioid_drug_flag = 'Y'
)
SELECT 
	npi,
	drug_name,
	COALESCE(SUM(total_claim_count), 0) AS claim_count
FROM 
	pain_specialists AS p1
LEFT JOIN 
	prescription AS p2
	USING(npi, drug_name)
GROUP BY npi, drug_name
ORDER BY claim_count DESC;