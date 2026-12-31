#!/bin/zsh
# Makes the art style and camera pictures with an image AI, each from the same photo, so only the style or the camera changes.
# Needs the Codex CLI, logged in. Skips what is there already. Look at every picture afterwards: some don't come out right.
#   ./scripts/pictures/ai/make.sh style            all styles
#   ./scripts/pictures/ai/make.sh camera low-key   one picture
here="${0:A:h}"; kit=$1; only=$2
out="${PICTURES:-/tmp/vocab/pics}/$kit"; mkdir -p "$out"
cp "$here/$kit-list.txt" "$out/list.txt"
[[ -s "$out/before.png" ]] || sips -s format png "$here/$kit-before.jpg" --out "$out/before.png" > /dev/null
if [[ $kit == style ]]; then
  ask="redraw the attached picture in the style below. Keep the scene and layout: fox on the mossy rock facing right, cabin on the right, lake, pines on the left, snowy mountain. Only the style changes, and it must be unmistakable and historically accurate. No signature."
else
  ask="make a new photo based on the attached one, changed as below. Same person, clothes and courtyard, natural photo look. The change must be unmistakable and technically correct, like in a photography textbook."
fi
make() {
  local name=${1%%|*} work
  [[ -s "$out/$name.png" ]] && return
  work=$(mktemp -d); cp "$out/before.png" "$work/"
  codex exec --skip-git-repo-check -s workspace-write -C "$work" -i "$work/before.png" -- "Use your built-in image generation tool once to $ask Landscape 3:2, no text. Save it as result.png in the current directory. Do not draw it with code. The change: ${1#*|}" < /dev/null > "$work/log" 2>&1
  [[ -s "$work/result.png" ]] && mv "$work/result.png" "$out/$name.png" && echo "made $name" || echo "failed $name, see $work/log"
}
while read -r line; do
  [[ -n $only && ${line%%|*} != $only ]] && continue
  make "$line" &
  while (( ${#jobstates} >= 3 )); do sleep 1; done
done < "$here/$kit-prompts.txt"
wait
