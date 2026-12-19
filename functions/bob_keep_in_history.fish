function bob_keep_in_history -a command exit_code
    test "$bob_allow_previously_successful" = true
    and test "$_bob_found_in_history" = true
end
