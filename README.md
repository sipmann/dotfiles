# dotfiles

Ambiente de dev com [chezmoi](https://chezmoi.io) para **Ubuntu, Fedora, Arch, macOS e Windows**.

| | Linux | macOS | Windows |
|---|---|---|---|
| Pacotes | apt / dnf / pacman + Flathub | Homebrew (+ cask) | winget |
| Shell | fish | fish | PowerShell 7 |
| Prompt | Starship | Starship | Starship |
| Terminal | Ghostty | Ghostty | Windows Terminal |
| Linguagens | mise | mise | mise · winget: erlang, elixir · lein |

## Instalar

Linux e macOS (no Mac ele instala o Homebrew antes):
```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/sipmann/dotfiles/main/install.sh)"
```

Servidor (Linux): só o nvim e o que ele precisa (git, ripgrep, fzf, compilador, mise com nvim,
tree-sitter e node). Não instala fish, prompt nem apps, e não troca o shell: liga o mise no `~/.bashrc`.
```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/sipmann/dotfiles/main/install.sh)" -- --servidor
```

Windows (PowerShell):
```powershell
irm https://raw.githubusercontent.com/sipmann/dotfiles/main/install.ps1 | iex
```

### Questionário

Na primeira vez ele pergunta (e guarda em `~/.config/chezmoi/chezmoi.toml`, fora do repo):

- **Perfil** (Linux e macOS): `completo` ou `servidor`.
- **Nome e email** do Git.
- **Linguagens**: node, python, java, clojure, erlang, elixir. Clojure leva o java e elixir leva o erlang.
- **Apps**: cada app GUI (chrome, slack, discord, steam...). Só aparecem os que existem no sistema.

As listas vêm com tudo marcado: setas navegam, `x` marca/desmarca, Enter confirma. Para mudar as respostas depois: `chezmoi init --prompt` e `chezmoi apply`.
Perguntas novas, que aparecem depois de um `chezmoi update`, são feitas no próximo `chezmoi init`
(até lá vale o padrão: tudo marcado).

## Coisas só desta máquina

O chezmoi só mexe nos arquivos que estão no repo. O resto fica como está e nunca sobe para o GitHub.
Para scripts e ajustes de uma máquina só (ex.: os do Mac do trabalho):

| Onde | Para quê |
|---|---|
| `~/.config/fish/local.fish` | carregado no fim do `config.fish` |
| `~/.config/fish/conf.d/<nome>.fish` | qualquer arquivo seu aqui é carregado (use um nome que não está no repo) |
| `~/.config/fish/functions/<nome>.fish` | funções do fish, carregadas quando chamadas |
| `~/.config/powershell/profile.local.ps1` | carregado no fim do profile do PowerShell |
| `~/.gitconfig.local` | git só desta máquina (email do trabalho, assinatura...) |

`local.fish`, `profile.local.ps1` e `.gitconfig.local` estão no `.chezmoiignore`: um `chezmoi add` por engano
não os leva para o repo. Para os outros, só não rode `chezmoi add` neles.

## Dia a dia

```sh
chezmoi edit ~/.config/fish/config.fish   # edita no source
chezmoi diff                              # vê o que vai mudar
chezmoi apply                             # aplica (e instala pacotes novos)
chezmoi update                            # git pull + apply
chezmoi cd                                # vai para a pasta do repo
```

- Pacotes: edite `.chezmoidata/packages.yaml`. O próximo `apply` instala o que faltar.
  No Windows, o que sair da lista e precisar ser desinstalado vai em `winget.remove`.
- Apps: cada um tem o ID por sistema em `apps:` no `packages.yaml`; um app novo vira opção no questionário.
- Linguagens: escolha no `chezmoi init --prompt`; versões em `dot_config/mise/config.toml.tmpl`.
- Windows Terminal: fonte, tema e perfil padrão ficam no topo de
  `.chezmoiscripts/run_onchange_after_40-windows-terminal.ps1.tmpl`. O script só junta essas chaves no
  `settings.json` (guarda backup `.bak-<data>`), então o que você muda pela interface do terminal continua lá.

## Rodar de novo numa máquina já instalada

```sh
chezmoi update -v          # git pull + apply: roda de novo os scripts que mudaram
chezmoi init               # se o update avisar que a config mudou: faz só as perguntas novas
```

Para forçar todos os scripts, mesmo os que não mudaram:

```sh
chezmoi state delete-bucket --bucket=entryState    # scripts run_onchange_ (pacotes, mise, profile, terminal)
chezmoi state delete-bucket --bucket=scriptState   # scripts run_once_ (shell padrão)
chezmoi apply -v
```

### Windows

- Cada instalação do winget tem 10 min (`$env:WINGET_TIMEOUT_MIN` muda). Se travar, o pacote é pulado
  e entra no aviso "ficaram sem instalar" no fim. Log de cada pacote em `%TEMP%\winget-<id>.log`.
- Os pacotes da lista são atualizados no `apply`, no máximo uma vez a cada 20 h.
  `$env:DOTFILES_UPGRADE = '1'` força agora, `'0'` desliga.
- Se um instalador pedir administrador, a janela do UAC pode ficar atrás das outras:
  rodar o PowerShell como administrador evita a espera.

## Estrutura

```
.chezmoi.toml.tmpl     perguntas + detecção da distro
.chezmoidata/          lista de pacotes (apt, dnf, pacman, flatpak, winget)
.chezmoiscripts/       instalação de pacotes, mise, shell padrão, profile do PowerShell
.chezmoitemplates/     trechos usados por mais de um script (escolhas do questionário, winget)
dot_config/            ~/.config (fish, starship, ghostty, mise, powershell, nvim)
AppData/Local/nvim/    nvim no Windows (inclui os arquivos de dot_config/nvim)
dot_gitconfig.tmpl     ~/.gitconfig
```
