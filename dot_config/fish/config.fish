fish_add_path -g ~/.local/bin

if status is-interactive
    set -g fish_greeting   # sem mensagem de boas-vindas
    set -gx EDITOR nvim
    set -gx VISUAL nvim

    type -q mise; and mise activate fish | source
    type -q zoxide; and zoxide init fish | source
    type -q fzf; and fzf --fish | source
    type -q starship; and starship init fish | source
end
