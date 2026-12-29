# Defer history saving until command completes; only persist successful commands.
# Loaded via env/.config/fzf/config.zsh (functions/*.zsh).

typeset -g __hs_last_entry
typeset -g __hs_last_exit=0

# Commands where exit 1 is a normal result (no match / condition false / diff).
typeset -ga __hs_save_exit1_cmds=(grep rg diff cmp comm test '[')

__hs_cmd_base() {
  local cmd=$1
  # first line, trim leading whitespace, take first token
  cmd=${cmd%%$'\n'*}
  cmd=${cmd#"${cmd%%[![:space:]]*}"}
  cmd=${cmd%%[[:space:]]*}
  print -r -- "$cmd"
}

__hs_should_save() {
  local exit_code=$1 entry=$2
  (( exit_code == 0 )) && return 0

  if (( exit_code == 1 )); then
    local base
    base=$(__hs_cmd_base "$entry")
    (( ${__hs_save_exit1_cmds[(Ie)$base]} )) && return 0
  fi

  return 1
}

zshaddhistory() {
  local entry=$1
  # conservative normalization: trim trailing blank lines/space, drop dangling \
  entry="${entry%"${entry##*[![:space:]]}"}"
  if [[ $entry == *'\' ]]; then
    entry=${entry%\\}
    entry="${entry%"${entry##*[![:space:]]}"}"
  fi
  __hs_last_entry=$entry
  return 1
}

# Wrap precmd so we capture $? before prompt-building clobbers it.
# .zshrc defines precmd() as a plain function and sources fzf config after it,
# so this wrapper runs at source time and preserves the original behavior.
if (( ! ${+functions[__hs_orig_precmd]} )) && (( ${+functions[precmd]} )); then
  functions[__hs_orig_precmd]=$functions[precmd]
  precmd() {
    local __hs_exit=$?
    __hs_last_exit=$__hs_exit

    (exit $__hs_exit)
    __hs_orig_precmd "$@"

    if [[ -n $__hs_last_entry ]] && __hs_should_save $__hs_exit "$__hs_last_entry"; then
      print -rs -- "$__hs_last_entry"
    fi
    __hs_last_entry=
  }
fi
