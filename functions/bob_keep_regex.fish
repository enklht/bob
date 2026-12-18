function bob_keep_regex -a command exit_code
    _bob_matches_regex "$command" $bob_regex_whitelist
end
