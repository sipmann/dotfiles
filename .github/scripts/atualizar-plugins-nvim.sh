#!/usr/bin/env bash
# Atualiza os plugins do nvim (lazy.nvim) com a config do repo, numa pasta temporária,
# confere que o nvim sobe sem erro e escreve o resumo do que mudou.
# Uso: atualizar-plugins-nvim.sh <pasta-de-trabalho>
# Saída: dot_config/nvim/lazy-lock.json atualizado, <pasta>/resumo.md (vazio se nada mudou)
#        e <pasta>/quarentena.md (o que ficou para trás por ser novo demais).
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

# Dados dos plugins: URL (para o link das mudanças) e se estão presos a uma versão/tag
nvim --headless \
  "+lua local t = {} for n, p in pairs(require('lazy.core.config').plugins) do t[n] = { url = (p.url or ''):gsub('%.git$', ''), fixo = (p.version or p.tag or p.commit) and true or false } end local h = io.open('$work/plugins.json', 'w') h:write(vim.json.encode(t)) h:close()" \
  +qa >/dev/null 2>&1

# ------------------------------------------------------------------ quarentena
# Só aceita commits com pelo menos QUARENTENA_DIAS (padrão 7). Se o commit novo for mais recente,
# volta para o commit mais novo do branch que já passou da quarentena (ou fica no atual).
# Plugin preso a uma versão (ex.: blink.cmp "1.*") não troca de commit no meio: fica no atual.
dias=${QUARENTENA_DIAS:-7}
limite=$(( $(date +%s) - dias * 86400 ))
: > "$work/quarentena.md"
for name in $(jq -r 'keys[]' "$lock"); do
  dir="$XDG_DATA_HOME/nvim/lazy/$name"
  novo=$(jq -r --arg n "$name" '.[$n].commit' "$lock")
  velho=$(jq -r --arg n "$name" '.[$n].commit // empty' "$work/antes.json")
  [[ -n $velho && $novo != "$velho" && -d $dir ]] || continue
  quando=$(git -C "$dir" show -s --format=%ct "$novo")
  (( quando <= limite )) && continue

  escolhido=$velho
  if [[ $(jq -r --arg n "$name" '.[$n].fixo' "$work/plugins.json") != true ]]; then
    c=$(git -C "$dir" rev-list -1 --first-parent --before="$limite" "$novo" || true)
    # só se for mais novo que o atual (o atual é ancestral dele)
    if [[ -n $c ]] && git -C "$dir" merge-base --is-ancestor "$velho" "$c"; then escolhido=$c; fi
  fi
  idade=$(( ($(date +%s) - quando) / 86400 ))
  echo "- **$name**: \`${novo:0:7}\` tem $idade dia(s); fica em \`${escolhido:0:7}\`" >> "$work/quarentena.md"
  jq --arg n "$name" --arg c "$escolhido" '.[$n].commit = $c' "$lock" > "$lock.tmp" && mv "$lock.tmp" "$lock"
done
if [[ -s $work/quarentena.md ]]; then
  echo "==> quarentena de $dias dias:"; cat "$work/quarentena.md"
  # deixa os plugins exatamente no lockfile final antes de conferir
  nvim --headless "+Lazy! restore" +qa >>"$work/update.log" 2>&1
fi

# Confere: todos os plugins instalados e a config carrega sem erro de Lua/Vimscript
echo "==> conferindo"
nvim --headless \
  "+lua local f = {} for n, p in pairs(require('lazy.core.config').plugins) do if not p._.installed then f[#f+1] = n end end if #f > 0 then io.stderr:write('Error: plugins sem instalar: ' .. table.concat(f, ', ') .. '\n') end" \
  +qa 2>"$work/stderr.log" || true
if grep -E 'Error detected while processing|E5108|E5113|^Error' "$work/stderr.log"; then
  echo "o nvim não subiu limpo com os plugins atualizados" >&2
  exit 1
fi

cp "$lock" "$repo/dot_config/nvim/lazy-lock.json"

# Resumo: plugin, commit antigo -> novo, link das mudanças
jq -r -n --slurpfile a "$work/antes.json" --slurpfile d "$lock" --slurpfile u "$work/plugins.json" '
  ($a[0]) as $a | ($d[0]) as $d | ($u[0] | map_values(.url)) as $u
  | [ ($d | keys[]) as $k
      | select(($a[$k].commit // "") != $d[$k].commit)
      | if $a[$k] == null then "- **\($k)**: novo (`\($d[$k].commit[0:7])`)"
        else "- **\($k)**: `\($a[$k].commit[0:7])` → `\($d[$k].commit[0:7])` ([mudanças](\($u[$k])/compare/\($a[$k].commit)...\($d[$k].commit)))"
        end ]
  + [ ($a | keys[]) as $k | select($d[$k] == null) | "- **\($k)**: removido" ]
  | .[]' > "$work/resumo.md"
echo "==> $(grep -c . "$work/resumo.md" || true) plugin(s) com mudança"
cat "$work/resumo.md"
