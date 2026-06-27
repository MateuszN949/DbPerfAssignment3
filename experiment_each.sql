-------------------------
-- COMMIT EVERY OPERATION
-------------------------

BEGIN;
CALL benchmark_create_table('$type', 'every_operation', $numRun);
COMMIT;

--------------------------------------------------
-- Prepare table
--------------------------------------------------

BEGIN;
CALL reset_table(
	'$type_table',
	$size
);
COMMIT;

--------------------------------------------------
-- INSERT
--------------------------------------------------

BEGIN;
DO $$
DECLARE
	t_start TIMESTAMP;
	elapsed_ms NUMERIC;
BEGIN
	t_start := clock_timestamp();
	
	EXECUTE format(
		'INSERT INTO %I
		VALUES ($1, ''Benchmark'', ''Benchmark row'', 123.45, CURRENT_DATE)',
		'$type_table'
	)
	USING $size + 1;
	
	elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;
	
	CALL save_result(
		'INSERT',
		'$type',
		$size,
		'every_operation',
		elapsed_ms,
		NULL,
		$numRun
	);

END $$;

COMMIT;

--------------------------------------------------
-- SELECT
--------------------------------------------------

BEGIN;
DO $$
DECLARE
	t_start TIMESTAMP;
	elapsed_ms NUMERIC;
	planner_cost NUMERIC;
BEGIN

	planner_cost :=
		get_planner_cost(
			format(
				'SELECT short_text
				 FROM %I
				 WHERE amount > 5000',
				'$type_table'
			)
		);
	
	t_start := clock_timestamp();
	
	EXECUTE format(
		'SELECT short_text
		 FROM %I
		 WHERE amount > 5000',
		'$type_table'
	);
	
	elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;
	
	CALL save_result(
		'SELECT',
		'$type',
		$size,
		'every_operation',
		elapsed_ms,
		planner_cost,
		$numRun
	);

END $$;

COMMIT;

--------------------------------------------------
-- UPDATE
--------------------------------------------------

BEGIN;
DO $$
DECLARE
	t_start TIMESTAMP;
	elapsed_ms NUMERIC;
BEGIN
	t_start := clock_timestamp();

	EXECUTE format(
		'UPDATE %I
		 SET amount = amount * 1.05
		 WHERE amount < 5000',
		'$type_table'
	);
	
	elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;
	
	CALL save_result(
		'UPDATE',
		'$type',
		$size,
		'every_operation',
		elapsed_ms,
		NULL,
		$numRun
	);

END $$;

COMMIT;

--------------------------------------------------
-- DELETE
--------------------------------------------------

BEGIN;
DO $$
DECLARE
	t_start TIMESTAMP;
	elapsed_ms NUMERIC;
BEGIN
	t_start := clock_timestamp();

	EXECUTE format(
		'DELETE FROM %I
		 WHERE amount > 9000',
		'$type_table'
	);
	
	elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;
	
	CALL save_result(
		'DELETE',
		'$type',
		$size,
		'every_operation',
		elapsed_ms,
		NULL,
		$numRun
	);

END $$;

COMMIT;

--------------------------------------------------
-- TRUNCATE
--------------------------------------------------

BEGIN;
DO $$
DECLARE
	t_start TIMESTAMP;
	elapsed_ms NUMERIC;
BEGIN

	t_start := clock_timestamp();
	
	EXECUTE format(
		'TRUNCATE TABLE %I',
		'$type_table'
	);
	
	elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;
	
	CALL save_result(
		'TRUNCATE',
		'$type',
		$size,
		'every_operation',
		elapsed_ms,
		NULL,
		$numRun
	);

END $$;

COMMIT;

