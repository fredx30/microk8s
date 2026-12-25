KICKER=snap.microk8s.daemon-apiserver-kicker
KUBELITE=snap.microk8s.daemon-kubelite
CONTAINERD=snap.microk8s.daemon-containerd
reissues() { journalctl -u $KICKER --since "$1" --no-pager | grep -c "Reconfiguring the kube-apiserver" || true; }
state() { systemctl is-active "$1" || true; }
result() { echo "RESULT $*"; echo "- $*" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"; }
now() { date '+%F %T'; }
