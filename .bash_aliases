# Shared by zsh and bash.

# -- shell --

alias dot-local='cd ~/dotfiles'
alias dot-codespace='cd /workspaces/.codespaces/.persistedshare/dotfiles'
alias ls='ls --color=auto'
alias cls='clear'
alias clear-scrollback="clear && printf '\e[3J'"
alias plz='sudo $(fc -ln -1)'
alias ducks='du -cks * | sort -rn | head -n 10'
alias cdnewest='cd "$(ls -1t | head -n 1)"'
alias n='cdnewest'
alias utc='date -u'
alias epoch="perl -MTime::HiRes=time -e 'printf \"%d\n\", time * 1000'"

pbcat() { pbcopy < "$1"; }

# Strip Windows carriage returns from a file, in place
removeCR() { perl -pi -e 's/\r$//' "$1"; }

json_escape() { printf '%s' "$1" | jq -Rsa .; }
json_unescape() { printf '%s' "$1" | jq fromjson; }

brew-installed() { brew leaves | xargs -n1 brew desc; }

# -- git --

alias gs='git status'
alias gd='git diff'
alias gll='git log --show-signature'
alias changed='git log --name-only'
alias githash='git rev-parse --short HEAD'
alias difffiles='git diff master HEAD --compact-summary'
alias gpb='git push origin "$(git branch --show-current)"'
alias pull='git pull --no-rebase origin "$(git branch --show-current)"'
alias gitscrub='git clean -xdf'
alias git-resign="git rebase --exec 'git commit --amend --no-edit -n -S' -i" # add what to rebase on, eg: HEAD~3
alias git-resign-branch='git-resign HEAD'

addExt() { git add "*.$1"; }

# Find commits that added or removed a string
pickaxe() { git log -S "$1"; }

# Drop one commit from the current branch
yankcommit() { git rebase --rebase-merges --onto "$1^" "$1"; }

# Untrack files that .gitignore now covers
git-repair-gitignore() { git ls-files -ciz --exclude-standard | xargs -0 git rm --cached --; }

# Open every changed file in $EDITOR
diff-open() {
  (cd "$(git rev-parse --show-toplevel)" &&
    git diff --name-only -z | xargs -0 sh -c '${EDITOR:-vi} "$@" </dev/tty' _)
}

# New branch named after two random short words
grck() {
  local words
  words=$(grep -E '^[a-z]{1,5}$' /usr/share/dict/words | sort -R | head -n 2 | paste -sd- -)
  [ -n "$words" ] && git checkout -b "joshspicer/$words"
}

# -- network --

ipaddr() {
  local ip
  ip=$(curl --silent ifconfig.io)
  echo "$ip"
  printf '%s' "$ip" | pbcopy
}

# Print where a URL ends up after redirects
follow_redirects() { curl -sLI -o /dev/null -w '%{url_effective}\n' "$1"; }

# Print a saved setting from ~/.transfer_<name>, asking for it the first time
_transfer_setting() {
  local file="$HOME/.transfer_$1" value
  if [ ! -e "$file" ]; then
    printf 'transfer.sh %s: ' "$1" >/dev/tty
    if [ "$1" = password ]; then
      read -rs value </dev/tty
      echo >/dev/tty
    else
      read -r value </dev/tty
    fi
    (umask 077 && printf '%s\n' "$value" >"$file")
  fi
  cat "$file"
}

