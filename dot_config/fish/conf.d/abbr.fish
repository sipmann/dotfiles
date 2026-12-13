# Abreviações: expandem ao apertar espaço, então o histórico guarda o comando completo
if status is-interactive
    abbr -a v nvim
    abbr -a g git
    abbr -a gs git status
    abbr -a gd git diff
    abbr -a gc git commit
    abbr -a gp git push
    abbr -a gl git pull
    abbr -a lg lazygit
    abbr -a cz chezmoi
    abbr -a pc podman compose
end
