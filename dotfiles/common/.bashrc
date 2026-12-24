# .bashrc

# Source global definitions
if [ -f /etc/bashrc ]; then
    . /etc/bashrc
fi

# User specific environment
if ! [[ "$PATH" =~ "$HOME/.local/bin:$HOME/bin:" ]]; then
    PATH="$HOME/.local/bin:$HOME/bin:$PATH"
fi

if ! [[ "$PATH" =~ "$HOME/.cargo/bin:" ]]; then
    PATH="$HOME/.cargo/bin:$PATH"
fi
export PATH

# Uncomment the following line if you don't like systemctl's auto-paging feature:
# export SYSTEMD_PAGER=

# User specific aliases and functions
if [ -d ~/.bashrc.d ]; then
    for rc in ~/.bashrc.d/*; do
        if [ -f "$rc" ]; then
            . "$rc"
        fi
    done
fi
unset rc

# opencode — matt uses the npm-global install; sigint may use the official
# ~/.opencode/bin installer. Missing PATH dirs are ignored, so both are safe.
export PATH="$HOME/.npm-global/bin:$HOME/.opencode/bin:$PATH"

# Everything below is for interactive shells only.
[[ $- == *i* ]] || return

# Highlight directories in Cyan and Executables in Mint Green
export LS_COLORS="di=01;38;5;81:ex=01;38;5;48:"
command -v eza >/dev/null 2>&1 && alias ls='eza'


# Define the colors
CYAN='\[\e[38;5;81m\]'    # Approximates #33CCFF
MINT='\[\e[38;5;48m\]'    # Approximates #00FF99
WHITE='\[\e[37m\]'
RESET='\[\e[0m\]'

# A minimalist prompt: [directory] >
export PS1="${CYAN}\w ${MINT}❯ ${RESET}"


alias llama_start='~/git/llama-cpp/build/bin/llama-server --model ~/models/deepseek-r1-8b-q4_k_m.gguf --host 127.0.0.1 --port 8081 --gpu-layers 35'

# Fix SSH issues (including delete key) using kitty's ssh kitten
alias ssh='kitty +kitten ssh'

command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"

# BASH_EXECUTION_STRING is set for `bash -ic CMD`; exec would drop CMD.
if [ -t 1 ] && [ -z "$BASH_EXECUTION_STRING" ]; then
  # Ensure we switch to zsh if available
  if [ -x /usr/bin/zsh ]; then
      export SHELL=/usr/bin/zsh
      exec /usr/bin/zsh
  fi
fi


[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
