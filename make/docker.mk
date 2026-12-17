COMPOSE_PROJECT_NAME	?= registry-proxy

# https://hub.docker.com/_/debian
DEBIAN_VERSION			?= 13.8-slim
DEBIAN_DIGEST			?= sha256:ab3b3c8c5159eebfca4376430132d53c4d425f869c765ecbe47177a030da575d

# https://github.com/squid-cache/squid/releases
SQUID_REPOSITORY		:= squid-cache/squid
SQUID_VERSION			?= 7_8
SQUID_ARCHIVE			:= squid-$(subst _,.,$(SQUID_VERSION)).tar.xz
SQUID_ARCHIVE_DIGEST	?= sha256:52cd716f568faccbd3e237d77fd3518cbfe1548dfa2ebd8871b5a112e8ab0063
SQUID_SIGNATURE			:= $(SQUID_ARCHIVE).asc
SQUID_SIGNATURE_DIGEST	?= sha256:0ecde5edfdff964fb3467ba168b7152b3bf898a7ffe00a624dc508732529832e

IMAGE_REPOSITORY		?= $(COMPOSE_PROJECT_NAME)
IMAGE_TAG				?= $(subst _,.,$(SQUID_VERSION))

# Path where the TLS CA cert and key pem file is located
ifndef TLS_CA_PEM
$(error variable TLS_CA_PEM is undefined)
endif
