-------------------------
-- BATCH COMMIT
-------------------------

BEGIN;

CALL benchmark_create_table('$type', 'batch_commit', $numRun);

CALL benchmark_table('$type_table', '$type', $size, 'batch_commit', $numRun);

COMMIT;

