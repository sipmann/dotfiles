# dotfiles

Ambiente de dev com [chezmoi](https://chezmoi.io) para **Ubuntu, Fedora, Arch e Windows**.

| | Linux | Windows |
|---|---|---|
| Shell | fish | PowerShell 7 |
| Prompt | Starship | Starship |
| Terminal | Ghostty | Windows Terminal |
| Linguagens | mise: node, python+uv, java, clojure, erlang, elixir | mise: node, python+uv, java · winget: erlang, elixir · lein |

## Instalar

Linux:
```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/sipmann/dotfiles/main/install.sh)"
```

Windows (PowerShell):
```powershell
irm https://raw.githubusercontent.com/sipmann/dotfiles/main/install.ps1 | iex
```

Na primeira vez ele pergunta nome e email do Git e se instala os apps GUI (fica salvo em `~/.config/chezmoi/chezmoi.toml`, fora do repo).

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
- Linguagens: edite `dot_config/mise/config.toml.tmpl`.
- Windows Terminal: fonte, tema e perfil padrão ficam no topo de
  `.chezmoiscripts/run_onchange_after_40-windows-terminal.ps1.tmpl`. O script só junta essas chaves no
  `settings.json` (guarda backup `.bak-<data>`), então o que você muda pela interface do terminal continua lá.

## Rodar de novo numa máquina já instalada

```sh
chezmoi update -v          # git pull + apply: roda de novo os scripts que mudaram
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
.chezmoitemplates/     trechos usados por mais de um script (lista e funções do winget)
dot_config/            ~/.config (fish, starship, ghostty, mise, powershell, nvim)
AppData/Local/nvim/    nvim no Windows (inclui os arquivos de dot_config/nvim)
dot_gitconfig.tmpl     ~/.gitconfig
```
