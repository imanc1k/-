# After Studio has imported geroi.glb and kartinki.glb (src/merge_glb.py) into a copy of the live place:
# bash publish_place.sh IMPORTED.rbxl ids.txt OUT_DIR     ids.txt already holds SOUNDPACKA, SOUNDPACKB, SOUNDPACKC
# makes OUT_DIR/ready.rbxl (to publish) and play.rbxl (to try), and adds the ids of the pictures to OUT_DIR/ids.txt
set -e; here=$(cd "$(dirname "$0")/.." && pwd); mkdir -p "$3"
lune run "$here/src/cube_place.luau" "$1" "$3/base.rbxl" | grep '^[A-Z]*=[0-9]*$' > "$3/new.txt" || true
cat "$2" "$3/new.txt" | awk -F= '{id[$1]=$2} END {for (k in id) print k "=" id[k]}' | sort > "$3/ids.txt"
"$here/tool/target/release/inject" "$3/base.rbxl" "$3/a.rbxl" "$here"/roblox/*.luau $(cat "$3/ids.txt") | tail -3
lune run "$here/src/cube_place.luau" "$3/a.rbxl" "$3/ready.rbxl" | tail -1
lune run "$here/src/cube_place.luau" "$3/a.rbxl" "$3/play.rbxl" play | tail -1
