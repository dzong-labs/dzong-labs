#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

org=dzong-labs
template=template
template_ref=${TEMPLATE_REF:-main}
security_config_name=dzong-labs
github_actions_app=15368
admin_role=5
reference_repo=tsong
dco_files=(.githooks/prepare-commit-msg scripts/dco.sh .github/workflows/dco.yml)
placeholders='\{\{(repo|Repo|crate|description|date)\}\}'

usage() {
  cat >&2 <<'EOF'
usage: scripts/new-repo.sh <name> "<description>" [--rust] [--private] [--dry-run]
       scripts/new-repo.sh --check <name> [--rust]

Creates dzong-labs/<name> from dzong-labs/template, or fixes drift in an
existing repository. A pull request fills in the template's placeholders
and brings the DCO files back to the template's.
--rust     moves the template's rust/ layer to the root and requires its checks
--private  creates the repository private
--dry-run  prints each change instead of making it
--check    reports drift from the standard and changes nothing
TEMPLATE_REF compares with another ref of the template, such as an unmerged
branch; a new repository is still generated from the template's main.
EOF
  exit 2
}

mode=apply rust=false visibility=--public dry=false repo='' description=''
while [ $# -gt 0 ]; do
  case "$1" in
    --check) [ $# -ge 2 ] || usage; mode=check; repo=$2; shift ;;
    --rust) rust=true ;;
    --private) visibility=--private ;;
    --dry-run) dry=true ;;
    -*) usage ;;
    *) if [ -z "$repo" ]; then repo=$1; elif [ -z "$description" ]; then description=$1; else usage; fi ;;
  esac
  shift
