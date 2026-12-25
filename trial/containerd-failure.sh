#!/bin/bash
# Change a real host address so that the kicker restarts everything, and make containerd fail to
# start until the kicker has seen the failure. After that containerd is healthy again.
set -uo pipefail
. "$(dirname "$0")/lib.sh"; variant=$1
microk8s status --wait-ready --timeout 300 >/dev/null
mkdir -p /etc/systemd/system/$CONTAINERD.service.d
cat > /etc/systemd/system/$CONTAINERD.service.d/trial.conf <<'U'
[Unit]
StartLimitIntervalSec=0
[Service]
RestartSec=2
ExecStartPre=/bin/sh -c '! test -e /run/trial-fail'
U
systemctl daemon-reload
touch /run/trial-fail; start=$(now)
ip link add trial0 type dummy; ip addr add 198.51.100.7/32 dev trial0; ip link set trial0 up
seen=no
for _ in $(seq 150); do
  if journalctl -u $KICKER --since "$start" --no-pager | grep -qE 'error: snapctl|Failed to restart containerd'; then seen=yes; break; fi
  sleep 1
done
rm -f /run/trial-fail
result "$variant B: reissues: $(reissues "$start"); containerd restart failure seen by the kicker: $seen"
[ "$seen" = yes ] || exit 1
sleep 100
kubelite=$(state $KUBELITE); containerd=$(state $CONTAINERD)
ready=$(timeout 10 microk8s kubectl get --raw=/readyz 2>/dev/null || echo "no answer")
result "$variant B: 100 s after containerd could start again: containerd=$containerd kubelite=$kubelite api=$ready"
[ "$containerd" = active ] || exit 1
if [ "$variant" = stock ]; then
  [ "$kubelite" = inactive ]
else
  [ "$kubelite" = active ] && [ "$ready" = ok ] &&
    microk8s kubectl wait --for=condition=Ready node --all --timeout=120s
fi
