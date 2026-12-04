-- WH_Bruxelles : la carte des fonds de garantie des dépôts, une ligne par pays et par année
CREATE OR ALTER VIEW dbo.v_dgs_map AS
WITH r AS (   -- les lignes utiles des 21 feuilles EBA, en euros uniquement (€'000s)
    SELECT SUBSTRING(src, LEN(src) - 5, 2) AS c,
           CASE WHEN Prop_0 LIKE 'Covered%' THEN 'cov' ELSE 'afm' END AS m,
           Prop_1, Prop_2, Prop_3, Prop_4, Prop_5, Prop_6, Prop_7, Prop_8, Prop_9, Prop_10, Prop_11
    FROM LH_Bruxelles.dbo.dgs_raw
    WHERE Prop_0 LIKE 'Covered deposits (_''000s)'
       OR Prop_0 LIKE 'Available financial means (_''000s)'
),
u AS (        -- colonnes C à M de l'EBA : 2025 à 2015
    SELECT r.c, r.m, v.y, TRY_CAST(v.val AS FLOAT) AS val
    FROM r CROSS APPLY (VALUES (2025, Prop_1), (2024, Prop_2), (2023, Prop_3), (2022, Prop_4),
                               (2021, Prop_5), (2020, Prop_6), (2019, Prop_7), (2018, Prop_8),
                               (2017, Prop_9), (2016, Prop_10), (2015, Prop_11)) AS v(y, val)
),
f AS (        -- un pays peut avoir plusieurs fonds : on les additionne (milliers d'euros vers M€)
    SELECT c, y, SUM(CASE WHEN m = 'cov' THEN val END) / 1000 AS cov_m,
                 SUM(CASE WHEN m = 'afm' THEN val END) / 1000 AS afm_m
    FROM u GROUP BY c, y
),
d AS (        -- BCE : dépôts des ménages et des entreprises, en décembre (M€)
    SELECT CASE REF_AREA WHEN 'GR' THEN 'EL' ELSE REF_AREA END AS c,
           CAST(LEFT(TIME_PERIOD, 4) AS INT) AS y,
           SUM(TRY_CAST(OBS_VALUE AS FLOAT)) AS dep_m
    FROM LH_Bruxelles.dbo.bsi_dep
    WHERE TIME_PERIOD LIKE '%-12'
    GROUP BY REF_AREA, TIME_PERIOD
)
SELECT f.c AS country, f.y AS yr, f.cov_m, f.afm_m, d.dep_m,
       CAST(ROUND(f.cov_m / 1000, 1) AS DECIMAL(9,1)) AS cov_bn,
       CAST(ROUND(f.afm_m / 1000, 2) AS DECIMAL(7,2)) AS afm_bn,
       CAST(ROUND(d.dep_m / 1000, 1) AS DECIMAL(9,1)) AS dep_bn,
       CAST(ROUND(1000 * f.afm_m / f.cov_m, 2) AS DECIMAL(6,2)) AS per_1000,
       CAST(ROUND(100 * f.cov_m / d.dep_m, 1) AS DECIMAL(5,1)) AS covered_share
FROM f LEFT JOIN d ON d.c = f.c AND d.y = f.y
WHERE f.cov_m > 0;
