#!/usr/bin/env -S fish -N

cd (status dirname)/..; or exit 1
set -g scratch (mktemp -d); or exit 1
function cleanup --on-event fish_exit
    rm -rf -- "$scratch"
end

set -gx HOME $scratch
set -gx XDG_CONFIG_HOME $scratch/config
set -gx XDG_DATA_HOME $scratch/install
set -gx XDG_CACHE_HOME $scratch/cache
set -gx XDG_STATE_HOME $scratch/state
set -gx FISH_UNIT_TESTS_RUNNING 1
set -gx TERM dumb
set -gx SHELL /bin/sh
set -eg fish_history

# Fisher sources plugin configuration inside a function during updates.
fish -N -c '
    function update_plugin
        source conf.d/bob.fish
        set -g continued true
    end
    update_plugin
    and set -q continued
    and not set -q bob_version
    and not functions -q _bob_setup_history
'; or exit 1

set -gx bob_setup 'set -p fish_function_path ./functions; source conf.d/bob.fish'

# Fisher's install command finishes before Bob sees its first prompt.
fish -N -i -C "$bob_setup" -c '
    emit fish_postexec "fisher install enklht/bob"
    set -q _bob_queue[1]
' 2>$scratch/install.stderr
if test $status -ne 0; or test -s $scratch/install.stderr
    cat $scratch/install.stderr >&2
    exit 1
end

function require_success -a step
    if string match -vq 0 $argv[2..]
        cat $scratch/session >&2
        echo "$step failed" >&2
        exit 1
    end
end

function check_history -a name
    set -lx XDG_DATA_HOME $scratch/$name
    set -l separator (contains -i -- -- $argv); or exit 1
    set -l expected $argv[2..(math $separator - 1)]
    set -l commands $argv[(math $separator + 1)..-1]

    printf '%s\n' $commands 'exit 0' | script -qec 'timeout -k 1s 5s fish -i -C "$bob_setup"' /dev/null >$scratch/session
    require_success "$name session" $pipestatus

    printf '%s\n' $expected 'exit 0' | sort -u >$scratch/expected
    require_success "$name expected history" $pipestatus
    sed -n 's/^- cmd: //p' $XDG_DATA_HOME/fish/fish_history | sort -u >$scratch/actual
    require_success "$name actual history" $pipestatus
    diff -u $scratch/expected $scratch/actual
    require_success "$name" $status
end

check_history retry 'echo ok' true -- false true 'echo ok' false true 'echo ok'
check_history queued true -- false false true
check_history previous 'set ok no' 'test $ok = yes' 'set ok yes' -- \
    'set ok yes' 'test $ok = yes' 'set ok no' 'test $ok = yes'
check_history rules false 'set bob_regex_blacklist true false' 'set bob_regex_whitelist false' -- \
    'set bob_regex_whitelist false' 'set bob_regex_blacklist true false' false true
check_history immediate 'set bob_delay 0' -- 'set bob_delay 0' false false
check_history negative 'set bob_delay -1' true -- 'set bob_delay -1' false true
check_history exit_only 'set bob_purge_only_on_exit true' true -- \
    'set bob_purge_only_on_exit true' false true true
check_history recovered 'set ok no' 'test $ok = yes' 'set ok yes; true' -- \
    'set ok no' 'test $ok = yes' 'set ok yes; true' 'test $ok = yes'
check_history disabled 'set bob_allow_previously_successful false' 'set ok no' 'set ok yes' -- \
    'set bob_allow_previously_successful false' 'set ok yes' 'test $ok = yes' 'set ok no' 'test $ok = yes'
check_history private true -- ' echo private' true

# A user-defined filter takes precedence over Fish's leading-space default.
echo 'function fish_should_add_to_history
    test "$argv[1]" != "echo hidden"
end' >$XDG_CONFIG_HOME/fish/config.fish; or exit 1
check_history custom ' echo visible' true -- 'echo hidden' ' echo visible' true
check_history reload 'source conf.d/bob.fish' 'emit bob_uninstall' true -- \
    'source conf.d/bob.fish' 'echo hidden' 'emit bob_uninstall' 'echo hidden' true
