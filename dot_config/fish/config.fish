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

# Coisas só desta máquina (fora do repo, o chezmoi não mexe): ~/.config/fish/local.fish
# Também valem arquivos próprios em ~/.config/fish/conf.d/ e funções em ~/.config/fish/functions/.
test -f ~/.config/fish/local.fish; and source ~/.config/fish/local.fish
