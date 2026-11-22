#!/bin/bash
# oven: same for leowin2 (ssh alias leowin2). usage: l2ps.sh 'script'
ENC=$(printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 | tr -d '\n')
ssh -o ConnectTimeout=20 leowin2 "powershell -NoProfile -EncodedCommand $ENC"
