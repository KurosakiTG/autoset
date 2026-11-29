#!/bin/bash
# Compatibility wrapper. DNS is configured manually by setdomain.
if [[ -x /usr/bin/setdomain ]]; then
	exec /usr/bin/setdomain
fi
echo "ERROR: /usr/bin/setdomain is missing. Reinstall the menu commands first." >&2
exit 1
