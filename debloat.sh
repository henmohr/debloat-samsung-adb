#!/usr/bin/env bash
#
# debloat.sh — executa os comandos de debloat (commands.txt) via adb.
#
# Uso:
#   ./debloat.sh check                    -> só verifica se adb enxerga o aparelho
#   ./debloat.sh dry-run                  -> mostra o que seria executado (sem rodar)
#   ./debloat.sh [-y]                     -> executa TODOS os comandos de commands.txt
#   ./debloat.sh restore <pacote...>      -> reinstala pacote(s) removido(s)
#
# Observações:
#   - NÃO precisa de root. Os comandos usam `pm uninstall -k --user 0`,
#     que remove o app apenas para o usuário atual.
#   - Para desfazer um app específico: ./debloat.sh restore <pacote>
#
# ⚠️  AVISO: o commands.txt é AGRESSIVO e desativa quase todos os apps da
#     Samsung (Bixby, Game Launcher, My Files, Temas, etc.). Leia a lista e
#     remova/ajuste as linhas que você quer MANTER antes de rodar.
#     Remover certos pacotes pode causar travamento/loop — em último caso,
#     restaure o aparelho em modo Recovery (factory reset).

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CMDS="${CMDS:-$SCRIPT_DIR/commands.txt}"
LOG="$SCRIPT_DIR/debloat-$(date +%Y%m%d-%H%M%S).log"

die() { printf 'ERRO: %s\n' "$*" >&2; exit 1; }
info() { printf '%s\n' "$*"; }

need_adb() {
  command -v adb >/dev/null 2>&1 || die "adb não encontrado. Instale com: sudo apt install adb"
  adb start-server >/dev/null 2>&1
  local n
  n=$(adb devices | awk 'NR>1 && $2=="device" {c++} END{print c+0}')
  [ "$n" -ge 1 ] || die "Nenhum aparelho autorizado no adb. Verifique:
   1) 'USB Debugging' ativado em Opções do Desenvolvedor;
   2) cabo USB em modo de dados (não 'Somente carregar');
   3) confirme o aviso 'Permitir depuração USB?' no celular;
   4) 'adb devices' deve listar o aparelho como 'device' (não 'unauthorized')."
}

cmd_check() {
  info "== Verificando adb =="
  need_adb
  adb devices -l
  info "== Modelo / Android =="
  adb shell getprop ro.product.model
  adb shell getprop ro.build.version.release
}

cmd_restore() {
  need_adb
  [ $# -ge 1 ] || die "Uso: $0 restore <pacote...>"
  for p in "$@"; do
    info ">> reinstalando $p"
    adb shell pm install-existing --user 0 "$p" | tee -a "$LOG"
  done
}

cmd_run() {
  need_adb
  local total=0
  while IFS= read -r line <&3; do
    line="${line//$'\r'/}"           # remove \r (CRLF)
    [[ -z "${line// }" ]] && continue
    [[ "${line:0:1}" == "#" ]] && continue
    total=$((total+1))
    info "[$total] $line"
    local out
    out="$(adb shell "$line" < /dev/null 2>&1 | tr -d '\r')"
    info "     $out"
    printf '%s => %s\n' "$line" "$out" >> "$LOG"
  done 3< "$CMDS"
  info ""
  info "Concluído: $total comandos processados."
  info "Log completo: $LOG"
}

cmd_dryrun() {
  local total=0
  while IFS= read -r line; do
    line="${line//$'\r'/}"
    [[ -z "${line// }" ]] && continue
    [[ "${line:0:1}" == "#" ]] && continue
    total=$((total+1))
    info "[$total] adb shell $line"
  done < "$CMDS"
  info ""
  info "Total: $total comandos (nada foi executado)."
}

[ -f "$CMDS" ] || die "arquivo de comandos não encontrado: $CMDS"

case "${1:-run}" in
  check)    cmd_check ;;
  dry-run)  cmd_dryrun ;;
  restore)  shift; cmd_restore "$@" ;;
  run)
    if [ "${2:-}" != "-y" ]; then
      info "Vai executar os comandos de $CMDS no aparelho conectado."
      read -r -p "Digite SIM para continuar: " resp
      [ "$resp" = "SIM" ] || [ "$resp" = "sim" ] || [ "$resp" = "S" ] || [ "$resp" = "s" ] || \
        die "Cancelado."
    fi
    cmd_run
    ;;
  *) die "opção desconhecida: $1 (use: check | dry-run | run | restore)";;
esac
