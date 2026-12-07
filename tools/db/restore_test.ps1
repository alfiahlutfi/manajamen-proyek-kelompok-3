<#
 Uji restore backup ke database SEMENTARA (Laragon / Windows). Tidak menyentuh database produksi.
 Pemakaian (PowerShell):
   .\tools\db\restore_test.ps1 -Dump "D:\backup\acala_db_2026-12-06_2000.sql.gz"
 Bila mysql.exe tidak ada di PATH (Laragon), tambahkan:
   -MysqlExe "C:\laragon\bin\mysql\mysql-8.0.30-winx64\bin\mysql.exe"
 Password root Laragon biasanya kosong; bila ada: -Password "xxxx"
#>
param(
  [Parameter(Mandatory=$true)][string]$Dump,
  [string]$MysqlExe = "mysql",
  [string]$DbHost = "127.0.0.1",
  [int]$Port = 3306,
  [string]$User = "root",
  [string]$Password = "",
  [string]$TestDb = ("acala_restore_test_" + (Get-Date -Format "yyyyMMddHHmmss"))
)
$ErrorActionPreference = "Stop"
$required = "admin","area","cafe","carousel","event","gallery","menu","menu_category","menu_pilihan","menu_pilihan_pengaturan","operating_hours","reservation_rule"

if (-not (Test-Path $Dump)) { Write-Host "File tidak ditemukan: $Dump"; exit 2 }
if (-not $TestDb.StartsWith("acala_restore_test")) { Write-Host "DITOLAK: TestDb harus diawali acala_restore_test"; exit 2 }
if ($DbHost -like "*infinityfree*") { Write-Host "DITOLAK: host produksi"; exit 2 }

$args0 = @("-h", $DbHost, "-P", "$Port", "-u", $User)
if ($Password -ne "") { $args0 += "--password=$Password" }

# .gz -> file .sql sementara
$sql = $Dump; $tmp = $null
if ($Dump.EndsWith(".gz")) {
  $tmp = Join-Path $env:TEMP ("restore_" + [guid]::NewGuid().ToString("N") + ".sql")
  $in = [IO.File]::OpenRead($Dump); $gz = New-Object IO.Compression.GZipStream($in, [IO.Compression.CompressionMode]::Decompress)
  $out = [IO.File]::Create($tmp); $gz.CopyTo($out); $out.Close(); $gz.Close(); $in.Close()
  $sql = $tmp
}
if (Select-String -Path $sql -Pattern '^\s*(CREATE DATABASE|USE\s)' -List | Select-Object -First 1) {
  Write-Host "DITOLAK: dump memuat CREATE DATABASE / USE. Ekspor ulang tanpa opsi itu (lihat docs/BACKUP_RESTORE.md)."
  if ($tmp) { Remove-Item $tmp -Force }; exit 2
}

$fail = 0
try {
  Write-Host "Database uji: $TestDb"
  & $MysqlExe @args0 -e "CREATE DATABASE ``$TestDb`` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
  & $MysqlExe @args0 -N -e "SELECT CONCAT('Versi server: ', VERSION())"
  Write-Host "Mengimpor ..."
  $cmd = "`"$MysqlExe`" " + ($args0 -join " ") + " $TestDb < `"$sql`""
  cmd /c $cmd
  if ($LASTEXITCODE -ne 0) { throw "Impor gagal (kode $LASTEXITCODE)" }
  Write-Host "Impor selesai tanpa error."
  foreach ($t in $required) {
    $cnt = & $MysqlExe @args0 -N -e "SELECT COUNT(*) FROM ``$TestDb``.``$t``" 2>$null
    if ($LASTEXITCODE -ne 0) { Write-Host ("  HILANG   " + $t); $fail = 1 }
    else {
      Write-Host ("  OK       {0,-26} {1} baris" -f $t, $cnt)
      if (($t -eq "admin" -or $t -eq "cafe") -and [int]$cnt -lt 1) { Write-Host "  GAGAL    $t kosong"; $fail = 1 }
    }
  }
} catch { Write-Host "ERROR: $_"; $fail = 1 }
finally {
  & $MysqlExe @args0 -e "DROP DATABASE IF EXISTS ``$TestDb``" 2>$null
  Write-Host "Database sementara $TestDb dihapus."
  if ($tmp -and (Test-Path $tmp)) { Remove-Item $tmp -Force }
}
if ($fail -eq 0) { Write-Host "HASIL: RESTORE LULUS" } else { Write-Host "HASIL: RESTORE GAGAL" }
exit $fail
