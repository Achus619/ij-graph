#!/usr/bin/env bash
# Build the ij-graph web app.
#
# Stages a workspace from a Blood checkout (mirroring tools/ui-preview from
# anomalyco/blood: std + pkg/ui + pkg/ui/web + the thin wasm surface exports),
# builds the view as a wasm32 cdylib, and assembles app/out/ for static
# serving with the zero-dependency pkg/ui/web/js browser host.
#
# Usage:
#   app/build-web.sh [view.blood]        # default: app/src/view.blood
# Env:
#   BLOOD       blood binary   (default ~/.blood/bin/blood)
#   BLOOD_REPO  blood checkout (default ~/code/blood)
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
repo="${BLOOD_REPO:-$HOME/code/blood}"
blood="${BLOOD:-$HOME/.blood/bin/blood}"
view="${1:-$here/src/view.blood}"
stage="$here/.stage"
out="$here/out"

[ -x "$blood" ] || { echo "no blood binary at $blood (set BLOOD=...)" >&2; exit 1; }
[ -d "$repo" ] || { echo "no Blood checkout at $repo (set BLOOD_REPO=...)" >&2; exit 1; }
[ -f "$view" ] || { echo "no view file at $view" >&2; exit 1; }
[ -f "$repo/tools/ui-preview/package.blood" ] || { echo "$repo is missing tools/ui-preview; BLOOD_REPO wrong?" >&2; exit 1; }

# Regenerate app/src/data.blood from data/*.json (validation = protocol pass 1).
ij="$(cd "$here/.." && pwd)"
( cd "$ij" && BLOOD_CPU=x86-64 "$blood" run app/gen/main.blood )

mkdir -p "$stage/pkg/preview" "$out"

# Stage std + the ui package tree from the checkout (same set as ui-preview).
libs=(std pkg/verify pkg/abi pkg/color pkg/gpu pkg/motion pkg/ui)
for lib in "${libs[@]}"; do
    rsync -ac --delete "$repo/$lib/" "$stage/$lib/"
done
for d in "$stage/pkg"/*; do
    [[ -d "$d" ]] || continue
    base="${d##*/}"
    [[ "$base" == "preview" || " ${libs[*]} " == *" pkg/$base "* ]] || rm -rf -- "$d"
done
printf 'Workspace { members: [%s, %s, %s] }\n' \
    '"std", "pkg/verify", "pkg/abi", "pkg/color", "pkg/gpu", "pkg/motion", "pkg/ui"' \
    '"pkg/ui/tokens", "pkg/ui/authority", "pkg/ui/doc", "pkg/ui/handoff", "pkg/ui/render_plan"' \
    '"pkg/ui/web", "pkg/preview"' > "$stage/workspace.blood"

# package.blood stays pinned to the checkout's pkg/ui/web revision; frame.blood
# is ours (upstream's constructs the Model literally; we call Model.new()).
cp "$repo/tools/ui-preview/package.blood" "$stage/pkg/preview/"
cp "$here/web/frame.blood" "$stage/pkg/preview/"
# All app sources: view.blood + generated data.blood (+ any future modules).
cp "$here/src/"*.blood "$stage/pkg/preview/"

(
    cd "$stage"
    export BLOOD_STD_STORE=0
    "$blood" --db db load .
    "$blood" --db db build preview --cdylib --target wasm32-unknown-unknown -o surface.wasm
)

cp "$repo/pkg/ui/web/js/"{abi.js,trap.js,host.js,window.js,render.js,editor.js} "$stage/surface.wasm" "$out/"
# Our vendored overrides: render.js gains a Canvas 2D tri pass, window.js a
# `?canvas2d` test hook. Keep in sync with the checkout revision.
if [[ -d "$here/web/js" ]]; then
    cp "$here/web/js/"*.js "$out/"
fi
cp "$repo/pkg/ui/linux/shaders.wgsl.inc" "$out/ui.wgsl"
cp "$view" "$out/view.txt"
sed -e '/data-example/d' -e 's/data-height="[0-9]*"/data-height="640"/' \
    "$here/web/index.html" > "$out/index.html"
echo ""
echo "built: $out"
echo "serve: (cd $out && python3 -m http.server 8080)"
