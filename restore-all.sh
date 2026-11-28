#!/usr/bin/env bash
#
# restore-all.sh — restaura TODOS os pacotes removidos pelo debloat.
#
# Lê o log mais recente do debloat e:
#   1) reinstala cada pacote que teve "Success" (pm install-existing --user 0);
#   2) reabilita cada pacote que foi desativado (pm enable --user 0).
#
# Uso:
#   ./restore-all.sh            # usa o log mais recente
#   ./restore-all.sh ARQUIVO    # usa um log específico
#   ./restore-all.sh --dry-run  # só mostra o que faria, sem executar
#
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

die() { printf 'ERRO: %s\n' "$*" >&2; exit 1; }

DRY=0
if [ "${1:-}" = "--dry-run" ]; then
  DRY=1
  shift
fi

LOG="${1:-$(ls -t "$SCRIPT_DIR"/debloat-*.log 2>/dev/null | head -1)}"
[ -n "$LOG" ] && [ -f "$LOG" ] || die "nenhum log debloat-*.log encontrado. Informe o arquivo."

if [ "$DRY" -eq 0 ]; then
  command -v adb >/dev/null 2>&1 || die "adb não encontrado"
  adb start-server >/dev/null 2>&1
  adb devices | awk 'NR>1 && $2=="device"{c++} END{exit (c>0?0:1)}' \
    || die "nenhum aparelho autorizado no adb. Autorize a depuração USB antes."
fi

echo "== Log: $LOG =="

# 1) reinstala pacotes removidos com sucesso
while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  if [ "$DRY" -eq 1 ]; then
    echo "[dry-run] adb shell pm install-existing --user 0 $pkg"
  else
    printf '>> %s\n' "$pkg"
    adb shell pm install-existing --user 0 "$pkg"
  fi
done < <(grep '=> Success$' "$LOG" | sed -E 's/^pm uninstall -k --user 0 //; s/ => Success$//')

# 2) reabilita pacotes desativados
while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  if [ "$DRY" -eq 1 ]; then
    echo "[dry-run] adb shell pm enable --user 0 $pkg"
  else
    printf '>> enable %s\n' "$pkg"
    adb shell pm enable --user 0 "$pkg"
  fi
done < <(grep 'disabled-user' "$LOG" | sed -E 's/^pm disable-user --user 0 //; s/ =>.*//')

echo ""
echo "Concluído. Reinicie o aparelho (adb reboot) e o touch deve voltar."
