input=$(cat)
cwd=$(jq -r .cwd <<<"$input")

case "$1" in
  create)
    name=$(jq -r .name <<<"$input")
    common=$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir)
    path="$HOME/Worktrees/$(basename "$(dirname "$common")")/$name"
    branch="worktree-$name"
    base=$(git -C "$cwd" symbolic-ref --quiet --short refs/remotes/origin/HEAD || echo HEAD)
    if [ -n "${HERDR_ENV:-}" ]; then
      herdr worktree create --cwd "$cwd" --branch "$branch" --base "$base" --path "$path" --no-focus >&2
    else
      git -C "$cwd" worktree add -b "$branch" "$path" "$base" >&2
    fi
    echo "$path"
    ;;
  remove)
    path=$(jq -r .worktree_path <<<"$input")
    workspace=""
    if [ -n "${HERDR_ENV:-}" ]; then
      workspace=$(herdr worktree list --cwd "$path" \
        | jq -r --arg path "$path" '.result.worktrees[] | select(.path == $path) | .open_workspace_id // empty')
    fi
    if [ -n "$workspace" ]; then
      herdr worktree remove --workspace "$workspace" --force >&2
    else
      git -C "$path" worktree remove --force "$path" >&2
    fi
    ;;
esac
