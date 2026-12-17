# Profile do PowerShell gerenciado pelo chezmoi (o $PROFILE real só faz dot-source deste arquivo).

$bin = Join-Path $HOME '.local\bin'
if (($env:Path -split ';') -notcontains $bin) { $env:Path = "$bin;$env:Path" }
$env:EDITOR = 'nvim'

if (Get-Module PSReadLine) {
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    # sugestões pelo histórico: precisa de PSReadLine 2.1+ (o 5.1 vem com 2.0) e de um terminal de verdade
    try { Set-PSReadLineOption -PredictionSource History -ErrorAction Stop } catch { }
}

# no 5.1 o mise não troca versões ao mudar de pasta (só no 7); sem aviso a cada sessão
if ($PSVersionTable.PSVersion.Major -lt 7) { $env:MISE_PWSH_CHPWD_WARNING = '0' }
if (Get-Command mise -ErrorAction SilentlyContinue)     { (& mise activate pwsh) | Out-String | Invoke-Expression }
if (Get-Command zoxide -ErrorAction SilentlyContinue)   { (& zoxide init powershell) | Out-String | Invoke-Expression }
if (Get-Command starship -ErrorAction SilentlyContinue) { (& starship init powershell) | Out-String | Invoke-Expression }

# atalhos (os mesmos do fish)
Set-Alias v  nvim
Set-Alias g  git
Set-Alias lg lazygit
Set-Alias cz chezmoi
function gs { git status @args }
function gd { git diff @args }
function gc { git commit @args }
function gp { git push @args }
function gl { git pull @args }

# Coisas só desta máquina (fora do repo, o chezmoi não mexe)
$local = Join-Path $HOME '.config\powershell\profile.local.ps1'
if (Test-Path $local) { . $local }
