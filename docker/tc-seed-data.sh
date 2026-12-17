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
        if [ -d "$f" ]; then
            mkdir -p "$exdir/$base"
            for g in "$f"/*; do
                gbase="$(basename "$g")"
                if [ ! -f "$exdir/$base/$gbase" ]; then
                    install -m 0644 "$g" "$exdir/$base/$gbase"
                    echo "tc-seed-data: seeded $name/$base/$gbase"
                fi
            done
        elif [ ! -f "$exdir/data/$base" ]; then
            install -m 0644 "$f" "$exdir/data/$base"
            echo "tc-seed-data: seeded $name/data/$base"
        fi
    done
done
