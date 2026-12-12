WITH datasets AS (
    SELECT DISTINCT dp.dataset_presenter_id AS dataset_id, dd.project_id
    FROM apidbTuning.DatasetPresenter dp
    JOIN apidbtuning.datasetdatasource dd
      ON dp.dataset_presenter_id = dd.dataset_presenter_id
    WHERE (category IS NULL OR category != 'Link outs')
      AND dp.dataset_presenter_id NOT IN (
            SELECT dataset_presenter_id
            FROM apidbTuning.DatasetProperty
            WHERE property = 'isPublic' AND value = 'false')
),
userdatasets AS (
    SELECT DISTINCT CONCAT('EDAUD_', user_dataset_id) AS dataset_id, project_id
    FROM vdi_control_prod_n.AvailableUserDatasets
    WHERE is_public = true AND is_owner = 1
),
genes AS (SELECT project_id, count(*) AS n FROM apidbtuning.geneattributes       GROUP BY project_id),
seqs  AS (SELECT project_id, count(*) AS n FROM apidbtuning.genomicseqattributes GROUP BY project_id),
orgs  AS (SELECT project_id, count(*) AS n FROM apidbtuning.organismattributes   GROUP BY project_id),
ests  AS (SELECT project_id, count(*) AS n FROM webready.estattributes_p        GROUP BY project_id),
ds    AS (SELECT project_id, count(*) AS n FROM datasets                          GROUP BY project_id),
uds   AS (SELECT project_id, count(*) AS n FROM userdatasets                      GROUP BY project_id),
report AS (
    SELECT o.project_id,
           COALESCE(g.n, 0) AS genes,
           COALESCE(s.n, 0) AS genomic_seqs,
           o.n              AS organisms,
           COALESCE(e.n, 0) AS ests,
           COALESCE(d.n, 0) AS datasets,
           COALESCE(u.n, 0) AS user_datasets
    FROM orgs o
    LEFT JOIN genes g ON g.project_id = o.project_id
    LEFT JOIN seqs  s ON s.project_id = o.project_id
    LEFT JOIN ests  e ON e.project_id = o.project_id
    LEFT JOIN ds    d ON d.project_id = o.project_id
    LEFT JOIN uds   u ON u.project_id = o.project_id
)
SELECT project_id, genes::text, genomic_seqs::text, organisms::text, ests::text,
       datasets::text, user_datasets::text,
       '-' AS compounds, '-' AS pathways, 0 AS sort_key
FROM report

UNION ALL

SELECT 'UniDB', sum(genes)::text, sum(genomic_seqs)::text, sum(organisms)::text, sum(ests)::text,
       sum(datasets)::text, sum(user_datasets)::text, '-', '-', 1
FROM report
WHERE project_id != 'ClinEpiDB'

UNION ALL

SELECT 'n/a', '-', '-', '-', '-', '-', '-',
       (SELECT count(*) FROM webready.compoundattributes)::text,
       (SELECT count(*) FROM webready.pathwayattributes)::text, 2

ORDER BY sort_key, project_id;
