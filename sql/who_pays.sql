-- Script « Who pays » sur WH_Bruxelles : une seule ligne, l'objet et le corps HTML du courriel
DECLARE @y INT, @cov INT, @afm VARCHAR(10), @per VARCHAR(10), @share VARCHAR(10),
        @low VARCHAR(60), @high VARCHAR(60), @under VARCHAR(400), @rows VARCHAR(8000);
SELECT @y = MAX(yr) FROM dbo.v_dgs_map WHERE afm_m IS NOT NULL;
SELECT @cov = CAST(ROUND(SUM(cov_m) / 1000, 0) AS INT),
       @afm = REPLACE(CAST(CAST(ROUND(SUM(afm_m) / 1000, 1) AS DECIMAL(6,1)) AS VARCHAR(10)), '.', ','),
       @per = REPLACE(CAST(CAST(ROUND(1000 * SUM(afm_m) / SUM(cov_m), 2) AS DECIMAL(6,2)) AS VARCHAR(10)), '.', ','),
       @share = REPLACE(CAST(CAST(ROUND(100 * SUM(cov_m) / SUM(dep_m), 1) AS DECIMAL(5,1)) AS VARCHAR(10)), '.', ',')
FROM dbo.v_dgs_map WHERE yr = @y;
SELECT TOP 1 @low = CONCAT(country, ', ', REPLACE(CAST(per_1000 AS VARCHAR(10)), '.', ','), ' €')
FROM dbo.v_dgs_map WHERE yr = @y ORDER BY per_1000;
SELECT TOP 1 @high = CONCAT(country, ', ', REPLACE(CAST(per_1000 AS VARCHAR(10)), '.', ','), ' €')
FROM dbo.v_dgs_map WHERE yr = @y ORDER BY per_1000 DESC;
SELECT @under = STRING_AGG(CONCAT(country, ' ', REPLACE(CAST(per_1000 AS VARCHAR(10)), '.', ','), ' €'), ' · ')
                WITHIN GROUP (ORDER BY per_1000)
FROM dbo.v_dgs_map WHERE yr = @y AND per_1000 < 8;
SELECT @rows = STRING_AGG(CAST(CONCAT(
         '<tr><td><b>', country, '</b></td>',
         '<td align="right">', REPLACE(CAST(afm_bn AS VARCHAR(10)), '.', ','), '</td>',
         '<td align="right">', REPLACE(CAST(cov_bn AS VARCHAR(12)), '.', ','), '</td>',
         '<td align="right" style="color:', CASE WHEN per_1000 < 8 THEN '#c62828' ELSE '#1b7f3b' END, '"><b>',
         REPLACE(CAST(per_1000 AS VARCHAR(10)), '.', ','), ' €</b></td>',
         '<td align="right">', REPLACE(CAST(covered_share AS VARCHAR(10)), '.', ','), ' %</td></tr>') AS VARCHAR(400)), '')
       WITHIN GROUP (ORDER BY per_1000)
FROM dbo.v_dgs_map WHERE yr = @y;

SELECT CONCAT('Garantie des dépôts ', @y, ' : ', @low, ' dans le fonds pour 1 000 € couverts') AS subject,
       CONCAT('<p>Au 31/12/', @y, ', les fonds de garantie des dépôts des 21 pays de la zone euro détiennent <b>', @afm,
              ' Md€</b> pour <b>', @cov, ' Md€</b> de dépôts couverts : <b>', @per, ' €</b> pour 1 000 €. L''objectif européen est de 8 €.</p>',
              '<p>Le plus mince : <b>', @low, '</b>. Le plus épais : <b>', @high, '</b>. Sous l''objectif : <b>', @under, '</b>.</p>',
              '<p>Les dépôts couverts représentent ', @share, ' % des dépôts des ménages et des entreprises (BCE).</p>',
              '<table cellpadding="5" style="border-collapse:collapse;font-family:Segoe UI,Arial;font-size:13px">',
              '<tr style="background:#0b2545;color:#fff"><th>Pays</th><th>Fonds (Md€)</th><th>Dépôts couverts (Md€)</th><th>€ pour 1 000 €</th><th>Part couverte</th></tr>',
              @rows, '</table><p style="color:#6b7a8a;font-size:11px">Sources : EBA, DGS data 2015-2025 ; BCE, Balance Sheet Items. PL_Bruxelles, Microsoft Fabric.</p>') AS html;
