#!/usr/bin/env bash
# Run with bash tests/history.sh (requires timeout and util-linux script).
set -euo pipefail
cd "$(dirname "$0")/.."
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export HOME=$scratch XDG_CONFIG_HOME=$scratch/config TERM=dumb
export SHELL=/bin/sh
unset fish_history

check_history() {
    local name=$1 expected=$2
    shift 2
    export XDG_DATA_HOME=$scratch/$name
    printf '%s\n' "$@" "exit 0" | script -qec 'timeout -k 1s 5s fish -i -C "set -p fish_function_path ./functions; source conf.d/bob.fish"' /dev/null >"$scratch/session"
    local actual
    actual=$(sed -n 's/^- cmd: //p' "$XDG_DATA_HOME/fish/fish_history" | sort -u)
    expected=$(sort -u <<<"$expected")
    if [[ $actual != "$expected" ]]; then
        cat "$scratch/session"
        printf '%s failed\nExpected:\n%s\nActual:\n%s\n' "$name" "$expected" "$actual" >&2
        exit 1
    fi
}

# Retry immediately after the first failure ages out of the queue.
check_history retry $'exit 0\necho ok\ntrue' false true 'echo ok' false true 'echo ok'
check_history queued $'exit 0\ntrue' false false true
check_history previous $'exit 0\nset ok no\ntest $ok = yes\nset ok yes' \
    'set ok yes' 'test $ok = yes' 'set ok no' 'test $ok = yes'
check_history rules $'exit 0\nfalse\nset bob_regex_blacklist true false\nset bob_regex_whitelist false' \
    'set bob_regex_whitelist false' 'set bob_regex_blacklist true false' false true
check_history immediate $'exit 0\nset bob_delay 0' 'set bob_delay 0' false false
check_history negative $'exit 0\nset bob_delay -1\ntrue' 'set bob_delay -1' false true
check_history exit_only $'exit 0\nset bob_purge_only_on_exit true\ntrue' \
    'set bob_purge_only_on_exit true' false true true
check_history recovered $'exit 0\nset ok no\ntest $ok = yes\nset ok yes; true' \
    'set ok no' 'test $ok = yes' 'set ok yes; true' 'test $ok = yes'
check_history disabled $'exit 0\nset bob_allow_previously_successful false\nset ok no\nset ok yes' \
    'set bob_allow_previously_successful false' 'set ok yes' 'test $ok = yes' 'set ok no' 'test $ok = yes'
check_history private $'exit 0\ntrue' ' echo private' true

# A user-defined filter takes precedence over Fish's leading-space default.
cat >"$XDG_CONFIG_HOME/fish/config.fish" <<'FISH'
function fish_should_add_to_history
    test "$argv[1]" != 'echo hidden'
end
FISH
check_history custom $'exit 0\n echo visible\ntrue' 'echo hidden' ' echo visible' true
check_history reload $'exit 0\nsource conf.d/bob.fish\nemit bob_uninstall\ntrue' \
    'source conf.d/bob.fish' 'echo hidden' 'emit bob_uninstall' 'echo hidden' true
