# leowin2 → NAS 백업 (oven 관리 · manifest = infra/leowin2_backup_manifest.md)
# ⛔이 파일은 UTF-8 **BOM 포함**으로 유지 — PS 5.1 은 BOM 없으면 CP949 로 읽어 한글 주석이 줄바꿈을 삼킨다(10-04 실측: BOM 없이 파싱 오류 6, BOM 넣고 0). 「주석만 영향」이라던 앞 기재는 틀렸음.
# 실행: 예약 작업(매일 04:00) 또는 수동 `powershell -NoProfile -File C:\scripts\leowin2_backup.ps1 [-DryRun]`
# 삭제 방어는 NAS 스냅샷이 맡는다 — robocopy /MIR 은 «최신 동기»만 (원본 삭제가 사본에도 번진다).
# 로그·결과는 C: 가 아니라 NAS 쪽에 쓴다(성공도 기록 — 성공 0 줄 = 「안 돌았다」).
[CmdletBinding()]   # 11-27: 모르는 인자(예: ssh·cmd 로 붙은 '-DryRun;')를 조용히 \$args 로 흘리지 않고 오류로 — 없으면 DryRun 의도가 실실행 됨(11-13 leowin2 실례 · 11-27 재현)
param([switch]$DryRun)
$ErrorActionPreference = 'Stop'

$Share   = '\\172.30.1.113\leowin_backup'   # admin 174649: 별도 공유(스냅샷이 공유 단위라 leofamily 하위 금지)
$Dest    = "$Share\leowin2"
$CredBin = 'C:\ProgramData\oven_backup\leowin_bk.bin'   # DPAPI LocalMachine 암호화 · ACL = SYSTEM·Administrators 만 · 원본 = mukl ~/vault/nas_leowin_bk.txt(값은 어디에도 안 적음)
$BkUser  = 'leowin_bk'
$Stamp   = Get-Date -Format 'yyyyMMdd_HHmmss'

# 루트별 제외 — manifest «뺄 것»과 1:1. 경로는 루트 기준 상대(/XD 는 이름 또는 전체 경로).
$Jobs = @(
  @{ Src='C:\Users\leowin2.DESKTOP-KSKH97R'; Name='home_leowin2.DESKTOP';
     XD=@('egmd\.venv','bp_train\.venv','egmd\s1\input','egmd\s1\s1b_train','bp_train\smoke','egmd\ckpt','egmd\magenta-2.1.4','bp_train\basic-pitch-0.4.0','.local','AppData\Roaming\uv\python','.cache\huggingface','AppData\Local\Temp','AppData\Local\Microsoft\Windows\INetCache','AppData\Local\Microsoft\WindowsApps');
     XF=@('NTUSER.DAT','ntuser.dat.LOG*','UsrClass.dat','UsrClass.dat.LOG*','*.tfrecord','C:\Users\leowin2.DESKTOP-KSKH97R\egmd\magenta.zip','C:\Users\leowin2.DESKTOP-KSKH97R\egmd\ckpt.zip','C:\Users\leowin2.DESKTOP-KSKH97R\bp_train\bp.zip') },  # zip 은 3070 이 명시한 3개만(전역 *.zip 금지)
  @{ Src='C:\Users\leo.LEOWIN2'; Name='home_leo.LEOWIN2';
     XD=@('lora_stage','.cache','AppData\Local\Temp','AppData\Local\Microsoft\Windows\INetCache','AppData\Local\Microsoft\WindowsApps'); XF=@('NTUSER.DAT','ntuser.dat.LOG*','UsrClass.dat','UsrClass.dat.LOG*') },  # 10-04 첫 실행: 레지스트리 하이브=오류 32(잠김)·WindowsApps 별칭=오류 1920 → 매일 FAIL 소음 방지
  @{ Src='C:\Users\leowin2'; Name='leowin2_projects';
     XD=@('ACE-Step-1.5\.venv','ACE-Step-1.5\checkpoints','fish-speech\.venv','fish-speech\checkpoints','arena_tts_test\.venv','GPT-SoVITS'); XF=@() },  # vocia 203553: GPT-SoVITS=설치본뿐·arena .venv 재설치
  @{ Src='C:\RVC'; Name='RVC';
     # G_*.pth·D_*.pth(학습 재개용) = 10-10 NAS 별도 보관(_archive\RVC_GD_20261010, 40개 대조) 뒤 제외 · kee 전결 162118 · vocia 224705
     # 11-02: vocia Applio 설치(C:\RVC\Applio · env · .uvcache) — 재설치·재다운로드분 제외 · 전처리 폴더는 이름(XDN)으로 — 경로 붙이면 C:\RVC\f0 만 빠져 하위 logs\<모델>\f0 이 안 빠졌음(10-04~ 기재와 실제 불일치)
     XD=@('.venv','venv','env','.uvcache','.pipcache','rvc\models','Applio\rvc\models','Applio\.git','ffmpeg_temp'); XDN=@('sliced_audios','sliced_audios_16k','f0','f0_voiced','extracted','eval','__pycache__'); XF=@('G_*.pth','D_*.pth') },
  @{ Src='C:\so-vits-svc-fork'; Name='so-vits-svc-fork'; XD=@('.venv'); XF=@() },
  @{ Src='C:\amt_tools'; Name='amt_tools';
     XD=@('hitmaking_gpu\venv','venv','omnizart_env','YourMT3','YourMT3_spaces','YourMT3_code','hf_cache','test_audio'); XF=@() }
  # SongFormer: 가중치 제외·*.log 만 포함 → 별도 잡(아래)
)

