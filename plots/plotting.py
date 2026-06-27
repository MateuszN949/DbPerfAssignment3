import os

import pandas as pd
import seaborn as sns
import matplotlib.pyplot as plt

from matplotlib.lines import Line2D

INPUT_FILE = "data.csv"
OUTPUT_DIR = "output"

os.makedirs(OUTPUT_DIR, exist_ok=True)

sns.set_theme(style="whitegrid")

operations = [
    "INSERT",
    "SELECT",
    "UPDATE",
    "DELETE",
    "TRUNCATE"
]

table_sizes = [
    1000,
    10000,
    100000
]

order = [
    "Single\nHeap",
    "Single\nTemp",
    "Batch\nHeap",
    "Batch\nTemp",
    "Each\nHeap",
    "Each\nTemp"
]

commit_names = {
    "single_commit": "Single",
    "batch_commit": "Batch",
    "every_operation": "Each"
}

table_names = {
    "heap": "Heap",
    "temp": "Temp"
}


df = pd.read_csv(INPUT_FILE)

for operation in operations:

    fig, axes = plt.subplots(
        3,
        1,
        figsize=(10, 12),
        constrained_layout=True
    )

    fig.suptitle(
        f"{operation} execution time",
        fontsize=18,
        fontweight="bold"
    )

    for ax, size in zip(axes, table_sizes):

        data = df[
            (df.operation == operation)
            &
            (df.table_size == size)
        ].copy()

        data["Configuration"] = (
            data["commit_mode"].map(commit_names)
            + "\n"
            + data["table_type"].map(table_names)
        )

        sns.violinplot(
            data=data,
            x="Configuration",
            y="execution_time_ms",
            order=order,
            inner=None,
            linewidth=1.3,
            cut=0,
            ax=ax
        )

        sns.stripplot(
            data=data,
            x="Configuration",
            y="execution_time_ms",
            order=order,
            color="black",
            alpha=0.45,
            size=3,
            jitter=0.12,
            ax=ax
        )

        statistics = (
            data
            .groupby("Configuration")["execution_time_ms"]
            .agg(["mean", "median"])
            .reindex(order)
        )

        for i, row in enumerate(statistics.itertuples()):

            if pd.isna(row.mean):
                continue

            ax.hlines(
                y=row.median,
                xmin=i - 0.18,
                xmax=i + 0.18,
                color="orange",
                linewidth=3,
                zorder=100
            )

            ax.scatter(
                i,
                row.mean,
                marker="D",
                s=80,
                color="red",
                edgecolor="black",
                linewidth=0.8,
                zorder=110
            )

        legend_elements = [
            Line2D(
                [0],
                [0],
                color="orange",
                lw=3,
                label="Median"
            ),
            Line2D(
                [0],
                [0],
                marker="D",
                color="w",
                markerfacecolor="red",
                markeredgecolor="black",
                markersize=8,
                label="Mean"
            )
        ]

        ax.legend(
            handles=legend_elements,
            loc="upper left"
        )

        ax.set_yscale("log")

        ax.set_title(
            f"{size:,} rows",
            fontsize=13
        )

        ax.set_xlabel("")
        ax.set_ylabel("Execution time [ms] (log scale)")

        ax.axvline(1.5, color="gray", alpha=0.3)
        ax.axvline(3.5, color="gray", alpha=0.3)

    plt.savefig(
        os.path.join(
            OUTPUT_DIR,
            f"{operation.lower()}.pdf"
        ),
        dpi=300,
        bbox_inches="tight"
    )

    plt.close()

print("Done.")