#
# .zshrc
#
# @author Jeff Geerling
#

# Colors.
unset LSCOLORS
export CLICOLOR=1
export CLICOLOR_FORCE=1

# Don't require escaping globbing characters in zsh.
unsetopt nomatch

# Nicer prompt.
export PS1=$'\n'"%F{green} %*%F %3~ %F{white}"$'\n'"$ "

# Enable plugins.
plugins=(git brew history kubectl history-substring-search)

# Custom $PATH with extra locations.
export PATH=$HOME/Library/Python/3.8/bin:/opt/homebrew/bin:/usr/local/bin:/usr/local/sbin:$HOME/bin:$HOME/go/bin:/usr/local/git/bin:$HOME/.composer/vendor/bin:$PATH

# Bash-style time output.
export TIMEFMT=$'\nreal\t%*E\nuser\t%*U\nsys\t%*S'

# Include alias file (if present) containing aliases for ssh, etc.
if [ -f ~/.aliases ]
then
  source ~/.aliases
fi

# Set architecture-specific brew share path.
arch_name="$(uname -m)"
if [ "${arch_name}" = "x86_64" ]; then
    share_path="/usr/local/share"
elif [ "${arch_name}" = "arm64" ]; then
    share_path="/opt/homebrew/share"
else
    echo "Unknown architecture: ${arch_name}"
fi

# Allow history search via up/down keys.
source ${share_path}/zsh-history-substring-search/zsh-history-substring-search.zsh
bindkey "^[[A" history-substring-search-up
bindkey "^[[B" history-substring-search-down

# Git aliases.
alias gs='git status'
alias gc='git commit'
alias gp='git pull --rebase'
alias gcam='git commit -am'
alias gl='git log --graph --pretty=format:"%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset" --abbrev-commit'

# Completions.
autoload -Uz compinit && compinit
# Case insensitive.
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'm:{[:lower:][:upper:]}={[:upper:][:lower:]} l:|=* r:|=*' 'm:{[:lower:][:upper:]}={[:upper:][:lower:]} l:|=* r:|=*' 'm:{[:lower:][:upper:]}={[:upper:][:lower:]} l:|=* r:|=*'

# Git upstream branch syncer.
# Usage: gsync master (checks out master, pull upstream, push origin).
function gsync() {
 if [[ ! "$1" ]] ; then
     echo "You must supply a branch."
     return 0
 fi

 BRANCHES=$(git branch --list $1)
 if [ ! "$BRANCHES" ] ; then
    echo "Branch $1 does not exist."
    return 0
 fi

 git checkout "$1" && \
 git pull upstream "$1" && \
 git push origin "$1"
}

# Tell homebrew to not autoupdate every single time I run it (just once a week).
export HOMEBREW_AUTO_UPDATE_SECS=604800

# Super useful Docker container oneshots.
# Usage: dockrun, or dockrun [centos7|fedora27|debian9|debian8|ubuntu1404|etc.]
dockrun() {
 docker run -it geerlingguy/docker-"${1:-ubuntu1604}"-ansible /bin/bash
}

# Enter a running Docker container.
function denter() {
 if [[ ! "$1" ]] ; then
     echo "You must supply a container ID or name."
     return 0
 fi

 docker exec -it $1 bash
 return 0
}

# Delete a given line number in the known_hosts file.
knownrm() {
 re='^[0-9]+$'
 if ! [[ $1 =~ $re ]] ; then
   echo "error: line number missing" >&2;
 else
   sed -i '' "$1d" ~/.ssh/known_hosts
 fi
}

# Allow Composer to use almost as much RAM as Chrome.
export COMPOSER_MEMORY_LIMIT=-1

# Ask for confirmation when 'prod' is in a command string.
#prod_command_trap () {
#  if [[ $BASH_COMMAND == *prod* ]]
#  then
#    read -p "Are you sure you want to run this command on prod [Y/n]? " -n 1 -r
#    if [[ $REPLY =~ ^[Yy]$ ]]
#    then
#      echo -e "\nRunning command \"$BASH_COMMAND\" \n"
#    else
#      echo -e "\nCommand was not run.\n"
#      return 1
#    fi
#  fi
#}
#shopt -s extdebug
#trap prod_command_trap DEBUG

# added by Snowflake SnowSQL installer v1.2
export PATH=/Applications/SnowSQL.app/Contents/MacOS:$PATH

