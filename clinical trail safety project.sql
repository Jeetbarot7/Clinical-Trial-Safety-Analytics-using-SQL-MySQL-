CREATE DATABASE clinical_trail_safety;
USE clinical_trail_safety;

-- Quick data check after import
SELECT COUNT(*) FROM study;
SELECT COUNT(*) FROM subject;
SELECT COUNT(*) FROM dose;
SELECT COUNT(*) FROM adverse_event;
SELECT COUNT(*) FROM baseline_lab;

-- BASIC SANITY CHECK
SELECT COUNT(*)
FROM adverse_event a
INNER JOIN subject s
ON a.subject_id = s.subject_id;

--  CORE CLINICAL SAFETY ANALYTICS

-- SAE Summary View
-- One clean view for all SAE monitoring
SELECT s.subject_id,
       s.study_id,
       s.treatment_arm,
       s.country,
       ae.ae_term, 
       ae.severity, 
       ae.ae_start_date, 
       ae.ae_end_date
FROM subject s
JOIN adverse_event ae
ON s.subject_id = ae.subject_id
WHERE ae.is_serious = 'Y';

-- Subject Safety Profile View
SELECT 
      s.subject_id,
      s.treatment_arm,
      s.country, 
      COUNT(ae.ae_id) AS total_ae, 
      SUM(CASE WHEN ae.is_serious = 'Y' THEN 1 ELSE 0 END) AS total_sae
FROM subject s 
LEFT JOIN adverse_event ae
ON s.subject_id = ae.subject_id
GROUP BY s.subject_id,
		 s.treatment_arm, 
         s.country;

-- Overall Adverse Event (AE) Burden
-- Total AEs & SAE percentage
	SELECT 
	COUNT(*) AS total_ae,
	SUM(CASE WHEN is_serious = 'Y' THEN 1 ELSE 0 END) AS total_sae, 
	ROUND(SUM(CASE WHEN is_serious = 'Y' THEN 1 ELSE 0 END)*100/count(*), 2) AS sae_percent
	FROM adverse_event;
    
-- SAE Rate by Treatment Arm
-- Helps detect treatment-related safety imbalance
SELECT 
   s.treatment_arm,
   COUNT(DISTINCT s.subject_id) AS total_subjects, 
   COUNT(DISTINCT ae.subject_id) AS subjects_with_SAE, 
   ROUND(
   COUNT(DISTINCT ae.subject_id)*100.0/
   COUNT(DISTINCT s.subject_id),2) AS sae_rate_pct
FROM subject s
LEFT JOIN adverse_event ae 
ON s.subject_id = ae.subject_id
AND ae.is_serious = 'Y'
GROUP BY s.treatment_arm;

-- Severity Distribution of AEs
-- Shows whether most AEs are mild vs severe
SELECT 
  severity, 
  COUNT(ae_term) AS count_events
FROM adverse_event
GROUP BY severity
ORDER BY count_events desc;

-- Most Common AE Terms (Signal Detection)
-- Used to identify emerging safety signals
SELECT 
  ae_term, 
  COUNT(ae_term) as ae_count
FROM adverse_event
GROUP BY ae_term
ORDER BY ae_count desc
LIMIT 10;

-- Time to First SAE
-- Used for site audits & regional safety reviews
WITH first_dose AS (
  SELECT subject_id, MIN(dose_date) AS first_dose_date
  FROM dose
  GROUP BY subject_id
),
first_sae AS (
  SELECT subject_id, MIN(ae_start_date) AS first_sae_date
  FROM adverse_event
  WHERE is_serious = 'Y'
  GROUP BY subject_id
)
SELECT 
  f.subject_id,
  DATEDIFF(s.first_sae_date, f.first_dose_date) AS days_to_first_sae
FROM first_dose f
JOIN first_sae s
ON f.subject_id = s.subject_id
ORDER BY days_to_first_sae;

-- Country-Level Safety Signals
-- Used for site audits & regional safety reviews
SELECT 
   s.country,
   COUNT(DISTINCT ae.subject_id) AS subject_with_sae
FROM subject s
JOIN adverse_event ae
ON s.subject_id = ae.subject_id
WHERE ae.is_serious = 'Y'
GROUP BY s.country
ORDER BY subject_with_sae DESC;

-- Baseline Risk Indicator vs SAE
-- Shows how baseline abnormalities relate to safety risk
SELECT b.normal_flag,
       COUNT(DISTINCT ad.subject_id) AS subject_with_sae
FROM baseline_lab b
JOIN adverse_event ad
ON b.subject_id = ad.subject_id
WHERE ad.is_serious = 'Y'
GROUP BY b.normal_flag;




