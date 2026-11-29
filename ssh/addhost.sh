#!/bin/bash
# Add or change the VPS domain, then issue its certificate.
if [[ ! -x /usr/bin/setdomain ]]; then
	echo "ERROR: /usr/bin/setdomain is missing. Reinstall the menu commands first." >&2
	exit 1
fi

/usr/bin/setdomain || exit 1

if [[ -x /usr/bin/certv2ray ]]; then
	/usr/bin/certv2ray
else
	echo "WARNING: certv2ray is missing; certificate was not issued." >&2
fi