# Upload to your own transfer.sh server:
#   transfer <file|directory>    or    ... | transfer <name>
transfer() {
  if [ $# -eq 0 ]; then
    printf 'Usage:\n  transfer <file|directory>\n  ... | transfer <name>\n' >&2
    return 1
  fi

  local name domain login
  name=$(basename "$1")
  [ -t 0 ] && [ -d "$1" ] && name="$name.zip"
  if [ -t 0 ] && [ ! -e "$1" ]; then
    echo "$1: No such file or directory" >&2
    return 1
  fi
  domain=$(_transfer_setting domain)
  login="$(_transfer_setting username):$(_transfer_setting password)"

  if [ ! -t 0 ]; then
    cat
  elif [ -d "$1" ]; then
    (cd "$1" && zip -rq - .)
  else
    cat "$1"
  fi | curl -u "$login" --progress-bar --upload-file - "https://$domain/$name" | cat
}

# Same, encrypted with a passphrase first
transfer-enc() { gpg -ac -o- "$1" | transfer "$(basename "$1").asc"; }

socat-sendfile() { socat -u "FILE:$1" "TCP:$2"; }                       # <file> <host:port>
socat-recvfile() { socat -u "TCP-LISTEN:$1,reuseaddr" "OPEN:$2,creat"; } # <port> <file>

socat-listen() {
  [ $# -eq 1 ] || { echo 'Usage: socat-listen <port>' >&2; return 1; }
  socat "file:$(tty),raw,echo=0" "tcp-listen:$1"
}

socat-connect() {
  [ $# -eq 2 ] || { echo 'Usage: socat-connect <ip> <port>' >&2; return 1; }
  socat "exec:'bash -li',pty,stderr,setsid,sigint,sane" "tcp:$1:$2"
}

# Read a Bluetooth Low Energy device's characteristics by MAC address
gattMAC() { ssh ubuntu01 gatttool -b "$1" --characteristics; }

# Watch the router's traffic in Wireshark
mitm_router() { ssh router tcpdump -i eth0 -U -s0 -w - 'not port 22' | wireshark -k -i -; }

mitm_proxy_enable() {
  networksetup -setwebproxy wi-fi localhost 8080
  networksetup -setwebproxystate wi-fi on
  networksetup -setsecurewebproxy wi-fi localhost 8080
  networksetup -setsecurewebproxystate wi-fi on
  mitmproxy
}

mitm_proxy_disable() {
  networksetup -setwebproxystate wi-fi off
  networksetup -setsecurewebproxystate wi-fi off
}

# -- containers --

alias dockershell='docker run --rm -it --entrypoint=/bin/bash'
alias dockershellsh='docker run --rm -it --entrypoint=/bin/sh'
alias rm-imgs='docker rmi -f $(docker images -a -q)'
alias rm-containers-force='docker ps -q | xargs docker rm -f'
alias rm-docker-nuclear='rm-containers-force; rm-imgs; docker system prune; docker builder prune'

# Download from YouTube or Nebula into the current folder: yt-dl <url> [yt-dlp options]
# Nebula links ask for your token. To update yt-dlp: docker rmi yt-dl
yt-dl() {
  docker image inspect yt-dl >/dev/null 2>&1 || docker build -t yt-dl - <<'DOCKER' || return
FROM python:3.13-slim
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git ffmpeg && pip install -q "yt-dlp[default] @ git+https://github.com/yt-dlp/yt-dlp" deno
DOCKER

  local token=
  case "$*" in
    *nebula.tv/*)
      printf 'Nebula token: '
      read -rs token
      echo
      token=$(printf '%s' "$token" | tr -d '[:space:]')
      [ -n "$token" ] || { echo 'No token given' >&2; return 1; }
      ;;
  esac

  NEBULA_TOKEN=$token docker run --rm -it -e NEBULA_TOKEN -v "$PWD:/work" -w /work yt-dl bash -c '
    if [ -n "$NEBULA_TOKEN" ]; then
      printf "# Netscape HTTP Cookie File\nnebula.tv\tFALSE\t/\tTRUE\t0\tnebula_auth.apiToken\t%s\n" "$NEBULA_TOKEN" >/tmp/cookies
      set -- --cookies /tmp/cookies "$@"
    fi
    unset NEBULA_TOKEN
    exec yt-dlp -S res:720 --no-mark-watched "$@"' _ "$@"
}

# Shell in an image, with the current folder mounted
_docker_here() {
  local shell=$1 dir=${PWD##*/}
  shift
  docker run --rm -it --entrypoint="$shell" -v "$PWD:/$dir" -w "/$dir" "$@"
}
dockershellhere() { _docker_here /bin/bash "$@"; }
dockershellshhere() { _docker_here /bin/sh "$@"; }
mcr() { dockershellhere mcr.microsoft.com/devcontainers/base; }

inspect-dev-container-metadata-from-image() {
  docker image inspect "$1" | jq '.[0].Config.Labels."devcontainer.metadata" | fromjson'
}

# Create a codespace and connect: new-cs <owner/repo> [target] [machine]
new-cs() {
  local name fields=(-F location=WestUs2 -F "vscs_target=${2:-ppe}")
  [ -n "$3" ] && fields+=(-F "machine=$3")
  name=$(gh api -X POST "repos/$1/codespaces" "${fields[@]}" --jq .name) || return
  echo "$name"
  gh cs ssh -c "$name"
}
new-cs-cxc() { new-cs github/codespaces-service ppe largePremiumLinux; }
new-cs-dev-test() { new-cs joshspicer/almost-empty development; }
