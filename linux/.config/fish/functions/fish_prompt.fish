# ~/dotfiles main* $
# Host only over ssh. `*` is any uncommitted change; the $ goes red on failure.
function fish_prompt
    set -l last_status $status

    set -q SSH_CONNECTION; and printf '%s:' $hostname
    set_color blue
    printf '%s ' (prompt_pwd -D 3)
    set_color normal

    # One subprocess for both branch and dirty state.
    set -l git_info (git status --porcelain --branch 2>/dev/null)
    set -l branch (string match -rg '^## (?:No commits yet on )?(\S+?)(?:\.\.\.|\s|$)' -- "$git_info[1]")
    if test -n "$branch" -a "$branch" != HEAD
        printf '%s' $branch
        test (count $git_info) -gt 1; and printf '*'
        printf ' '
    end

    test $last_status -ne 0; and set_color red
    fish_is_root_user; and printf '# '; or printf '$ '
    set_color normal
end
