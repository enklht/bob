function _bob_on_postexec --on-event fish_postexec -a command
    set -l exit_code $status

    if set -l index (contains --index -- "$command" $_bob_queue)
        set --erase _bob_queue[$index]
    end

    # Kept commands still occupy a slot so older failures age out.
    set -l entry ''
    if not _bob_matches_rule keep "$command" "$exit_code" $bob_keep_rules
        if _bob_matches_rule drop "$command" "$exit_code" $bob_drop_rules
            set entry "$command"
        else if test "$bob_debug" = true
            echo [bob] no rule matched
        end
    end

    if test "$bob_debug" = true
        if test -n "$entry"
            echo [bob] dropping
        else
            echo [bob] keeping
        end
    end
    set --prepend --global _bob_queue "$entry"
end
