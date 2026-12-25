#!/bin/bash
# Repack the released 1.36 snap. "fixed" gets the scripts from the two fix branches.
set -euxo pipefail
snap download microk8s --channel=1.36/stable --basename=stock
sudo unsquashfs -q -n -d root stock.snap
if [ "$1" = fixed ]; then
  git show origin/ignore-calico-ipip-address:microk8s-resources/actions/common/utils.sh | sudo tee root/actions/common/utils.sh >/dev/null
  git show origin/kicker-always-start-kubelite:microk8s-resources/wrappers/apiservice-kicker | sudo tee root/apiservice-kicker >/dev/null
fi
grep -n 'for CNI_INTERFACE' root/actions/common/utils.sh
grep -n 'daemon-containerd' root/apiservice-kicker
sudo snap pack root --filename=trial.snap
