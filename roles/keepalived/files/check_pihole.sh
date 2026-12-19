#!/bin/sh
# Healthy = Pi-hole answers its own name AND Unbound answers locally. Neither needs the internet,
# so an internet outage never takes the VIP away from both Pis.
dig +time=1 +tries=2 @127.0.0.1 pi.hole | grep -q 'status: NOERROR' || exit 1
dig +time=1 +tries=2 @127.0.0.1 -p 5335 localhost | grep -q 'status: NOERROR' || exit 1