# Snowflake
alias snowsql=/Applications/SnowSQL.app/Contents/MacOS/snowsql

alias cdr='cd ~/repos'
alias cdrn='cd ~/repos/notes'
alias cdg='cd ~/repos/getalternative'
alias cdga='cd ~/repos/getalternative/automation'
alias cdgpb='cd ~/repos/getalternative/prod-blue-env-config'
alias cdgs='cd ~/repos/getalternative/staging-env-config'
alias cdgd='cd ~/repos/getalternative/demo-env-config'
alias cdgt='cd ~/repos/getalternative/test-env-config'

# ============================================
# N2 SOLUTIONS ADDITIONS
# ============================================
alias cdn='cd ~/repos/n2solutionsio'
# N2 Directory shortcuts (cdn already exists)
alias cdnh='cd ~/repos/n2solutionsio/hub'
alias cdnw='cd ~/repos/n2solutionsio/n2solutions.io'
alias cdni='cd ~/repos/n2solutionsio/infrastructure'
alias cdo='cd ~/Documents/Obsidian\ Vault'

# Cursor - use 'code' like VS Code
alias code='cursor'

# Claude Code
alias cc='claude'
alias ccr='claude --resume'

# Launch Claude Code under the restricted, read-only cluster identity (no Secrets).
# Mints a fresh 8h token with YOUR admin creds, hands the agent the scoped
# kubeconfig, and drops the GitHub token from its env so gh falls back to the
# keyring. (Proxmox/UniFi/etc. secrets still leak via inherited env until the
# agent runs in a real sandbox — see docs/agent-identity-security-model.md Step 0.)
claude-agent() {
  local kc="$HOME/.kube/claude-agent.config"
  local tok server ca
  tok=$(kubectl create token claude-agent -n claude-agent --duration=8h) \
    || { echo "claude-agent: token mint failed (need admin kubeconfig)"; return 1; }
  server=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
  ca=$(kubectl config view --minify --flatten -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
  kubectl --kubeconfig "$kc" config set-cluster homelab-k3s --server="$server" >/dev/null
  kubectl --kubeconfig "$kc" config set clusters.homelab-k3s.certificate-authority-data "$ca" >/dev/null
  kubectl --kubeconfig "$kc" config set-credentials claude-agent --token="$tok" >/dev/null
  kubectl --kubeconfig "$kc" config set-context homelab-k3s \
    --cluster=homelab-k3s --user=claude-agent --namespace=ai-org >/dev/null
  kubectl --kubeconfig "$kc" config use-context homelab-k3s >/dev/null
  chmod 600 "$kc"
  KUBECONFIG="$kc" env -u GITHUB_TOKEN -u GITHUB_PERSONAL_ACCESS_TOKEN claude "$@"
}

# 1Password - Load N2 secrets into environment
n2secrets() {
    echo "Loading N2 Solutions secrets..."
    export ANTHROPIC_API_KEY=$(op read "op://n2solutions/Anthropic API/credential" 2>/dev/null) && echo "  ✓ ANTHROPIC_API_KEY" || echo "  ✗ ANTHROPIC_API_KEY not found"
    export GITHUB_TOKEN=$(op read "op://homelab-ops/n2-orchestrator Github Classic PAT/token" 2>/dev/null) && echo "  ✓ GITHUB_TOKEN" || echo "  ✗ GITHUB_TOKEN not found"
    export PROXMOX_PASSWORD=$(op read "op://homelab/ProxMox Login/password" 2>    /dev/null) && echo "  ✓ PROXMOX_PASSWORD" || echo "  ✗ PROXMOX_PASSWORD not found" 
    export PROXMOX_TOKEN_SECRET=$(op read "op://homelab/proxmox-automation-token-secret/Secret" 2>/dev/null) && echo "  ✓ PROXMOX_TOKEN_SECRET" || echo "  ✗ PROXMOX_TOKEN_SECRET not found"
    export CLOUDFLARE_API_TOKEN=$(op read "op://n2solutions/Cloudflare API/credential" 2>/dev/null) && echo "  ✓ CLOUDFLARE_API_TOKEN" || echo "  ✗ CLOUDFLARE_API_TOKEN not found"
    export UNIFI_API=$(op item get "unifi-terraform-env" --vault homelab --fields label=UNIFI_API 2>/dev/null) && echo "  ✓ UNIFI_API" || echo "  ✗ UNIFI_API not found"
    export UNIFI_USERNAME=$(op read "op://homelab/unifi-terraform-env/username" 2>/dev/null) && echo "  ✓ UNIFI_USERNAME" || echo "  ✗ UNIFI_USERNAME not found"
    export UNIFI_PASSWORD=$(op read "op://homelab/unifi-terraform-env/password" 2>/dev/null) && echo "  ✓ UNIFI_PASSWORD" || echo "  ✗ UNIFI_PASSWORD not found"
    export UNIFI_INSECURE=true
    echo "Done."
}

# Auto-load secrets on shell startup (requires 1Password auth if session expired)
n2secrets

export GITHUB_PERSONAL_ACCESS_TOKEN=$GITHUB_TOKEN

# Quick Claude Code in directory
ccd() {
    cd "${1:-.}" && claude
}

# Create new repo in n2solutionsio org
n2repo() {
    if [ -z "$1" ]; then
        echo "Usage: n2repo <repo-name> [--private]"
        return 1
    fi
    local visibility="${2:---public}"
    cd ~/repos/n2solutionsio
    gh repo create "n2solutionsio/$1" "$visibility" --clone
    cd "$1"
}
alias k='kubectl'
alias clean-kube-jobs='kubectl delete jobs -n alternative --field-selector status.successful=1'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'
alias forward-dagit='kubectl port-forward svc/dagster-app-dagit -n alternative 8080:80'
alias forward-rabbit='kubectl -n rabbitmq port-forward alt-amqp-server-0 15672:15672'
alias forward-roach='kubectl -n cockroachdb port-forward cockroachdb-0 26257:26257'
alias forward-roach-console='kubectl -n cockroachdb port-forward service/cockroachdb-public 8080:8080'
alias grep='grep --color=auto'
alias l.='ls -d .* --color=auto'
alias ll='ls -l --color=auto'
alias ls='ls --color=auto'
export PATH="/opt/homebrew/sbin:$PATH"
export PATH="${PATH}:${HOME}/.krew/bin"


# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/nicknarcise/Downloads/google-cloud-sdk/path.zsh.inc' ]; then . '/Users/nicknarcise/Downloads/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/Users/nicknarcise/Downloads/google-cloud-sdk/completion.zsh.inc' ]; then . '/Users/nicknarcise/Downloads/google-cloud-sdk/completion.zsh.inc'; fi

# Created by `pipx` on 2024-08-10 15:25:21
export PATH="$PATH:/Users/nicknarcise/.local/bin"
#if [ -f "/Users/nicknarcise/.config/fabric/fabric-bootstrap.inc" ]; then . "/Users/nicknarcise/.config/fabric/fabric-bootstrap.inc"; fi

# Golang environment variables
export GOROOT=$(brew --prefix go)/libexec
export GOPATH=$HOME/go
export PATH=$GOPATH/bin:$GOROOT/bin:$HOME/.local/bin:$PATH

# Define the base directory for Obsidian notes
obsidian_base="/Users/nicknarcise/Documents/Obsidian\ Vault/"

# Loop through all files in the ~/.config/fabric/patterns directory
for pattern_file in ~/.config/fabric/patterns/*; do
    # Get the base name of the file (i.e., remove the directory path)
    pattern_name=$(basename "$pattern_file")

    # Unalias any existing alias with the same name
    unalias "$pattern_name" 2>/dev/null

    # Define a function dynamically for each pattern
    eval "
    $pattern_name() {
        local title=\$1
        local date_stamp=\$(date +'%Y-%m-%d')
        local output_path=\"\$obsidian_base/\${date_stamp}-\${title}.md\"

        # Check if a title was provided
        if [ -n \"\$title\" ]; then
            # If a title is provided, use the output path
            fabric --pattern \"$pattern_name\" -o \"\$output_path\"
        else
            # If no title is provided, use --stream
            fabric --pattern \"$pattern_name\" --stream
        fi
    }
    "
done

yt() {
    local video_link="$1"
    fabric -y "$video_link" --transcript
}

### MANAGED BY RANCHER DESKTOP START (DO NOT EDIT)
export PATH="/Users/nicknarcise/.rd/bin:$PATH"
### MANAGED BY RANCHER DESKTOP END (DO NOT EDIT)
