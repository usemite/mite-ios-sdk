#!/bin/sh
# Runs every test and build, and lets a push through only when they passed on
# the commits it sends.
#
#   scripts/test-gate.sh run        run everything and record the tree it passed on
#   scripts/test-gate.sh pre-push   the git hook: run unless the tree is recorded
set -eu

unset $(git rev-parse --local-env-vars)
cd "$(git rev-parse --show-toplevel)"
passed=$(git rev-parse --path-format=absolute --git-path tests-passed)

# The tree a commit of everything on disk would have.
working_tree() (
  dir=$(mktemp -d)
  trap 'rm -rf "$dir"' EXIT
  export GIT_INDEX_FILE="$dir/index"
  git read-tree HEAD
  git add --all
  git write-tree
)

is_recorded() {
  [ -f "$passed" ] && grep -qx "$1" "$passed"
}

run_tests() {
  swift test

  # UIKit code paths only compile and run on iOS, so test there too.
  udid=$(xcrun simctl list devices available -j |
    jq -r '[.devices | to_entries[] | select(.key | contains("iOS")) | .value[] | select(.name | startswith("iPhone"))][0].udid // empty')
  if [ -z "$udid" ]; then
    echo 'No iPhone simulator is installed. Add one in Xcode > Settings > Components.' >&2
    return 1
  fi
  xcodebuild test -scheme Mite -destination "id=$udid" CODE_SIGNING_ALLOWED=NO

  xcodebuild -project Examples/MiteExample/MiteExample.xcodeproj \
    -scheme MiteExample \
    -destination 'generic/platform=iOS Simulator' \
    CODE_SIGNING_ALLOWED=NO build
}

run() {
  if [ "$(uname)" != Darwin ]; then
    echo 'Blocked: these tests need a Mac with Xcode. Test and push from one.' >&2
    exit 1
  fi
  before=$(working_tree)
  run_tests </dev/null
  if [ "$(working_tree)" != "$before" ]; then
    echo 'Files changed while the tests ran. Run them again.' >&2
    exit 1
  fi
  echo "$before" >>"$passed"
  echo "All tests passed on tree $before."
}

pre_push() {
  needs_run=false
  while read -r ref sha _; do
    case "$sha" in *[!0]*) ;; *) continue ;; esac # a deleted branch
    [ -n "$(git rev-list -n1 "$sha" --not --remotes)" ] || continue # already pushed
    tree=$(git rev-parse "$sha^{tree}")
    if is_recorded "$tree"; then continue; fi
    if [ "$tree" != "$(working_tree)" ]; then
      echo "Push blocked: the tests have not passed on $ref, and the files on disk differ from it. Check it out with every change committed or stashed, then push again." >&2
      exit 1
    fi
    needs_run=true
  done
  if $needs_run; then
    echo 'Running the tests before this push. If GitHub closes the idle connection meanwhile, push again: a passed tree is not tested twice.' >&2
    run
  fi
}

case "${1:-}" in
  run) run ;;
  pre-push) pre_push ;;
  *)
    echo 'Usage: scripts/test-gate.sh run|pre-push' >&2
    exit 1
    ;;
esac