Add-Type -AssemblyName System.Security
$pw = [Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($CredBin), $null, 'LocalMachine'))
# New-PSDrive -Credential: 비밀번호가 명령줄에 안 남음. ⛔New-SmbMapping 은 ssh·서비스 세션에서 오류 1312(로그온 세션 없음) — 10-04 실측
$cred = New-Object System.Management.Automation.PSCredential($BkUser, (ConvertTo-SecureString $pw -AsPlainText -Force)); Remove-Variable pw
Get-PSDrive OVBK -ErrorAction SilentlyContinue | Remove-PSDrive -Force
New-PSDrive -Name OVBK -PSProvider FileSystem -Root $Share -Credential $cred | Out-Null
try {
  $LogDir = "$Dest\_logs"; New-Item -ItemType Directory -Force $LogDir | Out-Null
  $summary = @()
  foreach ($j in $Jobs) {
    $xd = $j.XD | ForEach-Object { Join-Path $j.Src $_ }
    $ra = @($j.Src, "$Dest\$($j.Name)", '/MIR', '/R:1', '/W:1', '/NP', '/FFT', '/XJ', "/LOG:$LogDir\$Stamp`_$($j.Name).log")
    if ($xd -or $j.XDN) { $ra += '/XD'; if ($xd) { $ra += $xd }; if ($j.XDN) { $ra += $j.XDN } }   # XDN = 이름만(어느 깊이든)
    if ($j.XF)    { $ra += '/XF'; $ra += $j.XF }
    if ($DryRun)  { $ra += '/L' }
    & robocopy @ra | Out-Null
    $rc = $LASTEXITCODE
    $summary += [pscustomobject]@{ job=$j.Name; rc=$rc; ok=($rc -lt 8) }
  }
  # SongFormer 는 *.log 만 · 원본 폴더는 10-25 정리로 삭제됨(hitmaking 152310) → 없으면 건너뜀(robocopy rc 16 = 10-26 FAIL 원인). NAS 사본 5파일은 /MIR 아니라 그대로 남음
  if (Test-Path -LiteralPath 'C:\amt_tools\SongFormer') {
    & robocopy 'C:\amt_tools\SongFormer' "$Dest\amt_tools_SongFormer_logs" '*.log' '/R:1' '/W:1' '/NP' "/LOG:$LogDir\$Stamp`_SongFormer_logs.log" $(if ($DryRun) { '/L' }) | Out-Null
    $summary += [pscustomobject]@{ job='SongFormer_logs'; rc=$LASTEXITCODE; ok=($LASTEXITCODE -lt 8) }
  } else { $summary += [pscustomobject]@{ job='SongFormer_logs'; rc='skip'; ok=$true } }

  $allOk = -not ($summary | Where-Object { -not $_.ok })
  $line = '{0} {1} {2} {3}' -f $Stamp, $(if ($DryRun) { 'DRYRUN' } else { 'RUN' }), $(if ($allOk) { 'OK' } else { 'FAIL' }), (($summary | ForEach-Object { "$($_.job)=$($_.rc)" }) -join ' ')
  Add-Content -Path "$LogDir\_results.txt" -Value $line   # 성공도 기록
  $line
  if (-not $allOk) { exit 8 }
} finally {
  Remove-PSDrive OVBK -Force -ErrorAction SilentlyContinue
}
