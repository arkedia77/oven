#!/bin/bash
# oven: run a PowerShell script on leowin via EncodedCommand (ASCII scripts). usage: wps.sh 'script'
ENC=$(printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 | tr -d '\n')
ssh -o ConnectTimeout=20 -p 2222 leo@100.110.30.103 "powershell -NoProfile -EncodedCommand $ENC"
