test_no_checksum_tool_queues_no_blank_key() {
  local home toolbin dir tool dirs
  home=$(new_home no-checksum)
  forge_home "$home"
  toolbin="$home/toolbin"
  mkdir -p "$toolbin"
  IFS=: read -ra dirs <<< "$PATH"
  for dir in "${dirs[@]}"; do
    for tool in "$dir"/*; do
      case "${tool##*/}" in shasum|sha256sum) continue ;; esac
      [ -x "$tool" ] && [ ! -e "$toolbin/${tool##*/}" ] && ln -s "$tool" "$toolbin/${tool##*/}"
    done
  done
  with_home "$home" "$ROOT/bin/fm-pr-check.sh" delivery https://github.com/o/r/pull/8 >/dev/null \
    || fail 'could not register the owned delivery'
  registered_checks "$home" >/dev/null
  printf '[{"id":12,"user":{"login":"maintainer"},"author_association":"OWNER","body":"x","html_url":"https://github.com/o/r/pull/8#issuecomment-12","updated_at":"2026-09-16T08:01:00Z"}]\n' \
    > "$home/forge/comments.json"
  ( PATH="$toolbin" registered_checks "$home" ) >/dev/null 2>&1 && echo "check: succeeded" || echo "check: reported failure"
  echo "wake-queue: $(cat "$home/state/.wake-queue" 2>/dev/null)"
  echo "pending: $(jq -c '[.records[0].pending[].token]' "$home/data/delivery/contributions.json")"
  echo "notified: $(jq -c '.records[0].notified // []' "$home/data/delivery/contributions.json")"
  if grep -E $'contribution-(\t|$)' "$home/state/.wake-queue" >/dev/null 2>&1; then
    fail 'a blank contribution key was queued'
  fi
  jq -e '.records[0].pending | length == 1' "$home/data/delivery/contributions.json" >/dev/null \
    || fail 'the signal was lost instead of staying pending'
  jq -e '(.records[0].notified // []) | length == 0' "$home/data/delivery/contributions.json" >/dev/null \
    || fail 'the signal was marked notified without a wake'
  pass 'with no checksum tool the signal stays pending and no blank-key wake is queued'
}
