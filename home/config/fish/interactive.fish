fish_add_path -g ~/.local/bin ~/.cargo/bin ~/.bun/bin

function __scheme_colours --on-variable dotfiles_scheme
    set -l file ~/.config/dotfiles/current/fish
    test -r $file; and source $file
end
__scheme_colours

set fish_cursor_default block
set fish_cursor_insert block

fish_vi_key_bindings

abbr -a g git
abbr -a gst 'git status --short --branch'
abbr -a gd 'git diff'
abbr -a gds 'git diff --staged'
abbr -a ga 'git add'
abbr -a gaa 'git add --all'
abbr -a gc 'git commit -s'
abbr -a gca 'git commit -s --amend'
abbr -a gp 'git push'
abbr -a gpf 'git push --force-with-lease'
abbr -a gl 'git log --oneline --decorate --graph --all'
abbr -a gb 'git branch'
abbr -a gsw 'git switch'
abbr -a grb 'git rebase'
abbr -a gri 'git rebase -i'
abbr -a grc 'git rebase --continue'
abbr -a gra 'git rebase --abort'
abbr -a lg lazygit

bind -M insert \es 'ws; commandline -f repaint'
bind -M default \es 'ws; commandline -f repaint'
