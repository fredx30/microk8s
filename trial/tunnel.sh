#!/bin/bash
set -uo pipefail
. "$(dirname "$0")/lib.sh"; variant=$1
sleep 20
start=$(now); sleep 30
result "$variant A: reissues in 30 s before the tunnel: $(reissues "$start")"
modprobe ipip; start=$(now)
microk8s kubectl patch ippools.crd.projectcalico.org default-ipv4-ippool --type merge -p '{"spec":{"ipipMode":"Always","vxlanMode":"Never"}}'
addr=""
for _ in $(seq 60); do
  addr=$(ip -4 -o addr show tunl0 2>/dev/null | awk '{print $4}'); [ -n "$addr" ] && break; sleep 2
done
echo "hostname -I: $(hostname -I)"
[ -n "$addr" ] || { result "$variant A: INVALID, tunl0 never got an address"; exit 1; }
sleep 75
n=$(reissues "$start")
in_cert=$(grep -c "${addr%/*}\$" /var/snap/microk8s/current/certs/csr.conf || true)
result "$variant A: tunl0 got ${addr}; reissues after that: $n; tunnel address in certificate config: $in_cert"
if [ "$variant" = stock ]; then [ "$n" -ge 1 ]; else [ "$n" -eq 0 ]; fi
