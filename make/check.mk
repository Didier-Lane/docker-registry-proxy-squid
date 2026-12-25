.PHONY: check
check: jq jq/check docker/check debian/check squid/check # 🔄 Checks for newer versions of dependencies
