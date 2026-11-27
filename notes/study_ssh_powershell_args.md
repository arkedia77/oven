# 스터디 — Windows OpenSSH 기본 셸 × `powershell -File` 인자 해석 (oven · 2026-11-27)

plan.md learning 큐 항목(시한 11-19 · **8일 늦음**). 계기: 11-13 leowin2 에서 `-DryRun` 의도가 실실행 1회.

## 문서 (Microsoft Learn · 11-27 열람)
- about_PowerShell_exe(5.1): «All values typed after the **File** parameter are interpreted as the script filepath and parameters passed to that script» · «**File** *must* be the last parameter» · 스위치는 «included or omitted» · «It isn't possible to pass an explicit boolean value for a switch parameter … removed in PowerShell 6» · «Parameters passed to the script are passed as literal strings, after interpretation by the current shell».
- 같은 문서: `-ExecutionPolicy` = 현재 세션만(`$Env:PSExecutionPolicyPreference`) · 레지스트리 안 바꿈.
- OpenSSH Server configuration: 기본 셸 = **cmd.exe** · 바꾸려면 `HKLM\SOFTWARE\OpenSSH` `DefaultShell`.
- about_Execution_Policies(5.1): 기본값 = Windows **클라이언트 Restricted** / 서버 RemoteSigned.
- 문서에 없던 것: `-Command`/`-EncodedCommand` 안의 `& x.ps1` 에 정책이 걸리는지 · ssh 원격 명령이 `cmd /c` 로 넘어가는지 → 아래 실측으로 메움.

## 실측 (leowin · leowin2 · 11-27 13:0x · 시험 스크립트 `param([switch]$DryRun,[int]$Ipg=0)` 이 받은 값만 찍음)
| # | ssh 로 넘긴 줄 | 결과 |
|---|---|---|
| A | `powershell -NoProfile -File t.ps1 -DryRun` | **실행 거부**(UnauthorizedAccess) — 정책 전 범위 Undefined = Restricted(클라이언트 기본) |
| A2 | `… -ExecutionPolicy Bypass -File t.ps1 -DryRun` | DryRun=True ✅ |
| B | `… -File t.ps1 -DryRun; echo x` | 오류(`x` 를 Ipg int 로 못 바꿈) — 스크립트 안 돎 |
| **E** | `… -File t.ps1 -DryRun;` | ★**DryRun=False · `$args=[-DryRun;]` · 스크립트가 그대로 실실행** |
| C | `… -DryRun & echo x` | DryRun=True(cmd 의 구분자는 `&`, `;` 아님) |
| D | `… -DryRun -Ipg 5` | DryRun=True Ipg=5 |
| F/G | `-DryRun:$true` / `:$false` | 오류(5.1 -File 은 스위치 값 못 받음 · 문서와 일치) |
| H | EncodedCommand 안 `& .\t.ps1 -DryRun` | **실행 거부**(Bypass 없으면 `&` 도 정책에 걸림) |
| I | EncodedCommand 안 `Start-Process powershell -ArgumentList @(…,"-Bypass","-File",…,"-DryRun")` | DryRun=True ✅ |
| J | 스크립트에 `[CmdletBinding()]` 넣고 E 그대로 | **오류**(«'DryRun;' 매개 변수 없음») — 안 돎 ✅ |

## 11-13 기전 (재현으로 확정)
cmd 는 `;` 를 명령 구분자로 안 본다 → `-DryRun;` 한 덩어리가 문자열 그대로 PowerShell 로 감 → 이름이 안 맞아 스위치는 False · 고급 함수가 아닌 스크립트는 **모르는 인자를 오류 없이 `$args` 로 받음** → DryRun 없는 실실행. (뒤에 정수로 못 바꿀 토큰이 오면 B 처럼 오류로 끝나 우연히 안전.)

## 판단 · 조치
- ✅**두 백업 스크립트에 `[CmdletBinding()]`**(oven c0edb29) — 모르는 인자 = 오류(fail-closed). 예약 작업 인자는 `-File` 경로뿐이라 영향 0(실측) · 재배포 뒤 두 대 DRYRUN OK.
- 규칙 그대로: 원격 PS 는 EncodedCommand(`tools/win/wps.sh`·`l2ps.sh`) · 스위치 넘길 땐 I 꼴 또는 `-ExecutionPolicy Bypass -File … -DryRun`(뒤에 `;` 금지 — cmd 에선 `&`).
- 새 스크립트도 `[CmdletBinding()]` 를 머리에 둔다(모르는 인자를 삼키는 기본값이 사고의 반쪽).
- 안 한 것: DefaultShell 을 PowerShell 로 바꾸기 — sshd 공용 설정 · 다른 슬롯(hf·archy2·3070) 줄이 cmd 를 전제로 짜였을 수 있음 → 이득보다 깨질 범위가 큼.
