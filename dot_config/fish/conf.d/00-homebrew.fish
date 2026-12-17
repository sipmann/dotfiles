# Homebrew no PATH (macOS). Roda antes dos outros arquivos de conf.d, inclusive os que só existem na máquina.
for brew in /opt/homebrew/bin/brew /usr/local/bin/brew
    if test -x $brew
        $brew shellenv fish | source
        break
    end
end
