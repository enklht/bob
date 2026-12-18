function _bob_matches_regex -a command
    for pattern in $argv[2..]
        string match --regex --quiet -- "$pattern" "$command"; and return 0
    end
    return 1
end
