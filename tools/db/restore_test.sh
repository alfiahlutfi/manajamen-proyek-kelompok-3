#!/usr/bin/env bash
# Uji restore backup ke database SEMENTARA, lalu memeriksa isinya, lalu menghapus database sementara itu.
# TIDAK PERNAH menyentuh database produksi.
#
# Pemakaian:  tools/db/restore_test.sh backup.sql        (atau backup.sql.gz)
# Variabel opsional: MYSQL_HOST (127.0.0.1) MYSQL_PORT (3306) MYSQL_USER (root) MYSQL_PWD (password)
#                    TEST_DB (harus diawali "acala_restore_test")
# Kode keluar: 0 = restore dan pemeriksaan lulus, 1 = ada yang gagal, 2 = ditolak (pengaman).
set -euo pipefail

DUMP="${1:-}"
HOST="${MYSQL_HOST:-127.0.0.1}"
PORT="${MYSQL_PORT:-3306}"
DBUSER="${MYSQL_USER:-root}"
TEST_DB="${TEST_DB:-acala_restore_test_$(date +%Y%m%d%H%M%S)}"
REQUIRED_TABLES="admin area cafe carousel event gallery menu menu_category menu_pilihan menu_pilihan_pengaturan operating_hours reservation_rule"

[ -n "$DUMP" ] && [ -f "$DUMP" ] || { echo "Pemakaian: $0 <file.sql|file.sql.gz>"; exit 2; }
case "$TEST_DB" in acala_restore_test*) ;; *) echo "DITOLAK: TEST_DB harus diawali 'acala_restore_test'"; exit 2 ;; esac
case "$HOST" in *infinityfree*) echo "DITOLAK: host produksi tidak boleh dipakai untuk uji restore"; exit 2 ;; esac

reader() { if [[ "$DUMP" == *.gz ]]; then gunzip -c "$DUMP"; else cat "$DUMP"; fi; }

# Dump yang memuat CREATE DATABASE / USE akan menulis ke database lain (mis. nama produksi). Tolak.
if reader | head -n 300 | grep -q -i -E '^[[:space:]]*(CREATE DATABASE|USE[[:space:]])'; then
  echo "DITOLAK: dump memuat CREATE DATABASE / USE. Ekspor ulang tanpa opsi itu (lihat docs/BACKUP_RESTORE.md)."
  exit 2
fi

M=(mysql -h "$HOST" -P "$PORT" -u "$DBUSER")
cleanup() { "${M[@]}" -e "DROP DATABASE IF EXISTS \`$TEST_DB\`" >/dev/null 2>&1 || true; echo "Database sementara $TEST_DB dihapus."; }
trap cleanup EXIT

echo "Server     : $HOST:$PORT (user $DBUSER)"
echo "Database uji: $TEST_DB"
"${M[@]}" -e "CREATE DATABASE \`$TEST_DB\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
"${M[@]}" -N -e "SELECT CONCAT('Versi server: ', VERSION())"

echo "Mengimpor $DUMP ..."
reader | "${M[@]}" "$TEST_DB"
echo "Impor selesai tanpa error."

fail=0
echo "--- Pemeriksaan tabel wajib ---"
for t in $REQUIRED_TABLES; do
  if cnt=$("${M[@]}" -N -e "SELECT COUNT(*) FROM \`$TEST_DB\`.\`$t\`" 2>/dev/null); then
    printf '  OK       %-26s %s baris\n' "$t" "$cnt"
    case "$t" in admin|cafe) [ "$cnt" -ge 1 ] || { echo "  GAGAL    $t kosong (seharusnya minimal 1 baris)"; fail=1; } ;; esac
  else
    printf '  HILANG   %s\n' "$t"; fail=1
  fi
done

echo "--- Tabel log (boleh belum ada pada backup lama) ---"
for t in security_event_log app_error_log; do
  if cnt=$("${M[@]}" -N -e "SELECT COUNT(*) FROM \`$TEST_DB\`.\`$t\`" 2>/dev/null); then echo "  ada      $t ($cnt baris)"; else echo "  belum ada $t"; fi
done

if [ "$fail" -eq 0 ]; then echo "HASIL: RESTORE LULUS"; else echo "HASIL: RESTORE GAGAL"; fi
exit "$fail"
