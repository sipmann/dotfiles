# Bootstrap Windows:
#   irm https://raw.githubusercontent.com/sipmann/dotfiles/main/install.ps1 | iex
# ou, de um clone local:  .\install.ps1
$ErrorActionPreference = 'Stop'
$GitHubUser = if ($env:GITHUB_USER) { $env:GITHUB_USER } else { 'sipmann' }

if (-not (Get-Command chezmoi -ErrorAction SilentlyContinue)) {
    winget install --id twpayne.chezmoi -e --silent --accept-source-agreements --accept-package-agreements
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot '.chezmoi.toml.tmpl'))) {
    chezmoi init --apply --source $PSScriptRoot
} else {
    chezmoi init --apply $GitHubUser
}
