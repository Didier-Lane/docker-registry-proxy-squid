# https://github.com/squid-cache/squid/releases
SQUID_REPOSITORY		:= squid-cache/squid
SQUID_VERSION			?= SQUID_7_8
SQUID_VERSION_DOTTED	:= $(subst _,.,$(subst SQUID_,,$(SQUID_VERSION)))
SQUID_ASSET_PATTERN		:= squid-%s.tar.xz

SQUID_ARCHIVE			:= $(subst %s,$(SQUID_VERSION_DOTTED),$(SQUID_ASSET_PATTERN))
SQUID_ARCHIVE_DIGEST	?= sha256:52cd716f568faccbd3e237d77fd3518cbfe1548dfa2ebd8871b5a112e8ab0063

SQUID_SIGNATURE			:= $(SQUID_ARCHIVE).asc
SQUID_SIGNATURE_DIGEST	?= sha256:0ecde5edfdff964fb3467ba168b7152b3bf898a7ffe00a624dc508732529832e

CHECK_TARGETS			+= squid/check

.PHONY: squid/check
squid/check:
	$(call github_check_release_version,$(SQUID_REPOSITORY),$(SQUID_VERSION),$(SQUID_ASSET_PATTERN) $(SQUID_ASSET_PATTERN).asc,s/SQUID_([0-9]+)_([0-9]+)$$/\1\.\2/)
