#!/bin/bash
# oven: leowin OvenBackupDaily -> ExecutionTimeLimit=PT72H StartWhenAvailable=False (되돌림)
# LEO 손 실행용(kee 2026-11-30 175914 · ops 394). 바꾸는 값은 이 둘뿐. 반대 = leowin_backup_ptt12.sh
# usage: bash leowin_backup_ptt12_undo.sh            바꾸고 다시 읽어 확인
#        bash leowin_backup_ptt12_undo.sh --check    읽기만(변경 0)
set -u
case "${1-}" in ''|--check) ;; *) echo "모르는 인자: $1 (쓸 수 있는 것: --check) — 아무것도 안 함"; exit 2;; esac
[ $# -le 1 ] || { echo "인자가 너무 많음 — 아무것도 안 함"; exit 2; }
W="$(cd "$(dirname "$0")" && pwd)/wps.sh"
READ='$ProgressPreference="SilentlyContinue";$ErrorActionPreference="Stop";try{$n=(Get-ScheduledTask -TaskName OvenBackupDaily).Settings;"ETL=$($n.ExecutionTimeLimit) SWA=$($n.StartWhenAvailable)"}catch{"ERR $($_.Exception.HResult)";exit 1}'
SET='$ProgressPreference="SilentlyContinue";$ErrorActionPreference="Stop";try{$s=(Get-ScheduledTask -TaskName OvenBackupDaily).Settings;$s.ExecutionTimeLimit="PT72H";$s.StartWhenAvailable=$False;Set-ScheduledTask -TaskName OvenBackupDaily -Settings $s|Out-Null;"SET_OK"}catch{"ERR $($_.Exception.HResult) $($_.FullyQualifiedErrorId)";exit 1}'
run(){ bash "$W" "$1" </dev/null 2>/dev/null | iconv -f CP949 -t UTF-8 -c | tr -d '\r' | grep -E '^(ETL=|SET_OK|ERR)'; }
WANT='ETL=PT72H SWA=False'
B=$(run "$READ"); echo "지금: ${B:-읽기 실패}"
case "$B" in ETL=*) ;; *) echo "FAIL — leowin 을 못 읽음 · 바꾼 것 없음"; exit 1;; esac
if [ "${1-}" = --check ]; then echo "읽기만 함 · 바꾼 것 없음 (목표: $WANT)"; exit 0; fi
if [ "$B" = "$WANT" ]; then echo "OK — 이미 목표값 · 바꾼 것 없음"; exit 0; fi
S=$(run "$SET"); A=$(run "$READ")
echo "뒤:   ${A:-읽기 실패}"
if [ "$A" = "$WANT" ]; then echo "OK — 적용됨"; exit 0; fi
echo "FAIL — 목표($WANT)와 다름 · 명령 결과: ${S:-없음} — 이 줄들을 kee 에 그대로 붙여 주세요"; exit 1
