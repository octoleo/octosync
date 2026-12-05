#!/usr/bin/env bash
set -euo pipefail
source_command=$(realpath -- "${1:-src/sync.sh}")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME="$work/home" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$work/sync"
git config --global user.name 'OctoSync Test'
git config --global user.email octosync@example.invalid
git config --global url."file://$work/source".insteadOf https://github.com/test/source.git
git config --global url."file://$work/target".insteadOf git@github.com:test/target.git
for repo in source target; do
    git init -q -b main "$work/$repo"
    git -C "$work/$repo" commit -q --allow-empty -m Initial
    git -C "$work/$repo" config receive.denyCurrentBranch updateInstead
done
mkdir "$work/source/content"
printf '%s\n' 'Synchronized text' > "$work/source/content/document.txt"
git -C "$work/source" add content
git -C "$work/source" commit -qm Source
cd "$work/sync"
args=(--source-path=test/source --source-branch=main --source-folders=content
      --target-path=test/target --target-branch=main --target-folders=imported --target-merge)
bash "$source_command" "${args[@]}"
cmp "$work/source/content/document.txt" "$work/target/imported/document.txt"
revision=$(git -C "$work/target" rev-parse HEAD)
bash "$source_command" "${args[@]}"
test "$(git -C "$work/target" rev-parse HEAD)" = "$revision"
