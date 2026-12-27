function t --description 'Attach to tmux session (default "main"), creating it if needed'
    set -l name main
    test (count $argv) -gt 0; and set name $argv[1]
    tmux new-session -A -s $name
end
