#! /bin/sh

# Prefer the current branch's PR; fall back to the compare page when it has none
# or gh is unavailable.
pr_url=$(gh pr view --json url -q .url 2>/dev/null)
if [ -n "$pr_url" ]; then
  open "$pr_url"
  exit
fi

alias urlencode='node -e "console.log(encodeURIComponent(process.argv[1]))"'
open $(git remote -v | grep origin | awk '{print $2}' | sed -E 's#(git@|git://)#https://#' | sed 's#github.com:#github.com/#' | sed 's#\.git#/#' | head -n1)compare/$(urlencode $(git symbolic-ref --short HEAD))