done
[[ $repo =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || usage
check_crate_name() {
  if [ "$mode" = apply ] && [ "$rust" = true ] && ! [[ ${repo,,} =~ ^[a-z][a-z0-9_-]*$ ]]; then
    echo "a Rust repository's name is also its crate's, so it starts with a letter and has only letters, digits, - and _" >&2
    exit 2
  fi
}
check_crate_name
# The description lands unescaped in README.md, Cargo.toml, lib.rs's //! doc
# comment and the API's JSON, and rustdoc -D warnings reads <, >, `, [, ] and
# bare URLs there as markup.
if [[ $description == *[\"\\\<\>\`\[\][:cntrl:]]* || $description == *'{{'* || $description == *'://'* ]]; then
  echo "the description can't contain quotes, backslashes, <, >, backticks, brackets, URLs, control characters or {{" >&2
  exit 2
fi

full="$org/$repo"
display="${repo^}"
drift=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

report() { echo "$full: $*"; }
drifted() { report "drift: $*"; drift=1; }

change() {
  if [ "$mode" = check ]; then
    return 0
  fi
  if [ "$dry" = true ]; then
    echo "  would run: gh $*"
    if [[ " $* " == *" --input - "* ]]; then sed 's/^/    /'; fi
    return 0
  fi
  gh "$@" > /dev/null
}

compare() {
  local aspect=$1 line differs=0
  local -A have=()
  if [ -z "$2" ]; then
    drifted "$aspect: missing"
    return 1
  fi
  while IFS= read -r line; do have[${line%%=*}]=${line#*=}; done <<< "$2"
  while IFS= read -r line; do
    if [ "${have[${line%%=*}]-}" != "${line#*=}" ]; then
      drifted "$aspect: ${line%%=*}=${have[${line%%=*}]-missing}, want ${line#*=}"
      differs=1
    fi
  done <<< "$3"
  return "$differs"
}

settings_want="allow_squash_merge=true
allow_merge_commit=false
allow_rebase_merge=false
allow_auto_merge=true
delete_branch_on_merge=true
squash_merge_commit_title=COMMIT_OR_PR_TITLE
squash_merge_commit_message=COMMIT_MESSAGES
has_issues=true
has_discussions=true
has_wiki=true
has_projects=true
web_commit_signoff_required=true${description:+
description=$description}"

check_settings() {
  local json
  compare settings "$repo_state" "$settings_want" && return
  json=$(sed -E 's/^(description)=(.*)$/"\1":"\2"/; t; s/^([^=]+)=(true|false)$/"\1":\2/; t; s/^([^=]+)=(.*)$/"\1":"\2"/' <<< "$settings_want" | paste -sd,)
  echo "{$json}" | change api -X PATCH "repos/$full" --input -
}

check_security() {
  local have
  have=$(gh api "repos/$full/immutable-releases" --jq '"enabled=\(.enabled)"' 2> /dev/null || echo enabled=false)
  compare "immutable releases" "$have" enabled=true ||
    change api -X PUT "repos/$full/immutable-releases"

  # GitHub offers private vulnerability reporting on public repositories only.
  if [ "$visibility_now" = public ]; then
    have=$(gh api "repos/$full/private-vulnerability-reporting" --jq '"enabled=\(.enabled)"')
    compare "private vulnerability reporting" "$have" enabled=true ||
      change api -X PUT "repos/$full/private-vulnerability-reporting"
  fi

  have=$(gh api "repos/$full/code-security-configuration" \
    --jq '"configuration=\(.configuration.name)", "status=\(.status | sub("^(enforced|attaching|updating)$"; "attached"))"' 2> /dev/null || true)
  if ! compare "code security" "${have:-configuration=none}" "configuration=$security_config_name
status=attached"; then
    echo "{\"scope\":\"selected\",\"selected_repository_ids\":[$repo_id]}" |
      change api -X POST "orgs/$org/code-security/configurations/$security_config/attach" --input -
  fi
}

# Each required check, a tab, and the workflow that reports it. A rust/
# layer that is moving to the root counts before its pull request merges,
# so its checks are required from the start. A gate job's id ends in
# passed, and its check is its name; a name that could break the ruleset's
# JSON, or an expression GitHub would expand, isn't one.
required_checks() {
  local dirs=(.github/workflows)
  [ "$rust" = true ] && [ "$from_template" = true ] && [ -d "$tmp/repo/rust" ] && dirs+=(rust/.github/workflows)
  {
    printf 'dco\t.github/workflows/dco.yml\n'
    git -C "$tmp/repo" grep -HE "^ *(- )?languages?: *['\"]?[a-z-]+['\"]?[[:space:]]*\$" -- "${dirs[@]/%//codeql.yml}" |
      sed -E "s/^([^:]+):.*languages?: *['\"]?([a-z-]+).*/Analyze (\2)\t\1/" || true
    git -C "$tmp/repo" ls-files -z -- "${dirs[@]}" | (cd "$tmp/repo" && xargs -0r awk '
      function flush() { if (name ~ /^[A-Za-z0-9 _.()-]+$/) print name "\t" file; name = "" }
      FNR == 1 { flush() }
      /^  [A-Za-z0-9_-]*passed:[[:space:]]*$/ { flush(); file = FILENAME; name = $1; sub(/:$/, "", name); next }
      name != "" && /^    name:/ { name = $0; sub(/^    name: *["\047]?/, "", name); sub(/["\047]?[[:space:]]*$/, "", name) }
      name != "" && /^  [^ ]/ { flush() }
      END { flush() }')
  } | sort -u
}

# A queued pull request waits for its required checks on the merge_group
# event, so a workflow that doesn't run on it would hold the queue until
# it times out.
queue_blockers() {
  cut -f2 <<< "$1" | sort -u | while IFS= read -r file; do
    git -C "$tmp/repo" grep -qE '^  merge_group:' -- "$file" || echo "$file"
  done
}

ruleset_state() {
  local id
  id=$(sed -n "s/^$1=//p" <<< "$rulesets")
  [ -n "$id" ] || return 0
  gh api "repos/$full/rulesets/$id" --jq '
    "enforcement=\(.enforcement)", "target=\(.target)",
    "bypass=\([.bypass_actors[] | "\(.actor_type):\(.actor_id):\(.bypass_mode)"] | join(","))",
    "include=\(.conditions.ref_name.include | join(","))",
    "exclude=\(.conditions.ref_name.exclude | join(","))",
    "rules=\([.rules[].type] | sort | join(","))",
    (.rules[] | select(.type == "pull_request").parameters |
      "merge=\(.allowed_merge_methods | join(","))",
      "review=\([.required_approving_review_count, .dismiss_stale_reviews_on_push,
        .require_code_owner_review, .require_last_push_approval, .required_review_thread_resolution,
        .require_extra_approval_for_unattributed_changes, .dismissal_restriction.enabled,
        (.required_reviewers | length)] | map(tostring) | join(","))"),
    (.rules[] | select(.type == "required_status_checks").parameters |
      "checks=\([.required_status_checks[] | "\(.context)@\(.integration_id)"] | sort | join(","))",
      "strict=\(.strict_required_status_checks_policy)",
      "enforce_on_create=\(.do_not_enforce_on_create | not)"),
    (.rules[] | select(.type == "merge_queue").parameters |
      "merge_queue=\([.merge_method, .grouping_strategy, .check_response_timeout_minutes,
        .max_entries_to_build, .max_entries_to_merge, .min_entries_to_merge,
        .min_entries_to_merge_wait_minutes] | map(tostring) | join(","))")'
}

put_ruleset() {
  local id
  id=$(sed -n "s/^$1=//p" <<< "$rulesets")
  if [ -n "$id" ]; then
    change api -X PUT "repos/$full/rulesets/$id" --input -
  else
    change api -X POST "repos/$full/rulesets" --input -
  fi
}

check_main_ruleset() {
  local required checks contexts blockers queue_type= queue_state= queue_rule=
  required=$(required_checks)
  checks=$(cut -f1 <<< "$required" | sort -u)
  blockers=$(queue_blockers "$required")
  if [ -z "$blockers" ]; then
    queue_type=,merge_queue
    queue_state=$'\nmerge_queue=SQUASH,ALLGREEN,60,5,5,1,5'
    queue_rule=',{"type":"merge_queue","parameters":{"merge_method":"SQUASH","grouping_strategy":"ALLGREEN",
   "check_response_timeout_minutes":60,"max_entries_to_build":5,"max_entries_to_merge":5,
   "min_entries_to_merge":1,"min_entries_to_merge_wait_minutes":5}}'
  else
    drifted "merge queue: held back until ${blockers//$'\n'/, } run on merge_group"
  fi
  compare "main ruleset" "$(ruleset_state main)" "enforcement=active
target=branch
bypass=
include=~DEFAULT_BRANCH
exclude=
rules=deletion$queue_type,non_fast_forward,pull_request,required_linear_history,required_status_checks
merge=squash
review=0,true,false,false,false,true,false,0
checks=$(sed "s/\$/@$github_actions_app/" <<< "$checks" | paste -sd,)
strict=true
enforce_on_create=true$queue_state" && return
  contexts=$(sed "s/.*/{\"context\":\"&\",\"integration_id\":$github_actions_app}/" <<< "$checks" | paste -sd,)
  put_ruleset main <<EOF
{"name":"main","target":"branch","enforcement":"active","bypass_actors":[],
 "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
 "rules":[{"type":"deletion"},{"type":"non_fast_forward"},{"type":"required_linear_history"},
  {"type":"pull_request","parameters":{"allowed_merge_methods":["squash"],"dismiss_stale_reviews_on_push":true,
   "dismissal_restriction":{"enabled":false,"allowed_actors":[]},"require_code_owner_review":false,
   "require_extra_approval_for_unattributed_changes":true,"require_last_push_approval":false,
   "required_approving_review_count":0,"required_review_thread_resolution":false,"required_reviewers":[]}},
  {"type":"required_status_checks","parameters":{"do_not_enforce_on_create":false,
   "strict_required_status_checks_policy":true,"required_status_checks":[$contexts]}}$queue_rule]}
EOF
}

check_tag_ruleset() {
  compare "release tags ruleset" "$(ruleset_state "release tags")" "enforcement=active
target=tag
bypass=RepositoryRole:$admin_role:always
include=refs/tags/v*
exclude=
rules=creation,deletion,update" && return
  put_ruleset "release tags" <<EOF
{"name":"release tags","target":"tag","enforcement":"active",
 "bypass_actors":[{"actor_id":$admin_role,"actor_type":"RepositoryRole","bypass_mode":"always"}],
 "conditions":{"ref_name":{"include":["refs/tags/v*"],"exclude":[]}},
 "rules":[{"type":"creation"},{"type":"update"},{"type":"deletion"}]}
EOF
}

linked_project() {
  gh api graphql -f query="{repository(owner:\"$org\",name:\"$1\"){projectsV2(first:1){nodes{number}}}}" \
    --jq '.data.repository.projectsV2.nodes[0].number // empty'
}

check_project() {
  local number source
  [ -n "$(linked_project "$repo")" ] && return
  drifted "no linked project"
  [ "$mode" = check ] && return
  number=$(gh project list --owner "$org" --format json --jq ".projects[] | select(.title == \"$display\") | .number")
  if [ -z "$number" ]; then
    source=$(linked_project "$reference_repo")
    if [ "$dry" = true ]; then
      echo "  would run: gh project copy $source --source-owner $org --target-owner $org --title $display"
      return
    fi
    number=$(gh project copy "$source" --source-owner "$org" --target-owner "$org" --title "$display" --format json --jq .number)
  fi
  change project link "$number" --owner "$org" --repo "$full"
}

sync_pull_request() {
  local file want branch path content followups= crate=${repo,,} today work=() stale=()
  git -C "$tmp/repo" fetch -q --depth 1 "https://github.com/$org/$template.git" "$template_ref"
  for file in "${dco_files[@]}"; do
    if ! want=$(git -C "$tmp/repo" rev-parse -q --verify "FETCH_HEAD:$file"); then
      drifted "$file isn't in $org/$template@$template_ref to compare with"
      continue
    fi
    if [ "$(git -C "$tmp/repo" rev-parse -q --verify "HEAD:$file" || true)" != "$want" ]; then
      drifted "$file differs from $org/$template@$template_ref"
      stale+=("$file")
    fi
  done
  if [ "$unfilled" = true ]; then
    drifted "template placeholders or the rust/ layer are still on main"
    work+=("fills in the template's placeholders")
    [ "$rust" = true ] && [ -d "$tmp/repo/rust" ] && work+=("moves the rust/ layer to the root")
  fi
  [ ${#stale[@]} -gt 0 ] && work+=("brings ${stale[*]} back to the template's")
  [ ${#work[@]} -eq 0 ] || [ "$mode" = check ] && return
  if [ -n "$sync_branch" ]; then
    report "a template sync pull request is already open"
    return
  fi
  if [ "$dry" = true ]; then
    printf '  would open a pull request that %s\n' "${work[@]}"
    return
  fi
  branch="template-sync-$(date +%Y%m%d%H%M%S)"
  cd "$tmp/repo"
  git switch -q -c "$branch"
  [ ${#stale[@]} -gt 0 ] && git checkout FETCH_HEAD -- "${stale[@]}"
  if [ "$unfilled" = true ] && [ -d rust ]; then
    # Through the index, so executable bits survive file systems without them.
    [ "$rust" = true ] && git ls-tree -r HEAD rust/ | sed 's|\trust/|\t|' | git update-index --index-info
    git rm -rq --cached rust
    git checkout -- .
    rm -rf rust
  fi
  if [ "$unfilled" = true ]; then
    today=$(date +%F)
    while IFS= read -r -d '' path; do
      IFS= read -r -d '' content < "$path" || true
      content=${content//'{{repo}}'/"$repo"}
      content=${content//'{{Repo}}'/"$display"}
      content=${content//'{{crate}}'/"$crate"}
      content=${content//'{{description}}'/"$description"}
      content=${content//'{{date}}'/"$today"}
      printf '%s' "$content" > "$path"
    done < <(git grep -lzIE "$placeholders" || true)
  fi
  if [ "$unfilled" = true ]; then
    followups="

After it merges:
"
    [ "$visibility_now" = public ] &&
      followups+="
- Run \`scripts/new-repo.sh $repo\` again, so the main ruleset requires the checks this adds."
    followups+="
- Register $display on [bestpractices.dev](https://www.bestpractices.dev) and add its badge to the top of the README.
- Make the continuity arrangement in GOVERNANCE.md: give a second person admin access, or make them an organization owner, then name them and their role in its Continuity section."
  fi
  git add -A
  git commit -qs -m "Bring $display up to the template"
  git push -q origin "$branch"
  gh pr create -R "$full" --base main --head "$branch" --title "Bring $display up to the template" --body "## What and why

This $(IFS=';'; echo "${work[*]}" | sed 's/;/, and /g'). scripts/new-repo.sh in $org/$org opened this pull request.$followups

## Checklist

- [ ] New behaviour has tests, and a bug fix has a test that fails without the fix.
- [x] Docs say what the project now does.
- [x] Every commit is signed off (\`git commit -s\`, or the repository's hooks).
- [x] Nothing here lets an input control more than it did, or the change says how and why."
  cd - > /dev/null
}

security_config=$(gh api "orgs/$org/code-security/configurations" --jq ".[] | select(.name == \"$security_config_name\") | .id")
if [ -z "$security_config" ]; then
  echo "$org has no code security configuration named $security_config_name" >&2
  exit 1
fi

if ! probe=$(gh api "repos/$full" --silent 2>&1); then
  if [[ $probe != *"Not Found"* ]]; then
    echo "$probe" >&2
    exit 1
  fi
  [ "$mode" = check ] && { echo "$full doesn't exist" >&2; exit 1; }
  if [ -z "$description" ]; then
    echo "a new repository needs a description" >&2
    exit 2
  fi
  if [ "$dry" = true ]; then
    echo "  would run: gh repo create $full --template $org/$template $visibility --description \"$description\""
    if [ "$visibility" = --private ]; then
      echo "  would apply the settings, project and setup pull request; private, so no rulesets"
      exit 0
    fi
    git clone -q --depth 1 -b "$template_ref" "https://github.com/$org/$template.git" "$tmp/repo"
    echo "  would apply the settings, rulesets, project and setup pull request; required checks:"
    from_template=true required_checks | cut -f1 | sort -u | sed 's/^/    /'
    exit 0
  fi
  gh repo create "$full" --template "$org/$template" "$visibility" --description "$description" > /dev/null
  # Generating from a template is asynchronous.
  for _ in $(seq 30); do
    gh api "repos/$full/commits/main" --silent 2> /dev/null && break
    sleep 2
  done
fi

repo_keys=$(sed 's/=.*//; s/.*/"&"/' <<< "$settings_want" | paste -sd,)
repo_state=$(gh api "repos/$full" --jq ". as \$r | ([$repo_keys, \"id\", \"is_template\", \"visibility\"][] | \"\(.)=\(\$r[.])\"),
  \"template=\(.template_repository.full_name // \"\")\"")
repo_id=$(sed -n 's/^id=//p' <<< "$repo_state")
is_template=$(sed -n 's/^is_template=//p' <<< "$repo_state")
visibility_now=$(sed -n 's/^visibility=//p' <<< "$repo_state")
# Only a repository generated from the template has placeholders to fill; in
# any other, such as dzong-labs, they would match literals like this script's.
from_template=false
[ "$(sed -n 's/^template=//p' <<< "$repo_state")" = "$org/$template" ] && from_template=true
rulesets=$(gh api "repos/$full/rulesets" --jq '.[] | "\(.name)=\(.id)"')
git clone -q --depth 1 "https://github.com/$full.git" "$tmp/repo"
sync_branch=$(gh pr list -R "$full" --state open -L 1000 --json headRefName,isCrossRepository \
  --jq 'first(.[] | select(.isCrossRepository | not).headRefName | select(startswith("template-sync-"))) // empty')
if [ -e "$tmp/repo/.github/workflows/rust.yml" ]; then
  rust=true
elif [ -n "$sync_branch" ]; then
  if probe=$(gh api "repos/$full/contents/.github/workflows/rust.yml?ref=$sync_branch" --silent 2>&1); then
    rust=true
  elif [[ $probe != *"Not Found"* ]]; then
    echo "$probe" >&2
    exit 1
  fi
fi
unfilled=false
if [ "$from_template" = true ] && { git -C "$tmp/repo" grep -qE "$placeholders" || [ -d "$tmp/repo/rust" ]; }; then
  unfilled=true
  check_crate_name
  if [ "$mode" = apply ] && [ -z "$sync_branch" ] && [ -z "$description" ]; then
    echo "a description is needed to fill in the template's placeholders" >&2
    exit 2
  fi
fi

check_settings
check_security
# Repository rulesets on a private repository need GitHub Team; the
# organization is on the free plan.
if [ "$visibility_now" = public ]; then
  check_main_ruleset
  check_tag_ruleset
else
  report "private: rulesets need GitHub Team, so none are applied"
fi
[ "$is_template" = true ] || check_project
sync_pull_request

if [ "$drift" -eq 0 ]; then
  report "matches the standard"
elif [ "$mode" = check ]; then
  exit 1
fi
