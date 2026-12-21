#!/bin/bash
echo "Installing Flux (source-controller and helm-controller) - takes about 2 minutes."
echo -n "Working"
while [ ! -f /tmp/.cnpe-setup-done ]; do echo -n "."; sleep 3; done
echo ""
echo "Flux is running in namespace flux-system. You will work declaratively - no UI needed."
