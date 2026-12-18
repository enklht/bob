function _bob_matches_rule -a kind command exit_code
    for rule in $argv[4..]
        if $rule "$command" "$exit_code"
            if test "$bob_debug" = true
                echo [bob] "$kind" rule matched: "$rule"
            end
            return 0
        end
    end
    return 1
end
