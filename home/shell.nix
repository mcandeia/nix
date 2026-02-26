{ pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    shellAliases = {
      k = "kubectl";
      s = "deno task start";
      hh = "hstr";
      cd_workspace = "cd ~/workspace";
    };

    sessionVariables = {
      GOPATH = "$HOME/go";
      DENO_V8_FLAGS = "--max-old-space-size=16384";
      AWS_DEFAULT_PROFILE = "default";
      AWS_PROFILE = "default";
      HSTR_CONFIG = "hicolor";
    };

    history = {
      size = 50000;
      save = 50000;
      ignoreDups = true;
      ignoreAllDups = true;
      share = true;
    };

    initExtra = ''
      # fzf integration
      eval "$(fzf --zsh)"

      # hstr Ctrl+R binding
      bindkey -s "\C-r" "\C-a hstr -- \C-j"

      # kubectl completion
      source <(kubectl completion zsh)

      # --- Custom functions ---

      flushdns() {
        sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
      }

      take_heap_snapshot() {
        kubectl port-forward $1 9229:9229 -n deco-mcp-mesh &
        sleep 2
        curl -X POST http://localhost:9229/heap-snapshot -o "heap-snapshot-$(date +%Y%m%d-%H%M%S).heapsnapshot"
        kill %1
      }

      watch_heap() {
        local pod=$1
        local threshold=''${2:-400}

        if [[ -z "$pod" ]]; then
          echo "Usage: watch_heap <pod-name> [threshold-in-Mi]"
          return 1
        fi

        echo "Watching pod $pod for memory > ''${threshold}Mi (Ctrl+C to stop)..."

        while true; do
          local mem=$(kubectl top pod $pod -n deco-mcp-mesh --no-headers 2>/dev/null | awk '{print $3}')

          if [[ -n "$mem" ]]; then
            local value=$(echo "$mem" | sed 's/[^0-9]//g')
            local unit=$(echo "$mem" | sed 's/[0-9]//g')

            if [[ "$unit" == "Gi" ]]; then
              value=$((value * 1024))
            fi

            echo -ne "\rMemory: ''${mem}    "

            if [[ $value -gt $threshold ]]; then
              echo -e "\nMemory threshold exceeded (''${mem} > ''${threshold}Mi)! Taking heap snapshot..."
              take_heap_snapshot $pod
              return 0
            fi
          fi

          sleep 0.1
        done
      }

      script() {
        SCRIPT=$1
        shift
        deno run -A --env ~/workspace/scripts/$SCRIPT.ts $@
      }

      pod_ssh() {
        kubectl exec $1 --container $2 -n $3 --stdin --tty -- /bin/bash
      }

      pod_inspect() {
        kubectl port-forward -n $1 $2 9229:9229
      }

      running_pods() {
        if ! command -v kubectl &> /dev/null; then
          echo "kubectl not found."
          return 1
        fi

        kubectl get pods --all-namespaces --field-selector=status.phase=Running \
          -o custom-columns='NAMESPACE:.metadata.namespace' \
          | tail -n +2 \
          | sort | uniq -c | sort -nr | awk '{print "Namespace: " $2 " | Running Pods: " $1}'
      }

      rename_branch() {
        old=$(git rev-parse --abbrev-ref HEAD)
        new=$1
        git branch -m $new
        git push origin -u $new
        git push origin --delete $old
      }

      create_branch() {
        if [ ! -z "$2" ]; then
          git checkout $2
        fi
        git branch $1
        git checkout $1
        git push --set-upstream origin $1
      }

      tidy_all() {
        for f in $(find . -name go.mod); do
          (cd $(dirname $f); go mod tidy)
        done
      }
    '';
  };
}
