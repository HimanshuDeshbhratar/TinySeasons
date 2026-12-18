#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 4 || ! $2 =~ ^[1-9][0-9]*$ || ! $3 =~ ^[1-9][0-9]*$ ]]; then
    echo "Usage: bash Scripts/profile-app.sh <label> <pid> <seconds> <output.csv>" >&2
    exit 2
fi

label=$1
pid=$2
seconds=$3
output=$4

if [[ ! $label =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "Use letters, numbers, underscores, or hyphens in the label." >&2
    exit 2
fi

export LC_ALL=C
set -o noclobber
{
    printf 'scenario,epoch_seconds,cpu_percent,rss_kib\n'
    deadline=$((SECONDS + seconds))
    while (( SECONDS < deadline )); do
        if ! row="$(ps -p "$pid" -o %cpu= -o rss= -o comm=)" || [[ -z $row ]]; then
            echo "Process $pid exited or could not be sampled. The CSV is incomplete." >&2
            exit 1
        fi
        read -r cpu rss executable <<< "$row"
        if [[ ${executable##*/} != TinySeasons ]]; then
            echo "Process $pid is not TinySeasons. The CSV is incomplete." >&2
            exit 1
        fi
        printf '%s,%s,%s,%s\n' "$label" "$(date +%s)" "$cpu" "$rss"
        sleep 1
    done
} > "$output"
