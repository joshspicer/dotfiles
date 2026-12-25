# -- environment --

export GPG_TTY=$TTY
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"

# Folder of nvm's default node, found without loading nvm (which is slow).
nvm_default_bin() {
  local version=default
  while [[ -r "$NVM_DIR/alias/$version" ]]; do
    version=$(<"$NVM_DIR/alias/$version")
  done
  [[ $version == (node|stable) ]] && version='*'
  print -r -- $NVM_DIR/versions/node/v${~version#v}(|.*)/bin(NnOn[1])
}

# Folders that don't exist are skipped, and repeats are dropped.
typeset -U path
path=(
  ~/.cargo/bin(N)
  $(nvm_default_bin)
  /opt/homebrew/bin(N)
  ~/.yarn/bin(N)
  ~/.config/yarn/global/node_modules/.bin(N)
  $path
)
unfunction nvm_default_bin

# Load nvm itself the first time it's used.
if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  nvm() {
    unfunction nvm
    . "$NVM_DIR/nvm.sh"
    [[ -s "$NVM_DIR/bash_completion" ]] && . "$NVM_DIR/bash_completion"
    nvm "$@"
  }
fi

autoload -Uz compinit && compinit

# -- aliases --

[[ -r ~/.bash_aliases ]] && . ~/.bash_aliases

if [[ "$OSTYPE" == darwin* ]]; then
  alias tailscale="/Applications/Tailscale.app/Contents/MacOS/Tailscale"
fi

# -- prompt --
# Left: [exit code](venv) …/last/two %    Right: git branch

setopt prompt_subst

# No git info in paths containing this (large repos are slow).
GIT_INFO_EXCLUDE_SUBSTRING="electron"

git_branch() {
  [[ "$PWD" == *"$GIT_INFO_EXCLUDE_SUBSTRING"* ]] && return
  local branch
  branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null) || return
  print -r -- " ${branch//\%/%%}"  # Powerline branch symbol
}

PROMPT='%(?..%F{red}[%?]%f)%F{green}${VIRTUAL_ENV:+(${VIRTUAL_ENV:t})}%f %F{blue}%(3~|…/%2~|%~)%f %# '
RPROMPT='%F{yellow}$(git_branch)%f'
