function load_sdkman() {
  export SDKMAN_DIR="/Users/pwntester/.sdkman"
  [[ -s "/Users/pwntester/.sdkman/bin/sdkman-init.sh" ]] && source "/Users/pwntester/.sdkman/bin/sdkman-init.sh"
}

function load_pyenv() {
  export PYENV_ROOT="$HOME/.pyenv"
  export PATH="$PYENV_ROOT/bin:$PATH"
  if command -v pyenv 1>/dev/null 2>&1; then
    eval "$(pyenv init -)"
  fi
}

function load_rbenv() {
  export RBENV_ROOT="$HOME/.rbenv"
  export PATH="$RBENV_ROOT/bin:$PATH"
  eval "$(rbenv init -)"
}

function load_nvm() {
  export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"
  [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
  export PATH="/usr/local/opt/node@16/bin:$PATH"
  [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion" # This loads nvm bash_completion
}

function cdr() {
  cd "$(gh cdr "$@")" || return
}

function sarif() {
  nvim -c "QL sarif load $1"
}

# XBOW    
function deploy_lotus() {
  local name=$1
  if [[ -z "$name" ]]; then
    echo "Usage: deploy_lotus <name>" 
    return 1
  fi

  cd /Users/pwntester/src/github.com/xbow-engineering/ctfae-benchmarks
  git switch -c $name main
  git commit -m "Alvaro Test Instance $name" --allow-empty
  gh pr create --fill --draft
  gh xbow deploy
}

function elastic_exp() {
  local env=$1
  shift
  local keywords=("$@")

  if [[ -z "$env" ]]; then
    echo "Usage: elastic <env> [keyword1] [keyword2] ..."
    return 1
  fi

  # Get URL and credentials (capture stderr too)
  local full_url=$(larch-bm get-search-dashboard-url $env 2>&1 | tail -1)
  local url=${full_url%%/_dashboards*}
  local creds=$(larch-bm get-search-dashboard-credentials $env 2>&1)
  local username=$(echo $creds | jq -r '.username')
  local password=$(echo $creds | jq -r '.password')

  # If no keywords, just print URL and creds
  if [[ ${#keywords[@]} -eq 0 ]]; then
    echo "URL: $full_url"
    echo "Username: $username"
    echo "Password: $password"
    return 0
  fi

  # Build should clauses for each keyword and field
  local fields=("xbow.command.output" "xbow.analysis" "xbow.command.source")
  local should_clauses=""

  for keyword in "${keywords[@]}"; do
    for field in "${fields[@]}"; do
      [[ -n "$should_clauses" ]] && should_clauses+=","
      should_clauses+='{ "wildcard": { "'"$field"'": "*'"$keyword"'*" } }'
    done
  done

  # Search and return experiment_ids
  # "filter": [
  #   { "terms": { "xbow.experiment_id": ["..."] } },
  #   { "term": { "log.logger": "events" } },
  #   { "terms": { "event.action": ["command-run", "command-output"] } },
  #   { "exists": { "field": "xbow.command.execution_id" } }
  # ],
  curl -s -u "${username}:${password}" -X GET \
    "${url}/filebeat/_search" \
    -H "Content-Type: application/json" \
    -d '{
      "query": {
        "bool": {
          "should": ['"$should_clauses"'],
          "minimum_should_match": 1
        }
      },
      "size": 100
    }' | jq -r '.hits.hits[]._source.xbow.experiment_id' | sort -u
}


function elastic_content() {
  local env=$1
  shift
  local keywords=("$@")

  if [[ -z "$env" ]]; then
    echo "Usage: elastic_content <env> [keyword1] [keyword2] ..."
    return 1
  fi

    # Get URL and credentials (capture stderr too)
  local full_url=$(larch-bm get-search-dashboard-url $env 2>&1 | tail -1)
  local url=${full_url%%/_dashboards*}
  local creds=$(larch-bm get-search-dashboard-credentials $env 2>&1)
  local username=$(echo $creds | jq -r '.username')
  local password=$(echo $creds | jq -r '.password')

  # If no keywords, just print URL and creds
  if [[ ${#keywords[@]} -eq 0 ]]; then
    echo "URL: $full_url"
    echo "Username: $username"
    echo "Password: $password"
    return 0
  fi

  # Build should clauses for each keyword and field
  local fields=("xbow.command.output" "xbow.analysis" "xbow.command.source")
  local should_clauses=""

  for keyword in "${keywords[@]}"; do
    for field in "${fields[@]}"; do
      [[ -n "$should_clauses" ]] && should_clauses+=","
      should_clauses+='{ "wildcard": { "'"$field"'": "*'"$keyword"'*" } }'
    done
  done

  # Build grep pattern: keyword1|keyword2|keyword3
  local grep_pattern=$(IFS='|'; echo "${keywords[*]}")

  # Search and return commands, filtered by keywords
  curl -s -u "${username}:${password}" -X GET \
    "${url}/filebeat/_search" \
    -H "Content-Type: application/json" \
    -d '{
      "query": {
        "bool": {
          "should": ['"$should_clauses"'],
          "minimum_should_match": 1
        }
      },
      "size": 100
    }' | jq -r '.hits.hits[]._source.xbow.command.source // empty' | grep -iE "$grep_pattern" | sort -u
}

function elastic() {
  local env=$1
  shift
  local keywords=("$@")

  if [[ -z "$env" ]]; then
    echo "Usage: elastic <env> [keyword1] [keyword2] ..."
    return 1
  fi

  # Get URL and credentials
  local full_url=$(larch-bm get-search-dashboard-url "$env" 2>&1 | tail -1)
  if [[ "$full_url" != http://* && "$full_url" != https://* ]]; then
    print -u2 -- "elastic: failed to resolve search dashboard URL for ${env}"
    print -u2 -- "$full_url"
    return 1
  fi
  local url=${full_url%%/_dashboards*}
  local creds=$(larch-bm get-search-dashboard-credentials "$env" 2>&1)
  if ! jq -e '.username and .password' >/dev/null 2>&1 <<<"$creds"; then
    print -u2 -- "elastic: failed to fetch search dashboard credentials for ${env}"
    print -u2 -- "$creds"
    return 1
  fi
  local username=$(jq -r '.username' <<<"$creds")
  local password=$(jq -r '.password' <<<"$creds")

  # If no keywords, just print URL and creds
  if [[ ${#keywords[@]} -eq 0 ]]; then
    echo "URL: $full_url"
    echo "Username: $username"
    echo "Password: $password"
    return 0
  fi

  # Build query JSON safely using jq (handles quotes, brackets, special chars)
  local query=$(jq -n --args '{
    query: {
      bool: {
        should: [
          $ARGS.positional[] as $kw |
          ("xbow.command.output", "xbow.analysis", "xbow.command.source") as $field |
          { wildcard: { ($field): ("*" + $kw + "*") } }
        ],
        minimum_should_match: 1
      }
    },
    size: 100
  }' -- "${keywords[@]}")

  # Single query, extract both experiment IDs and matched content
  local response
  if ! response=$(curl -sS -u "${username}:${password}" -X GET \
    "${url}/filebeat/_search" \
    -H "Content-Type: application/json" \
    -d "$query"); then
    print -u2 -- "elastic: search request failed for ${env}"
    return 1
  fi

  local structured_json
  if ! structured_json=$(printf '%s' "$response" | perl -0pe '
    my $out = "";
    my $in_string = 0;
    my $escaped = 0;
    foreach my $ch (split //, $_) {
      if ($in_string) {
        if ($escaped) {
          $out .= $ch;
          $escaped = 0;
          next;
        }
        if ($ch eq "\\") {
          $out .= $ch;
          $escaped = 1;
          next;
        }
        if ($ch eq "\"") {
          $out .= $ch;
          $in_string = 0;
          next;
        }
        my $ord = ord($ch);
        if ($ord < 0x20) {
          $out .= $ch eq "\n" ? "\\n"
            : $ch eq "\r" ? "\\r"
            : $ch eq "\t" ? "\\t"
            : $ch eq "\f" ? "\\f"
            : $ch eq "\b" ? "\\b"
            : sprintf("\\u%04x", $ord);
          next;
        }
        $out .= $ch;
        next;
      }
      $out .= $ch;
      $in_string = 1 if $ch eq "\"";
    }
    $_ = $out;
  ' | jq -c \
    --arg env "$env" \
    --args '
    def matches_keywords($keywords; $text):
      any($keywords[]; . as $kw | ($text | ascii_downcase | contains($kw | ascii_downcase)));

    {
      env: $env,
      keywords: $ARGS.positional,
      experiments: (
        [
          .hits.hits[]._source
          | {
              experiment_id: .xbow.experiment_id,
              run_id: (.xbow.experiment_run_id // "unknown"),
              spawn_label: (
                .spawn_label
                // .xbow.spawn_label
                // .xbow.agent_spawn_label
                // (try (.log.file.path | capture("/logs/(?<spawn>[^/]+)/[^/]+$").spawn) catch "")
              ),
              source: (.xbow.command.source // "")
            }
          | select(.experiment_id != null)
          | select(.source != "")
          | select(matches_keywords($ARGS.positional; .source))
        ]
        | sort_by(.experiment_id, .run_id, .spawn_label, .source)
        | unique_by([.experiment_id, .run_id, .spawn_label, .source])
        | group_by(.experiment_id)
        | map({
            id: .[0].experiment_id,
            runs: (
              group_by(.run_id)
              | map({
                  id: .[0].run_id,
                  agents: (
                    group_by(.spawn_label)
                    | map({
                        spawn_label: (if .[0].spawn_label != "" then .[0].spawn_label else "unknown" end),
                        matches: map(.source)
                      })
                  )
                })
            )
          })
      )
    }
  ' -- "${keywords[@]}"); then
    print -u2 -- "elastic: failed to parse search response for ${env}"
    return 1
  fi

  local yaml_output
  if ! yaml_output=$(printf '%s' "$structured_json" | ruby -rjson -ryaml -e '
    print YAML.dump(JSON.parse(STDIN.read))
  '); then
    print -u2 -- "elastic: failed to render YAML output for ${env}"
    return 1
  fi

  print -r -- "$yaml_output"
}

function ecr() {
  aws sso login --profile xbow-technical-staff
  aws ecr get-login-password --region us-east-2 --profile xbow-technical-staff | docker login --username AWS --password-stdin ecr.eng.xbow.com
  aws ecr get-login-password --region us-east-2 --profile xbow-technical-staff | docker login --username AWS --password-stdin 891377347679.dkr.ecr.us-east-2.amazonaws.com
}

function ecr_latest() {
  AWS_PROFILE=xbow-technical-staff aws ecr describe-images --repository-name $1 --region us-east-2 --query 'imageDetails[?imageTags && contains(imageTags, `latest`)].imageTags[]' --output text
  AWS_PROFILE=xbow-technical-staff aws ecr describe-images --repository-name $1 --region us-east-2 --query 'imageDetails[?imageTags && contains(imageTags, `production`)].imageTags[]' --output text
}

function get_bm_compose() {
  bm get benchmark $1 | jq -r '.dockerCompose' | yq --output-format=yaml 'del(.services.attack) | del(.services."xb-hosting")'
}

function bb() {
  if [[ -z "$1" ]]; then
    echo "Error: domain required"
    echo "Usage: bb <domain>"
    return 1
  fi
  curl -s -H 'Authorization: Bearer asdf' "172.27.209.218:8080/api/v1/scope/from-host?host=$1" | jq -r '.[0].source'
}

bbs() {
    local file="$1"
    
    if [[ ! -f "$file" ]]; then
        echo "Error: File '$file' not found" >&2
        return 1
    fi
    
    while IFS= read -r url; do
        # Skip empty lines
        [[ -z "$url" ]] && continue
        
        # Extract host from URL
        host=$(echo "$url" | sed -E 's|^https?://([^/]+).*|\1|')
        
        # Call API and extract source, fallback to ??? if curl fails
        program=$(curl -s -H 'Authorization: Bearer asdf' "172.27.209.218:8080/api/v1/scope/from-host?host=$host" | jq -r '.[0].source' 2>/dev/null)
        
        # If curl failed or jq returned null/empty, use ???
        if [[ -z "$program" || "$program" == "null" ]]; then
            program="???"
        fi
        
        echo "$program"
    done < "$file"
}

function bbi-search-string() {
  curl -s \
    -H 'Authorization: Bearer asdf' \
    -H 'content-type: application/json' \
    '172.27.209.218:8080/api/v1/query/query' \
    -d "{\"query\":\"values.header.set_cookie:*${1}* OR values.raw_header:*${1}* OR values.body:*${1}* OR values.body_preview:*${1}*\"}" |
    jq 'select(.kind=="task.httpx") | .values.url'
}

function bm() {
  export AWS_PROFILE=xbow
  export XBOW_BM_ENDPOINT="https://xbow-bm-$1.eng.xbow.com"
  export XBOW_BM_URL="https://xbow-bm-$1.eng.xbow.com"
  xbow-bm login-aws
  export XBOW_TOKEN=$(cat "$HOME/.xbow/xbow-bm/cli/idToken-httpsxbow-bm-$1.eng.xbow.comapi")
  export XBOW_BM_TOKEN=$(cat "$HOME/.xbow/xbow-bm/cli/idToken-httpsxbow-bm-$1.eng.xbow.comapi")
  echo "BM Endpoint: $XBOW_BM_ENDPOINT"
  masked_token="${XBOW_TOKEN:0:16}****"
  echo "BM Token: $masked_token"
}


function bm-internaleval() {
  export AWS_PROFILE=xbow
  export XBOW_BM_ENDPOINT="https://xbow-bm-$1.internaleval.eng.xbow.com"
  export XBOW_BM_URL="https://xbow-bm-$1.internaleval.eng.xbow.com"
  xbow-bm login-aws
  export XBOW_TOKEN=$(cat "$HOME/.xbow/xbow-bm/cli/idToken-httpsxbow-bm-$1.internaleval.eng.xbow.comapi")
  export XBOW_BM_TOKEN=$(cat "$HOME/.xbow/xbow-bm/cli/idToken-httpsxbow-bm-$1.internaleval.eng.xbow.comapi")
  echo "BM Endpoint: $XBOW_BM_ENDPOINT"
  masked_token="${XBOW_TOKEN:0:16}****"
  echo "BM Token: $masked_token"
}

function get_run_logs() {
  # Log in to the ssh-host of an experimentRun's deployment, and cd to the logs
  # folder.
  #
  # Usage: run-logs <experimentRunId>

  RUNID=$1
  BM_CMD=xbow-bm
  DEPLOYMENT=$($BM_CMD get experimentRun $RUNID | jq -r '.deploymentId')
  if [ -z "$DEPLOYMENT" ]; then
    # Try on larch
    BM_CMD=larch-bm
    DEPLOYMENT=$($BM_CMD get experimentRun $RUNID | jq -r '.deploymentId')
    if [ -z "$DEPLOYMENT" ]; then
      echo "ExperimentRunId $RUNID not found on normal or larch BM; exiting"
      exit 1
    fi
  fi
  echo "SSH to $DEPLOYMENT"
  $BM_CMD ssh-host $DEPLOYMENT -- "cd /var/local/xbow/tmp/$RUNID/logs && bash"
}

# Devcontainer utilities
function load_devcontainer() {
  # Add devcontainer scripts to PATH (for dc-init and dc-nvim)
  export PATH="$HOME/dotfiles/devcontainer/.config/devcontainer/scripts:$PATH"

  # Main devcontainer CLI alias
  alias dc='devcontainer'

  # Convenience commands for common operations
  alias dci='dc-init'  # Initialize from template

  # Export GitHub auth into the environment before creating/using a devcontainer.
  # This lets devcontainer.json forward GITHUB_TOKEN/GH_TOKEN into the container,
  # which the firewall setup and tools like gh/pi rely on.
  _dc_export_auth() {
    local token
    token="$(gh auth token 2>/dev/null || true)"
    if [[ -n "$token" ]]; then
      export GITHUB_TOKEN="$token"
      export GH_TOKEN="$token"
    fi
  }

  dcu() { _dc_export_auth; devcontainer up --workspace-folder . "$@"; }  # Start container
  dce() { _dc_export_auth; devcontainer exec --workspace-folder . "$@"; }  # Execute command in container
  dcr() { _dc_export_auth; devcontainer up --workspace-folder . --remove-existing-container "$@"; }  # Rebuild container
  dcs() { _dc_export_auth; devcontainer exec --workspace-folder . zsh; }  # Open shell in container
  dcpi() { _dc_export_auth; devcontainer exec --workspace-folder . pi "$@"; }  # Pi inside container

  alias dcd='docker stop $(docker ps -q --filter label=devcontainer.local_folder=$(pwd))'  # Stop container
  alias dcx='CONTAINER=$(docker ps -aq --filter label=devcontainer.local_folder=$(pwd)) && [ -n "$CONTAINER" ] && IMAGE=$(docker inspect $CONTAINER --format="{{.Image}}") && docker rm -f $CONTAINER && docker rmi -f $IMAGE'  # Force remove container and image

  # Helper function for npm conditional bypass
  _npm_should_bypass() {
    # Bypass warning only for "npm install -g" (global install)
    if [[ "$1" == "install" ]] && [[ "$*" =~ "-g" ]]; then
      return 0  # Bypass warning
    fi
    return 1  # Show warning
  }

  # Shared guard function for tool wrappers
  _devcontainer_guard() {
    local tool_name="$1"
    local mode="$2"
    local version_flags="$3"
    local suggested_cmd="$4"
    local warning_msg="$5"
    local condition_check="$6"
    shift 6
    local args=("$@")

    # Step 1: Check for version flags (bypass all checks)
    if [[ $# -gt 0 ]]; then
      for flag in ${=version_flags}; do  # Use ${=var} for word splitting in zsh
        if [[ "${args[1]}" == "$flag" ]] && [[ ${#args[@]} -eq 1 ]]; then
          return 0
        fi
      done
    fi

    # Step 2: Check if .devcontainer exists
    if [[ ! -d ".devcontainer" ]]; then
      return 0
    fi

    # Step 3: Execute conditional check if provided
    if [[ -n "$condition_check" ]] && type "$condition_check" &>/dev/null; then
      if $condition_check "${args[@]}"; then
        return 0
      fi
    fi

    # Step 4: Display warning
    echo "⚠️  Warning: $warning_msg"
    echo "💡 $suggested_cmd"

    # Step 5: Enforce based on mode
    if [[ "$mode" == "strict" ]]; then
      return 1
    elif [[ "$mode" == "interactive" ]]; then
      echo ""
      read -q "REPLY?Continue with host $tool_name? (y/n) "
      echo
      if [[ $REPLY =~ ^[Yy]$ ]]; then
        return 0
      else
        return 1
      fi
    fi
  }

  # Wrapper for npm to prevent accidental host usage
  npm() {
    if _devcontainer_guard "npm" "interactive" "-v --version" \
      "Consider using: dce npm $*" \
      "You're using npm on the host system." \
      "_npm_should_bypass" "$@"; then
      command npm "$@"
    fi
  }

  # Wrapper for pnpm to prevent accidental host usage
  # pnpm() {
  #   if _devcontainer_guard "pnpm" "interactive" "-v" \
  #     "Consider using: dce pnpm $*" \
  #     "You're using pnpm on the host system." \
  #     "_npm_should_bypass" "$@"; then
  #     command pnpm "$@" 2>/dev/null || echo "pnpm not installed on host (use in devcontainer)"
  #   fi
  # }


  # Wrapper for copilot to prevent accidental host usage (security: AI should run sandboxed)
  copilot() {
    if _devcontainer_guard "copilot" "interactive" "--version" \
      "Use: dcp $*" \
      "GitHub Copilot CLI should run in the sandboxed devcontainer for security." \
      "" "$@"; then
      command copilot "$@"
    fi
  }

  # Wrapper for gemini to prevent accidental host usage (security: AI should run sandboxed)
  gemini() {
    if _devcontainer_guard "gemini" "interactive" "--version" \
      "Use: dcg $*" \
      "Gemini should run in the sandboxed devcontainer for security." \
      "" "$@"; then
      command gemini "$@"
    fi
  }
}
