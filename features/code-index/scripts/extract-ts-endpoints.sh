#!/usr/bin/env bash
# extract-ts-endpoints.sh <repo-dir> -> endpoints.json on stdout: [{file,line,method,path}]. Skip count on stderr. Never runs repo code (grep + jq only).
# Matches `this.http.<get|post|put|delete|patch>[<T>]('lit'|"lit"|`lit`` with the literal on the same line, followed by , or ). Anything else is skipped and counted.
# Path: query/fragment dropped (never stored), scheme+host dropped, leading ${..} dropped, other ${..} -> {*}, one leading slash, no trailing slash.
# shortcut: single-line regex, not a TS parser (multi-line calls, variables, concatenation are skipped); a ${..} containing a nested } or backtick is skipped.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
d=${1:?usage: extract-ts-endpoints.sh <repo-dir>}; [ -d "$d/src" ] || { echo '[]'; exit 0; }
re='this\.http\.(get|post|put|delete|patch)(<[^>(]*>)?\([[:space:]]*(["'"'"'`])([^"'"'"'`]*)\3[[:space:]]*[,)]'
# GNU grep only (rg's gitignore/hidden-file rules would make output depend on what is installed); node_modules, dist and hidden dirs/files excluded
find_calls() { grep -rnE --include='*.service.ts' --exclude='.*' --exclude-dir=node_modules --exclude-dir=dist --exclude-dir='.*' 'this\.http\.' src; }
head_re='^this\.http\.(get|post|put|delete|patch)([^A-Za-z0-9_]|$)'
skipped=0; out=$(mktemp); trap 'rm -f "$out"' EXIT
cd "$d"
while IFS=: read -r file line text; do
  rest=$text
  while [[ $rest == *this.http.* ]]; do   # every call on the line, not just the first
    rest=${rest#*this.http.}; seg="this.http.$rest"
    if [[ $seg =~ ^$re ]]; then
      m=${BASH_REMATCH[1]}; p=${BASH_REMATCH[4]}
      # substitute ${..} BEFORE cutting at ?/# (a ternary inside ${..} contains them); a leftover ${ or stray brace is unbalanced/nested -> skip
      p=$(sed -E 's#^\$\{[^}]*\}##; s#^[A-Za-z][A-Za-z0-9+.-]*://[^/]*##; s#\$\{[^}]*\}#{*}#g' <<<"$p")
      chk=${p//'{*}'/}; [[ $chk != *[\{\}\$]* ]] || { skipped=$((skipped+1)); continue; }
      p=${p%%[?#]*}
      p=$(sed -E 's#^/*#/#; s#/+$##' <<<"$p")
      jq -cn --arg f "$file" --argjson l "$line" --arg m "${m^^}" --arg p "${p:-/}" '{file:$f,line:$l,method:$m,path:$p}' >>"$out"
    elif [[ $seg =~ $head_re ]]; then skipped=$((skipped+1)); fi
  done
done < <(find_calls | LC_ALL=C sort -t: -k1,1 -k2,2n)
log "skipped $skipped non-literal/multi-line/unbalanced http call(s)"
jq -s '.' "$out"
