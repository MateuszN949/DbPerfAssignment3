import os

import pandas as pd
import seaborn as sns
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D

INPUT_FILE = "data.csv"
OUTPUT_DIR = "output"

os.makedirs(OUTPUT_DIR, exist_ok=True)

sns.set_theme(style="whitegrid")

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

df = df[df["operation"] == "SELECT"].copy()

df = df[
    (df["planner_cost"] > 0)
    &
    (df["execution_time_ms"] > 0)
].copy()

df["cost_ratio"] = (df["execution_time_ms"] / df["planner_cost"])

fig, axes = plt.subplots(
    3,
    1,
    figsize=(10, 12),
    constrained_layout=True
)

fig.suptitle(
    "Query optimizer cost estimation consistency",
    fontsize=18,
    fontweight="bold"
)

for ax, size in zip(axes, table_sizes):

    data = df[
        df["table_size"] == size
    ].copy()

    data["Configuration"] = (
        data["commit_mode"].map(commit_names)
        + "\n"
        + data["table_type"].map(table_names)
    )

    global_ymax = (
        df["cost_ratio"].quantile(0.95)
        + df["cost_ratio"].std()
    )

    sns.violinplot(
        data=data,
        x="Configuration",
        y="cost_ratio",
        order=order,
        inner=None,
        linewidth=1.3,
        cut=0,
        ax=ax
    )

    sns.stripplot(
        data=data,
        x="Configuration",
        y="cost_ratio",
        order=order,
        color="black",
        alpha=0.35,
        size=3,
        jitter=0.12,
        zorder=5,
        ax=ax
    )

    statistics = (
        data
        .groupby("Configuration")["cost_ratio"]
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

    ax.axvline(1.5, color="gray", alpha=0.35)
    ax.axvline(3.5, color="gray", alpha=0.35)

    ax.set_ylim(0, global_ymax)

    ax.set_title(f"{size:,} rows")
    ax.set_xlabel("")
    ax.set_ylabel("Execution time / planner cost")

legend = [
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

axes[0].legend(
    handles=legend,
    loc="upper left"
)

plt.savefig(
    os.path.join(
        OUTPUT_DIR,
        "optimizer_accuracy.pdf"
    ),
    dpi=300,
    bbox_inches="tight"
)

plt.close()

print("Done.")