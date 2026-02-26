{ ... }:

{
  programs.git = {
    enable = true;

    userName = "Marcos Candeia";
    userEmail = "marrcooos@gmail.com";

    aliases = {
      head = "rev-parse HEAD";
      ci = "commit -s -n";
      di = "diff --color-words";
      st = "status";
      addremove = "add -A";
      revert = "checkout";
      revertall = "!f() { git clean -df; git checkout -- .; }; f";
      rmst = "!f() { git status --porcelain | sed s/^...// |xargs rm -rf; }; f";
      glog = "log --graph --all";
      sync = "!git tag -l | xargs git tag -d && git fetch -t";
      preparepr = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git checkout master; git fetch && git rebase; git checkout \"$BRANCH\";git rebase master; }; f";
      updatepr = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git push -f origin \"$BRANCH\":\"$BRANCH\";}; f";
      openpr = "!f() { ORG=$(git remote get-url origin | cut -d \":\" -f2 | cut -d \"/\" -f1);BRANCH=$(git rev-parse --abbrev-ref HEAD); REPO=$(git ls-remote --get-url |cut -d / -f2) ;git push -f origin \"$BRANCH\":\"$BRANCH\"; echo -e \"https://github.com/$ORG/$REPO/compare/$BRANCH?expand=1\";}; f";
      ll = "log --pretty=format:\"%C(yellow)%h%Cred%d\\ %Creset%s%Cblue\\ [%cn]\" --decorate --numstat";
      ld = "log --pretty=format:\"%C(yellow)%h\\ %ad%Cred%d\\ %Creset%s%Cblue\\ [%cn]\" --decorate --date=relative";
      la = "!git config -l | grep alias | cut -c 7-";
      lt = "describe --tags --abbrev=0";
      "in" = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git fetch && git log ..origin/\"$BRANCH\"; }; f";
      incoming = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git fetch && git log ..origin/\"$BRANCH\"; }; f";
      out = "!f() { BRANCH=$(git rev-parse --abbrev-ref HEAD);git fetch && git whatchanged origin/\"$BRANCH\"..; }; f";
    };

    ignores = [
      "**/.claude/settings.local.json"
      ".DS_Store"
    ];

    extraConfig = {
      color.ui = true;
      color.status = "auto";
      color.branch = "auto";
      branch.autosetuprebase = "always";
      core.editor = "vim";
      merge.tool = "kdiff3";
      diff.tool = "kdiff3";
    };
  };
}
