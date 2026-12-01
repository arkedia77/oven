# oven: read-only. NAS _results.txt of OvenBackupDaily. usage: scp to the machine, then powershell -NoProfile -ExecutionPolicy Bypass -File backup_results.ps1 -Sub leowin|leowin2 (prints last 30 lines, job rc>=8 only)
[CmdletBinding()]param([Parameter(Mandatory)][ValidateSet('leowin','leowin2')][string]$Sub)
$ProgressPreference='SilentlyContinue'; $ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Security
try{
 $pw=[Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes('C:\ProgramData\oven_backup\leowin_bk.bin'),$null,'LocalMachine'))
 $cred=New-Object System.Management.Automation.PSCredential('leowin_bk',(ConvertTo-SecureString $pw -AsPlainText -Force)); Remove-Variable pw
 New-PSDrive -Name OVRD -PSProvider FileSystem -Root '\\172.30.1.113\leowin_backup' -Credential $cred|Out-Null
 $f="\\172.30.1.113\leowin_backup\$Sub\_logs\_results.txt"
 $l=@(Get-Content -LiteralPath $f); "lines=$($l.Count) first=$($l[0].Substring(0,15)) last=$($l[-1].Substring(0,15))"
 $l|select -Last 30|%{$p=$_ -split ' '; $bad=($p|?{$_ -match '=(\d+)$' -and [int]$Matches[1] -ge 8}) -join ','; "$($p[0]) $($p[1]) $($p[2]) $bad"}
 "--- last full"; $l[-1]
}catch{"ERR $($_.FullyQualifiedErrorId)"}finally{Remove-PSDrive OVRD -Force -EA SilentlyContinue}
