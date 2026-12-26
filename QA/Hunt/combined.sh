#!/bin/bash
# Rebuild the five PRs together without moving HEAD or changing branches, the index or the working files.
set -euo pipefail
cd "$(dirname "$0")/../.."
base=06d0f2a78f7dd2a6ff4cf6583201344f4d5ad524
top=$base
heads=(
    071abb93648ea629bae77d58566238792117aa02  # PR 1
    304be4e893c5edc8cddcca5e8a59dbc14b42a6cb  # PR 2
    b1ada6c7fee784ee7be3824906c945738d31be12  # PR 3
    de0c444585fa7d6682fe87843c48dd6b6b7e10a9  # PR 4
    8be10ef0bec021d3378b18f238f31bc18f3d3bdd  # PR 5
)
for head in "${heads[@]}"; do
    if ! git cat-file -e "$head^{commit}" 2>/dev/null; then
        echo "This clone is missing $head. Use a full clone with all five measured commits." >&2
        exit 1
    fi
    git merge-base --is-ancestor "$base" "$head"
    tree=$(timeout 15s git merge-tree --write-tree "$top" "$head")
    top=$(git -c user.name=Codex -c user.email=codex@local.invalid commit-tree "$tree" \
        -p "$top" -p "$head" -m "Check the local Keysplice combination through $head")
done
if [[ $(git rev-parse "$top:Keysplice") != e76f30474f72d020c1ab3ad6aa2c39753e20b85b ||
      $(git rev-parse "$top:Tests") != 0e54c7bbc4b38fbda85e22525f5930aa2ca3fc17 ]]; then
    echo 'The combined source or tests differ from the build used for the measurements.' >&2
    exit 1
fi
echo "$top"
