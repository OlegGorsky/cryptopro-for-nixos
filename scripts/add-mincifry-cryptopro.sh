#!/usr/bin/env bash
# Ставит ГОСТ-корень УЦ Минцифры в хранилище КриптоПро текущего пользователя
# (uRoot) и выпускающий ГОСТ-сертификат в uCA. Нужен для ГОСТ-TLS в Chromium-Gost:
# без него www.gosuslugi.ru и другие сайты с ГОСТ-сертификатом Минцифры дают
# ERR_CERT_AUTHORITY_INVALID («Ошибка нарушения конфиденциальности»).
#
#   bash scripts/add-mincifry-cryptopro.sh          # спросит подтверждение КриптоПро
#   bash scripts/add-mincifry-cryptopro.sh --yes    # подтвердить установку корня автоматически
#
# Запускать от обычного пользователя, без sudo: хранилище uRoot — пользовательское.
set -Eeuo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
root="$here/certs/mincifry_gost2025_root.pem"
sub="$here/certs/mincifry_gost2025_subca.pem"
root_sha256="5B:51:DB:72:1B:7C:34:95:8E:D7:43:2A:E9:17:A9:12:97:DD:37:50:8B:2C:AE:4F:85:8F:FB:AC:6B:C5:25:EF"
sub_sha256="B8:09:28:1B:F0:7B:86:5B:CD:D7:F5:74:6B:F1:EB:B7:CC:EE:09:3D:5C:63:B0:16:DD:91:EE:3B:22:CD:A8:D1"
root_sha1="656f78a4649a650e54043043b1c5eeec128704a9"
sub_sha1="59064decebc5145cc1be8465c292cbe2ef83b31d"
yes=0; [[ ${1:-} == --yes ]] && yes=1

[[ ${EUID:-$(id -u)} -ne 0 ]] || { echo "запускай без sudo — uRoot это хранилище текущего пользователя" >&2; exit 1; }
certmgr=/opt/cprocsp/bin/amd64/certmgr
[[ -x $certmgr ]] || certmgr="$(command -v certmgr || true)"
[[ -n $certmgr && -x $certmgr ]] || { echo "нет certmgr: сначала установи КриптоПро CSP (skills/cryptopro-nixos)" >&2; exit 1; }

openssl_run() {
  if command -v openssl >/dev/null 2>&1; then openssl "$@"
  else nix-shell -p openssl --run "openssl $(printf '%q ' "$@")"; fi
}
check_fp() {  # файл ожидаемый-sha256
  local fp; fp="$(openssl_run x509 -in "$1" -noout -fingerprint -sha256 | cut -d= -f2)"
  if [[ $fp != "$2" ]]; then
    echo "SHA-256 $1 не совпадает:" >&2; echo "  файл:     $fp" >&2; echo "  ожидался: $2" >&2
    echo "Сверь с certs/README.md и официальным источником, прежде чем менять отпечаток." >&2
    exit 1
  fi
}
# Вывод сначала в переменную: `certmgr | grep -q` под pipefail даёт ложное «нет»
# (grep закрывает канал раньше), и тогда certmgr -inst предложит УДАЛИТЬ уже
# установленный корень. На этом уже спотыкались.
in_store() {
  local out; out="$("$certmgr" -list -store "$1" 2>/dev/null || true)"
  [[ ${out,,} == *"$2"* ]]
}

check_fp "$root" "$root_sha256"
check_fp "$sub" "$sub_sha256"

# Бэкап списка хранилищ перед изменением (без закрытых ключей — только список).
backup="${XDG_STATE_HOME:-$HOME/.local/state}/cryptopro-for-nixos"
mkdir -p "$backup"
ts="$(date +%Y%m%d-%H%M%S)"
"$certmgr" -list -store uRoot > "$backup/uRoot-$ts.txt" 2>&1 || true
"$certmgr" -list -store uCA > "$backup/uCA-$ts.txt" 2>&1 || true
echo "список хранилищ сохранён: $backup/{uRoot,uCA}-$ts.txt"

if in_store uRoot "$root_sha1"; then
  echo "уже есть в uRoot: Минцифры России НУЦ корневой (ГОСТ 2025)"
else
  echo "ставлю ГОСТ-корень в uRoot (КриптоПро попросит подтверждение)…"
  if (( yes )); then echo o | "$certmgr" -inst -store uRoot -file "$root"
  else "$certmgr" -inst -store uRoot -file "$root"; fi
  in_store uRoot "$root_sha1" || { echo "корень не появился в uRoot" >&2; exit 1; }
  echo "добавлено в uRoot"
fi

if in_store uCA "$sub_sha1"; then
  echo "уже есть в uCA: Минцифры России НУЦ подчиненный (ГОСТ 2025)"
else
  "$certmgr" -inst -store uCA -file "$sub" >/dev/null
  echo "добавлено в uCA"
fi

echo "Готово. Полностью закрой Chromium-Gost (меню → «Выход») и открой заново."
