#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# opencode
case ":$PATH:" in *":$HOME/.opencode/bin:"*) ;; *) export PATH="$HOME/.opencode/bin:$PATH" ;; esac

# >>> Codex installer >>>
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac
# <<< Codex installer <<<

# The next line updates PATH for the Google Cloud SDK.
if [ -f "$HOME/google-cloud-sdk/path.bash.inc" ]; then . "$HOME/google-cloud-sdk/path.bash.inc"; fi

# The next line enables shell command completion for gcloud.
if [ -f "$HOME/google-cloud-sdk/completion.bash.inc" ]; then . "$HOME/google-cloud-sdk/completion.bash.inc"; fi

# Dotfiles repo (see ~/.dotfiles)
alias dots='git --git-dir=$HOME/.dotfiles --work-tree=$HOME'

# Switch active GitHub account (git push uses whichever is active)
#   ghs | ghs work | ghs me | ghs who   (usernames live in untracked ~/.config/ghs.local)
ghs() {
    [ -f ~/.config/ghs.local ] && . ~/.config/ghs.local
    case "$1" in
        who) echo "Active GitHub account: $(gh config get -h github.com user)"; return ;;
        work) gh auth switch -h github.com -u "$GHS_WORK" ;;
        me|personal) gh auth switch -h github.com -u "$GHS_ME" ;;
        "") gh auth switch -h github.com ;;
        *) gh auth switch -h github.com -u "$1" ;;
    esac && echo "Active GitHub account: $(gh api user -q .login)"
}

# tmux: attach to "main" session or create it
alias t='tmux new-session -A -s main'
