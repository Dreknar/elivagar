# Git aliases: `g` plus the first letters of the subcommand and of its long options.

# --- Status and staging
alias gs='git status'
alias ga='git add'
alias gaa='git add --all'
alias gap='git add --patch'
alias gd='git diff'
alias gds='git diff --staged'
alias grs='git restore'
alias grss='git restore --staged'

# --- Commit
alias gc='git commit'
alias gcm='git commit --message'
alias gca='git commit --amend'
alias gcan='git commit --amend --no-edit'
alias gcf='git commit --fixup'

# --- Branches
alias gb='git branch'
alias gba='git branch --all'
alias gbd='git branch --delete'
alias gsw='git switch'
alias gswc='git switch --create'
alias gco='git checkout'

# --- History
alias gl='git lg'
alias gla='git lga'
alias gls='git log --stat'
alias gsh='git show'

# --- Remote
alias gcl='git clone'
alias gf='git fetch'
alias gpl='git pull'
alias gp='git push'
alias gpf='git push --force-with-lease'

# --- Merge and rebase
alias gm='git merge'
alias gma='git merge --abort'
alias grb='git rebase'
alias grbi='git rebase --interactive'
alias grbc='git rebase --continue'
alias grba='git rebase --abort'
alias gcp='git cherry-pick'

# --- Stash
alias gst='git stash'
alias gstp='git stash pop'
alias gstl='git stash list'
