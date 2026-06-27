SELECT
    operation,
    table_type,
    table_size,
    commit_mode,
    execution_time_ms,
    planner_cost,
    run_number
FROM benchmark_results
ORDER BY
    operation,
    table_size,
    table_type,
    commit_mode,
    run_number;

