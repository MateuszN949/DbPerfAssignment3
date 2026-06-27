-------------------------
-- SINGLE COMMIT
-------------------------

BEGIN;
DO $$
BEGIN
	FOR i IN 1..50 LOOP
		CALL benchmark_create_table('$type', 'single_commit', ($numRun - 1) * 50 + i);
	END LOOP;
END $$;

DO $$
BEGIN
	FOR i IN 1..50 LOOP
		CALL benchmark_table('$type_table', '$type', $size, 'single_commit', ($numRun - 1) * 50 + i);
	END LOOP;
END $$;

COMMIT;

