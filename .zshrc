# Lines configured by zsh-newuser-install
HISTFILE=~/.histfile
HISTSIZE=1000
SAVEHIST=1000
unsetopt beep
bindkey -v
# End of lines configured by zsh-newuser-install

# Aliases
## config storage
alias config='/usr/bin/git --git-dir=$HOME/workspace/dotFiles --work-tree=$HOME'
## tmux
alias ta='tmux attach -t $1'
## vim
alias vi='vim' 

### Antigen ###
if [ -z ${ANTIGEN_INIT} ]; then
    # Load Antigen
    source ~/antigen.zsh
    # Load Antigen configurations
    antigen init ~/.antigenrc
    export ANTIGEN_INIT=1
fi

### Starship ###
eval "$(starship init zsh)"


### Local binaries (claude, etc.) ###
export PATH="$HOME/.local/bin:$PATH"
