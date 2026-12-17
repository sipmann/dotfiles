#!/usr/bin/env bash
# Atualiza os plugins do nvim (lazy.nvim) com a config do repo, numa pasta temporária,
# confere que o nvim sobe sem erro e escreve o resumo do que mudou.
# Uso: atualizar-plugins-nvim.sh <pasta-de-trabalho>
# Saída: dot_config/nvim/lazy-lock.json atualizado e <pasta>/resumo.md (vazio se nada mudou).
set -euo pipefail
repo=$(cd "$(dirname "$0")/../.." && pwd)
work=${1:?pasta de trabalho}
mkdir -p "$work"
export XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data" XDG_STATE_HOME="$work/state" XDG_CACHE_HOME="$work/cache"
rm -rf "$XDG_CONFIG_HOME/nvim"; mkdir -p "$XDG_CONFIG_HOME"
cp -R "$repo/dot_config/nvim" "$XDG_CONFIG_HOME/nvim"
lock="$XDG_CONFIG_HOME/nvim/lazy-lock.json"
cp "$lock" "$work/antes.json"

echo "==> nvim $(nvim --version | head -1)"
echo "==> :Lazy update (log em $work/update.log)"
if ! nvim --headless "+Lazy! update" +qa >"$work/update.log" 2>&1; then
  tail -50 "$work/update.log" >&2; exit 1
fi

# Confere: todos os plugins instalados e a config carrega sem erro de Lua/Vimscript
echo "==> conferindo"
nvim --headless \
  "+lua local f = {} for n, p in pairs(require('lazy.core.config').plugins) do if not p._.installed then f[#f+1] = n end end if #f > 0 then io.stderr:write('Error: plugins sem instalar: ' .. table.concat(f, ', ') .. '\n') end" \
  "+lua local t = {} for n, p in pairs(require('lazy.core.config').plugins) do t[n] = (p.url or ''):gsub('%.git$', '') end local h = io.open('$work/urls.json', 'w') h:write(vim.json.encode(t)) h:close()" \
  +qa 2>"$work/stderr.log" || true
if grep -E 'Error detected while processing|E5108|E5113|^Error' "$work/stderr.log"; then
  echo "o nvim não subiu limpo com os plugins atualizados" >&2
  exit 1
fi

cp "$lock" "$repo/dot_config/nvim/lazy-lock.json"

# Resumo: plugin, commit antigo -> novo, link das mudanças
jq -r -n --slurpfile a "$work/antes.json" --slurpfile d "$lock" --slurpfile u "$work/urls.json" '
  ($a[0]) as $a | ($d[0]) as $d | ($u[0]) as $u
  | [ ($d | keys[]) as $k
      | select(($a[$k].commit // "") != $d[$k].commit)
      | if $a[$k] == null then "- **\($k)**: novo (`\($d[$k].commit[0:7])`)"
        else "- **\($k)**: `\($a[$k].commit[0:7])` → `\($d[$k].commit[0:7])` ([mudanças](\($u[$k])/compare/\($a[$k].commit)...\($d[$k].commit)))"
        end ]
  + [ ($a | keys[]) as $k | select($d[$k] == null) | "- **\($k)**: removido" ]
  | .[]' > "$work/resumo.md"
echo "==> $(grep -c . "$work/resumo.md" || true) plugin(s) com mudança"
cat "$work/resumo.md"
