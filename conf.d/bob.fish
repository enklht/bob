status is-interactive; or return

# bob version
set --global bob_version 2.0.0

# Allow to repeat previous command by default
set -q bob_delay; or set --global bob_delay 2

# Purge entries both after `bob_delay` entries and on exit by default
set -q bob_purge_only_on_exit; or set --global bob_purge_only_on_exit false

# Disable debug output by default
set -q bob_debug; or set --global bob_debug false

# Default keep rules
set -q bob_keep_rules; or set --global bob_keep_rules bob_keep_in_history bob_keep_regex

# Default drop rules
set -q bob_drop_rules; or set --global bob_drop_rules bob_drop_failed bob_drop_regex

# Consider `0` the only successful exit code by default
set -q bob_successful_exit_codes; or set --global bob_successful_exit_codes 0

# Don't filter out commands that already have been in the history by default
set -q bob_allow_previously_successful; or set --global bob_allow_previously_successful true

# No active regex patterns by default
set -q bob_regex_whitelist; or set --global bob_regex_whitelist

# No active blacklist regex patterns by default
set -q bob_regex_blacklist; or set --global bob_regex_blacklist

functions -q _bob_on_exit _bob_on_postexec _bob_on_prompt

# Wait for config.fish to define any user history filter.
function _bob_setup_history --on-event fish_prompt
    functions --erase _bob_setup_history
    set -q _bob_history_hook_installed; and return
    set --global _bob_history_hook_installed true

    if functions -q fish_should_add_to_history
        functions --copy fish_should_add_to_history _bob_user_history_filter
    end

    # By fish_preexec, Fish may already have hidden an earlier duplicate.
    function fish_should_add_to_history -a command
        set --global _bob_found_in_history false
        if test "$bob_allow_previously_successful" = true
            and not contains -- "$command" $_bob_queue
            and builtin history search --case-sensitive --exact -- "$command" | read -l hit
            set --global _bob_found_in_history true
        end

        if functions -q _bob_user_history_filter
            _bob_user_history_filter "$command"
        else
            not string match --quiet ' *' -- "$command"
        end
    end
end

function _bob_uninstall --on-event bob_uninstall
    functions --erase _bob_setup_history
    if set -q _bob_history_hook_installed
        functions --erase fish_should_add_to_history
        if functions -q _bob_user_history_filter
            functions --copy _bob_user_history_filter fish_should_add_to_history
            functions --erase _bob_user_history_filter
        end
        set --erase _bob_history_hook_installed
    end
    functions --erase _bob_uninstall
end
