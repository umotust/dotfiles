function _fzf_select() {
  if command -v fzf >/dev/null 2>&1; then
    fzf "$@"
    return $?
  fi

  local items choice
  items=$(cat) || return 1
  printf '%s\n' "$items" | awk '{ printf "%d) %s\n", NR, $0 }' >&2
  printf 'Select index: ' >&2
  IFS= read -r choice </dev/tty || return 1
  case "$choice" in
    ''|*[!0-9]*) return 1 ;;
  esac
  printf '%s\n' "$items" | awk -v choice="$choice" 'NR == choice { print; found = 1 } END { exit !found }'
}

function bm() {
  local URL colors
  colors=0
  if [ -t 2 ] && [ "${TERM:-dumb}" != dumb ]; then
    colors=$(tput colors 2>/dev/null) || colors=0
  fi
  URL=$(${DEVEL_PATH}/python/parse_plist_bookmark.py \
    | awk -v colors="$colors" '
      BEGIN {
        if (colors > 0) {
          category_color = "\033[36m"
          title_color = "\033[33m"
          url_color = "\033[32m"
          reset = "\033[0m"
        }
      }
      {
        if (!match($0, /"http[^"]*"/)) {
          print
          next
        }
        prefix = substr($0, 1, RSTART - 1)
        url = substr($0, RSTART, RLENGTH)
        suffix = substr($0, RSTART + RLENGTH)
        if (match(prefix, /^[^[:space:]]+[[:space:]]+/)) {
          category = substr(prefix, 1, RLENGTH)
          title = substr(prefix, RLENGTH + 1)
          printf "%s%s%s%s%s%s%s%s%s%s\n", category_color, category, reset, title_color, title, reset, url_color, url, reset, suffix
        } else {
          print $0
        }
      }' \
    | _fzf_select --no-sort --ansi --header="category title url" \
    | awk '{ gsub(/\033\[[0-9;]*m/, ""); print }' \
    | ggrep -Eo "\"http.*\"" \
    | sed 's/"//g')
  [ -z "$URL" ] && return || open "$URL"
}

# TODO: query
function his() {
  local URL
  URL=$(sqlite3 ~/Library/Safari/History.db < <(echo \
    'select distinct items.visit_count,items.url, visits.title ' \
      'from history_items as items ' \
        'inner join history_visits as visits ' \
        'on items.id = visits.history_item ' \
        'order by items.visit_count') \
    | sort -n -k1n,1 -k2 \
    | _fzf_select --tac --no-sort)
  [ -z "$URL" ] && return || open "$URL"
}

function cdd() {
  cd "$DEVEL_PATH/$1"
}

function cddc() {
  cd ~/Documents/$1
}

function cddw() {
  cd ~/Downloads/$1
}

function cdpc() {
  cd ~/Pictures/$1
}

function clipboard() {
  cat ${1} | pbcopy
}

function iploc() {
  curl -s http://ip-api.com/json/${1}
}

function dsh() {
  # Ex. pdsh -w 'server-[0,1,2]' ${@} | dshbak
  pdsh ${@} | dshbak
}

function plot() {
  SRC=${1:-"-"}
  OPTS=$2
  X_COL=1
  Y_COL=2
  CMD="set terminal dumb;"
  if [ -n "${OPTS}" ]; then
    CMD="$CMD $OPTS"
  fi
  CMD="$CMD plot '$SRC' using $X_COL:$Y_COL with points"
  bash -xc "gnuplot -p -e \"${CMD}\""
}

function sshf() {
  local HOST
  HOST=$(grep "^Host " ~/.ssh/config | awk '{print $2}' | _fzf_select --header="Host")
  [ -z "$HOST" ] && return || bash -cx "ssh ${*} $HOST"
}

function trw() {
  tmux rename-window ${@}
}

function weather() {
  curl wttr.in/$@
}

function mac() {
  # $1: MAC address
  # Convert MAC address to lowercase and replace '-' with ':'
  MAC=$(echo ${1} | sed 's/-/:/g' | tr '[:upper:]' '[:lower:]')
  curl https://www.macvendorlookup.com/api/v2/${MAC}
}
