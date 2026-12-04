-- WH_Bruxelles : vérification après l'exécution
SELECT COUNT(DISTINCT SUBSTRING(src, LEN(src) - 5, 2)) AS feuilles, COUNT(*) AS lignes_eba
FROM LH_Bruxelles.dbo.dgs_raw;

SELECT COUNT(*) AS lignes_bce, COUNT(DISTINCT REF_AREA) AS pays, MIN(TIME_PERIOD) AS debut, MAX(TIME_PERIOD) AS fin
FROM LH_Bruxelles.dbo.bsi_dep;

SELECT country, afm_bn, cov_bn, per_1000, covered_share
FROM dbo.v_dgs_map WHERE yr = 2025 ORDER BY per_1000;

SELECT yr, CAST(ROUND(SUM(afm_m) / 1000, 1) AS DECIMAL(6,1)) AS fonds_md,
       CAST(ROUND(1000 * SUM(afm_m) / SUM(cov_m), 2) AS DECIMAL(6,2)) AS par_1000
FROM dbo.v_dgs_map GROUP BY yr ORDER BY yr;
