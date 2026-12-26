.PHONY: check
check: # 🔄 Checks for newer versions of dependencies
	if [ ! -z "$(CHECK_TARGETS)" ]; then
		$(MAKE) $(CHECK_TARGETS)
	fi
