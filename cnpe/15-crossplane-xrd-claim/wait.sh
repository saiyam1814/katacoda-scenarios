#!/bin/bash
echo "Installing Crossplane v2 + function-patch-and-transform (2-4 minutes)."
echo -n "Working"
while [ ! -f /tmp/.cnpe-setup-done ]; do echo -n "."; sleep 3; done
echo ""
echo "Ready. Namespace team-apps exists and /root/bucket-composition.yaml is supplied."
