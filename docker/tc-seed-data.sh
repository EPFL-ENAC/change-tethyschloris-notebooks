set -euo pipefail

WORKROOT="${NB_HOME:-/home/jovyan}/work"
REPO="$(find "$WORKROOT" -mindepth 1 -maxdepth 2 -type d -name exercise1 2>/dev/null | head -1 | xargs -r dirname || true)"

if [ -z "${REPO:-}" ]; then
    echo "tc-seed-data: no repo clone under $WORKROOT, skipping"
    exit 0
fi

for exdir in "$REPO"/exercise*/; do
    [ -d "$exdir/data" ] || continue
    name="$(basename "$exdir")"
    src="/opt/tc-data/$name"
    [ -d "$src" ] || continue
    for f in "$src"/*; do
        base="$(basename "$f")"
        if [ ! -f "$exdir/data/$base" ]; then
            install -o "${NB_UID:-1000}" -g "${NB_GID:-100}" -m 0644 "$f" "$exdir/data/$base"
            echo "tc-seed-data: seeded $name/data/$base"
        fi
    done
done
