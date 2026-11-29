
[ -f ~/.shrc ] && source ~/.shrc

# plugin
ZINIT_FILE=""
if [ -f "$HOME/.zinit/bin/zinit.zsh" ]; then
  ZINIT_FILE="$HOME/.zinit/bin/zinit.zsh"
elif [ -f "$HOME/.local/share/zinit/zinit.git/zinit.zsh" ]; then
  ZINIT_FILE="$HOME/.local/share/zinit/zinit.git/zinit.zsh"
fi

if [ -n "$ZINIT_FILE" ]; then
  source "$ZINIT_FILE"
  autoload -Uz _zinit
  (( ${+_comps} )) && _comps[zinit]=_zinit
  zinit light zsh-users/zsh-syntax-highlighting
  zinit light zsh-users/zsh-autosuggestions
  zinit light zsh-users/zsh-completions
  zinit light chrissicool/zsh-256color
  zinit light olets/zsh-abbr

  # plugin settings
  # zsh-syntax-highlighting
  typeset -A ZSH_HIGHLIGHT_STYLES
  ZSH_HIGHLIGHT_STYLES[history-expansion]='fg=cyan'
fi

# complete
setopt CORRECT
setopt COMPLETE_IN_WORD
setopt LIST_PACKED
[ -e ~/.zsh_completions.local.zsh ] && source ~/.zsh_completions.local.zsh
autoload -U compinit && compinit
autoload -U +X bashcompinit && bashcompinit
zstyle ':completion:*:default' menu select=1
zstyle ':completion::complete:*' use-cache true
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' 'r:|=*' 'l:|=* r:|=*'
bindkey "^P" history-beginning-search-backward
bindkey "^N" history-beginning-search-forward

# color
if [ -e /etc/DIR_COLORS ]; then
  eval "$(dircolors /etc/DIR_COLORS)"
fi
autoload -U colors && colors
zstyle ':completion:*' list-colors "${LS_COLORS}"

# history
export HISTFILE=~/.zsh_history
export SAVEHIST=100000
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt EXTENDED_HISTORY

# git
autoload -Uz vcs_info
precmd_vcs_info() { vcs_info }
precmd_functions+=( precmd_vcs_info )
zstyle ':vcs_info:git:*' formats '%F{039}%b%f' # Use any powerline font such as 'Ricty for Powerline'.
zstyle ':vcs_info:*' actionformats '[%F{039}%b%f|%a]'

# ls color
export LSCOLORS=gxfxcxdxbxegedabagacad

# Environment variables
export RSYNC_EXCLUDES=("${(@)EXCLUDES/#/--exclude=}")
export RSYNC_OPTS=('-avz' '--progress' '--partial' $RSYNC_EXCLUDES)

# Prompt
setopt PROMPT_SUBST
#for i in {0..255}; do print -Pn "%K{$i}  %k%F{$i}${(l:3::0:)i}%f " ${${(M)$((i%6)):#3}:+$'\n'}; done
PROMPT="\$vcs_info_msg_0_:%F{050}%~%f❯ "
if [ -n "${CONTAINER_PROMPT_MARKER:-}" ]; then
  PROMPT="${CONTAINER_PROMPT_MARKER}${PROMPT}"
fi

[ -f ~/.functions.sh ] && source ~/.functions.sh
[ -f ~/.abbrs ] && source ~/.abbrs
[ -f ~/.completions.zsh ] && source ~/.completions.zsh
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
