function _bob_remove_from_history -a retain
    while set -q _bob_queue[1]; and test (count $_bob_queue) -gt "$retain"
        if test -n "$_bob_queue[-1]"
            builtin history delete --case-sensitive --exact -- "$_bob_queue[-1]"
        end
        set --erase _bob_queue[-1]
    end
end
