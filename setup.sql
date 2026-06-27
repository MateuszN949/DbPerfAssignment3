-- ============================================
-- Cleanup
-- ============================================

DROP TABLE IF EXISTS heap_table;
DROP TABLE IF EXISTS benchmark_results;


-- ============================================
-- Benchmark results
-- ============================================

CREATE TABLE benchmark_results
(
    id SERIAL PRIMARY KEY,

    operation           VARCHAR(20),
    table_type          VARCHAR(10),

    table_size          INTEGER,
    commit_mode         VARCHAR(20),

    execution_time_ms   NUMERIC(12,3),
    planner_cost        NUMERIC(12,3),

    run_number          INTEGER,

    measured_at         TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================
-- Create heap table
-- ============================================

CREATE TABLE heap_table
(
    id           INTEGER PRIMARY KEY,
    short_text   VARCHAR(30),
    long_text    TEXT,
    amount       NUMERIC(10,2),
    created_at   DATE
);


-- ============================================
-- Universal table create
-- ============================================

CREATE OR REPLACE PROCEDURE benchmark_create_table(
    p_table_type TEXT,
    p_commit_mode TEXT,
    p_run_number INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    t_start TIMESTAMP;
    elapsed_ms NUMERIC;
BEGIN

    IF p_table_type = 'heap' THEN

        DROP TABLE IF EXISTS heap_table;

        t_start := clock_timestamp();

        CREATE TABLE heap_table
        (
            id           INTEGER PRIMARY KEY,
            short_text   VARCHAR(30),
            long_text    TEXT,
            amount       NUMERIC(10,2),
            created_at   DATE
        );

        elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;

    ELSIF p_table_type = 'temp' THEN

        DROP TABLE IF EXISTS temp_table;

        t_start := clock_timestamp();

        CREATE TEMP TABLE temp_table
        (
            id           INTEGER PRIMARY KEY,
            short_text   VARCHAR(30),
            long_text    TEXT,
            amount       NUMERIC(10,2),
            created_at   DATE
        );

        elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;

    ELSE
        RAISE EXCEPTION 'Unknown table type: %', p_table_type;
    END IF;

    CALL save_result(
        'CREATE',
        p_table_type,
        NULL,
        p_commit_mode,
        elapsed_ms,
        NULL,
        p_run_number
    );

END;
$$;


-- ============================================
-- Procedure to populate a table with random data
-- ============================================

CREATE OR REPLACE PROCEDURE populate_table(
    table_name TEXT,
    row_count INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN

    EXECUTE format(
    '
    INSERT INTO %I
        (id, short_text, long_text, amount, created_at)

    SELECT
        g,
        substring(md5(random()::text), 1, (5 + floor(random()*26))::int),
        repeat(substring(md5(random()::text),1,32), (1 + floor(random()*5))::int),
        round((random()*10000)::numeric,2),
        CURRENT_DATE - (random()*3650)::int
    FROM generate_series(1,$1) g;
    ',
    table_name)

    USING row_count;

END;
$$;


-- ============================================
-- Reset a table and populate it
-- ============================================

CREATE OR REPLACE PROCEDURE reset_table(
    table_name TEXT,
    row_count INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN

    EXECUTE format('TRUNCATE TABLE %I;', table_name);

    CALL populate_table(table_name, row_count);

END;
$$;

CREATE OR REPLACE PROCEDURE create_temp_table()
LANGUAGE plpgsql
AS $$
BEGIN

    DROP TABLE IF EXISTS temp_table;

    CREATE TEMP TABLE temp_table
    (
        id           INTEGER PRIMARY KEY,
        short_text   VARCHAR(30),
        long_text    TEXT,
        amount       NUMERIC(10,2),
        created_at   DATE
    );

END;
$$;


-- ============================================
-- Save benchmark result
-- ===========================================

CREATE OR REPLACE PROCEDURE save_result(
    p_operation VARCHAR,
    p_table_type VARCHAR,
    p_table_size INTEGER,
    p_commit_mode VARCHAR,
    p_execution_time NUMERIC,
    p_planner_cost NUMERIC DEFAULT NULL,
    p_run_number INTEGER DEFAULT 1
)
LANGUAGE plpgsql
AS $$
BEGIN

    INSERT INTO benchmark_results
    (
        operation,
        table_type,
        table_size,
        commit_mode,
        execution_time_ms,
        planner_cost,
        run_number
    )
    VALUES
    (
        p_operation,
        p_table_type,
        p_table_size,
        p_commit_mode,
        p_execution_time,
        p_planner_cost,
        p_run_number
    );

END;
$$;


-- ============================================
-- Get planner estimated total cost
-- ============================================

CREATE OR REPLACE FUNCTION get_planner_cost(
    sql_query TEXT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    plan_json JSON;
    total_cost NUMERIC;
BEGIN

    EXECUTE format(
        'EXPLAIN (FORMAT JSON) %s',
        sql_query
    )
    INTO plan_json;

    total_cost := (plan_json->0->'Plan'->>'Total Cost')::NUMERIC;

    RETURN total_cost;

END;
$$;


-- ============================================
-- Combined benchmark for one table
-- ============================================

CREATE OR REPLACE PROCEDURE benchmark_table(
    p_table_name TEXT,
    p_table_type TEXT,
    p_table_size INTEGER,
    p_commit_mode TEXT,
    p_run_number INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    t_start TIMESTAMP;
    elapsed_ms NUMERIC;
    planner_cost NUMERIC;
BEGIN

    --------------------------------------------------
    -- Prepare table
    --------------------------------------------------

    CALL reset_table(
        p_table_name,
        p_table_size
    );

    --------------------------------------------------
    -- INSERT
    --------------------------------------------------

    t_start := clock_timestamp();

    EXECUTE format(
        'INSERT INTO %I
        VALUES ($1, ''Benchmark'', ''Benchmark row'', 123.45, CURRENT_DATE)',
        p_table_name
    )
    USING p_table_size + 1;

    elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;

    CALL save_result(
        'INSERT',
        p_table_type,
        p_table_size,
        p_commit_mode,
        elapsed_ms,
        NULL,
        p_run_number
    );

    --------------------------------------------------
    -- SELECT
    --------------------------------------------------

    planner_cost :=
        get_planner_cost(
            format(
                'SELECT short_text
                 FROM %I
                 WHERE amount > 5000',
                p_table_name
            )
        );

    t_start := clock_timestamp();

    EXECUTE format(
        'SELECT short_text
         FROM %I
         WHERE amount > 5000',
        p_table_name
    );

    elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;

    CALL save_result(
        'SELECT',
        p_table_type,
        p_table_size,
        p_commit_mode,
        elapsed_ms,
        planner_cost,
        p_run_number
    );

    --------------------------------------------------
    -- UPDATE
    --------------------------------------------------

    t_start := clock_timestamp();

    EXECUTE format(
        'UPDATE %I
         SET amount = amount * 1.05
         WHERE amount < 5000',
        p_table_name
    );

    elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;

    CALL save_result(
        'UPDATE',
        p_table_type,
        p_table_size,
        p_commit_mode,
        elapsed_ms,
        NULL,
        p_run_number
    );

    --------------------------------------------------
    -- DELETE
    --------------------------------------------------

    t_start := clock_timestamp();

    EXECUTE format(
        'DELETE FROM %I
         WHERE amount > 9000',
        p_table_name
    );

    elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;

    CALL save_result(
        'DELETE',
        p_table_type,
        p_table_size,
        p_commit_mode,
        elapsed_ms,
        NULL,
        p_run_number
    );

    --------------------------------------------------
    -- TRUNCATE
    --------------------------------------------------

    t_start := clock_timestamp();

    EXECUTE format(
        'TRUNCATE TABLE %I',
        p_table_name
    );

    elapsed_ms := EXTRACT(EPOCH FROM clock_timestamp() - t_start) * 1000;

    CALL save_result(
        'TRUNCATE',
        p_table_type,
        p_table_size,
        p_commit_mode,
        elapsed_ms,
        NULL,
        p_run_number
    );

END;
$$;

