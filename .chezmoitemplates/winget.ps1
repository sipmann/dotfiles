{{- /* Lista de pacotes e funções do winget, usadas pelos scripts de instalação e de atualização. */ -}}
{{- $e := includeTemplate "escolhas.json" . | fromJson }}
$cli = @(
{{- range .packages.winget.cli }}
    '{{ . }}'
{{- end }}
{{- if has "erlang" $e.linguagens }}
    '{{ .packages.winget.erlang }}'
{{- end }}
{{- if has "elixir" $e.linguagens }}
    '{{ .packages.winget.elixir }}'
{{- end }}
)
# apps escolhidos no `chezmoi init`
$gui = @(
{{- range $e.apps }}
{{- $id := get (get $.packages.apps .) "windows" }}
{{- if $id }}
    '{{ $id }}'
{{- end }}
{{- end }}
)
$remove = @(
{{- range .packages.winget.remove }}
    '{{ . }}'
{{- end }}
)

# Só o catálogo do winget: a Microsoft Store deixa cada chamada lenta e às vezes pede aceite de termos.
$wingetCommon = @('--source', 'winget', '--accept-source-agreements')

# Cada chamada tem um tempo máximo (padrão 10 min, ou WINGET_TIMEOUT_MIN): se o winget travar
# (o instalador do Chrome às vezes fica parado, ou um UAC escondido atrás da janela),
# mata o winget e o instalador e segue para o próximo pacote.
$timeoutMin = if ($env:WINGET_TIMEOUT_MIN) { [int]$env:WINGET_TIMEOUT_MIN } else { 10 }

# Códigos do winget que não são erro
$WINGET_SEM_ATUALIZACAO = -1978335189   # 0x8A15002B: nenhuma versão nova
$WINGET_JA_INSTALADO    = -1978335135   # 0x8A150061: já instalado

# Roda o winget com tempo máximo. Devolve o código de saída, ou $null se travou ou nem abriu.
function Invoke-Winget([string]$Id, [string[]]$Arguments) {
    $log = Join-Path $env:TEMP "winget-$Id.log"
    try {
        $p = Start-Process winget -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -ArgumentList $Arguments
        $null = $p.Handle   # sem isso o ExitCode volta vazio no PowerShell 5.1
    } catch {
        Write-Warning "${Id}: winget nao abriu ($_)"; return $null
    }
    if (-not $p.WaitForExit($timeoutMin * 60 * 1000)) {
        taskkill /PID $p.Id /T /F *> $null   # /T leva junto o instalador que o winget abriu
        Write-Warning "${Id}: travou por mais de $timeoutMin min, cancelado (log em $log)"
        return $null
    }
    return $p.ExitCode
}

# IDs de tudo o que está instalado, numa chamada só. $null se o export falhar.
function Get-WingetInstalled {
    $file = Join-Path $env:TEMP "winget-export-$PID.json"
    try {
        winget export -o $file @wingetCommon *> $null
        if (-not (Test-Path $file)) { return $null }
        $json = Get-Content $file -Raw -Encoding utf8 | ConvertFrom-Json
        return @($json.Sources | ForEach-Object { $_.Packages } | ForEach-Object { $_.PackageIdentifier })
    } catch { return $null }
    finally { Remove-Item $file -ErrorAction SilentlyContinue }
}

$installed = Get-WingetInstalled
function Test-WingetInstalled([string]$Id) {
    if ($null -ne $installed) { return $installed -contains $Id }   # -contains ignora maiúsculas
    winget list --id $Id -e @wingetCommon *> $null                  # export falhou: pergunta um a um
    return $LASTEXITCODE -eq 0
}
