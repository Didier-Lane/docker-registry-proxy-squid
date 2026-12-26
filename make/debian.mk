# https://hub.docker.com/_/debian
DEBIAN_VERSION			?= 13.8-slim
DEBIAN_DIGEST			?= sha256:ab3b3c8c5159eebfca4376430132d53c4d425f869c765ecbe47177a030da575d

CHECK_TARGETS			+= debian/check

.PHONY: debian/check
debian/check:
	$(call dockerhub_check_version,debian,$(DEBIAN_VERSION),13-slim,trixie)
