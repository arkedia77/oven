# 스터디 — leowin 에서 PTT(펌웨어 TPM)를 켜면 «저절로 암호화»되나 (oven · 2026-11-30)

계기: 25H2 결정 ⑦의 빈칸 — 복구 키 없이 디스크가 잠기는 일이 생길 수 있나(C: 1TB · E: 16TB).

## 문서 (Microsoft Learn · 11-30 원문 열람)
- oem-bitlocker: 자동 장치 암호화 조건 = TPM 1.2/2.0 · **UEFI Secure Boot 켜짐** · Platform Secure Boot · (24H2 부터 HSTI/Modern Standby·DMA 조건은 빠짐).
- 같은 문서: «starts during Out-of-box (OOBE) experience» · «is **not enabled with local accounts**» · 막는 값 `HKLM\SYSTEM\CurrentControlSet\Control\BitLocker` `PreventDeviceEncryption`=1(REG_DWORD · bitlocker 개요에도 있음).
- bitlocker 개요: «When a **clean installation** … OOBE is finished … initialized on the OS drive and **fixed data drives**» · «If a device uses only local accounts, then it remains unprotected even though the data is encrypted».
- 원문에 없음: 제자리 업그레이드(22631→26200)에서 시작하는지를 직접 적은 문장. 검색 요약의 2차 보도는 엇갈림.
- ASRock FAQ 500 = 봇 차단으로 원문 못 봄. 검색 요약(2차): 300 시리즈 B360 PTT 지원 · CSM 끄기 권고 · 켜는 자리 F2 → Advanced → Security → Intel Platform Trust Technology. P4.20 화면에서 이름이 같은지는 현장 확인.

## 실측 (leowin · 읽기만 · 11-30 17:5x)
| 항목 | 값 |
|---|---|
| BitLocker C:·E: | 둘 다 FullyDecrypted · 키 보호기 없음 |
| TPM | TpmPresent False |
| Secure Boot | **False** · 부팅 = UEFI · 디스크 둘 다 GPT |
| 켜진 계정 | beomj·leo·reklcli 전부 PrincipalSource **Local** |
| PreventDeviceEncryption | 없음 |
| Windows RE | Enabled |
| Appraiser | 24H2·25H2·26H2 Red = **Tpm 하나** |
| 보드·BIOS | ASRock B360M-HDV · P4.20(2019-12-09) · i7-8700 |

## 판단
- 자동 암호화 조건 3개(Secure Boot · MS 계정 · 새 설치)가 지금 전부 안 맞음 → 위험 낮음. ⛔0 은 아님(제자리 업그레이드 문장이 문서에 없음).
- 그래도 업그레이드 앞에 `PreventDeviceEncryption=1` 한 줄 + 뒤에 BitLocker 재측정을 절차에 넣기를 권고(집행은 ⑦ «해» 뒤).
- Windows 가 이미 UEFI·GPT 라 CSM 을 꺼도 부팅 방식은 안 바뀔 것으로 봄(그래픽 카드 쪽은 미확인).
- Secure Boot 는 지금 꺼져 있어도 Appraiser 사유에 없음 → ⑦ 에서 같이 켤 근거 없음. PTT 만.
