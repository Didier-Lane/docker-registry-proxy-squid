# https://hub.docker.com/r/docker/dockerfile
# syntax=docker/dockerfile:1.29

ARG DEBIAN_VERSION=13.4-slim
ARG DEBIAN_DIGEST=sha256:5fb70129351edec3723d13f427400ecae3f13b83750e23ad47c46721effcf2db

#
# base stage
#
FROM debian:${DEBIAN_VERSION}@${DEBIAN_DIGEST} AS base

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-Eeuo", "pipefail", "-c"]

RUN <<EOR
	# cache apt packages
	# https://hub.docker.com/r/docker/dockerfile#example-cache-apt-packages
	rm -f /etc/apt/apt.conf.d/docker-clean
	echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache
EOR

RUN --mount=type=cache,target=/var/cache/apt \
	--mount=type=cache,target=/var/lib/apt \
	<<EOR
	# Upgrade packages
	apt-get update
	apt-get upgrade -y
	# Install run deps
	apt-get install -y \
		ca-certificates \
		openssl \
		libltdl7 \
		libstdc++-13-dev \
		libgcc-13-dev \
		perl
	# Create user squid
	useradd --system --uid 999 --create-home \
		--home-dir /var/cache/squid --user-group squid
	usermod --append --groups tty squid
	mkdir -p /var/run/squid
	chown squid:squid -R /var/run/squid
EOR

#
# build stage
#
FROM base AS build

ARG NPROC=2

ARG SQUID_VERSION=SQUID_7_5
ARG SQUID_VERSION_DOTTED=7.5
ARG SQUID_ARCHIVE=squid-7.5.tar.xz
ARG SQUID_ARCHIVE_DIGEST=sha256:f6058907db0150d2f5d228482b5a9e5678920cf368ae0ccbcecceb2ff4c35106
ARG SQUID_SIGNATURE=squid-7.5.tar.xz.asc
ARG SQUID_SIGNATURE_DIGEST=sha256:2637a60ea4e30e7573641d7b07fe8551f063aed08c274287e8fddc23aeda0b28

ENV SQUID_RELEASES=https://github.com/squid-cache/squid/releases
ENV SQUID_ARCHIVE_URL="${SQUID_RELEASES}/download/${SQUID_VERSION}/${SQUID_ARCHIVE}"
ENV SQUID_ARCHIVE_DIGEST_HASH="${SQUID_ARCHIVE_DIGEST#*:}"
ENV SQUID_ARCHIVE_DIGEST_ALG="${SQUID_ARCHIVE_DIGEST%:*}"
ENV SQUID_SIGNATURE_URL="${SQUID_RELEASES}/download/${SQUID_VERSION}/${SQUID_SIGNATURE}"
ENV SQUID_SIGNATURE_DIGEST_HASH="${SQUID_SIGNATURE_DIGEST#*:}"
ENV SQUID_SIGNATURE_DIGEST_ALG="${SQUID_SIGNATURE_DIGEST%:*}"

# Install build dependencies
RUN --mount=type=cache,target=/var/cache/apt \
	--mount=type=cache,target=/var/lib/apt \
	<<EOR
	apt-get install -y \
		curl \
		libssl-dev \
		build-essential \
		automake \
		autoconf \
		libtool \
		libcap-dev \
		gnupg
EOR

WORKDIR /tmp

# Prepare Squid source
RUN --mount=type=cache,target=/tmp \
	<<EOR
	# get squid sources tarball
	curl \
		--etag-compare "${SQUID_ARCHIVE}.etag" \
		--etag-save "${SQUID_ARCHIVE}.etag" \
		-fSLO "$SQUID_ARCHIVE_URL"
	# checksum of sources digest
	# echo "f6058907db0150d2f5d228482b5a9e5678920cf368ae0ccbcecceb2ff4c35106" squid-7.5.tar.xz | "sha256sum" -c -
	echo "$SQUID_ARCHIVE_DIGEST_HASH" "$SQUID_ARCHIVE" | "${SQUID_ARCHIVE_DIGEST_ALG}sum" -c -
	# get signature for squid.tar.xz
	curl \
		--etag-compare "${SQUID_SIGNATURE}.etag" \
		--etag-save "${SQUID_SIGNATURE}.etag" \
		-fSLO "$SQUID_SIGNATURE_URL"
	# checksum of signature digest
	# echo "2637a60ea4e30e7573641d7b07fe8551f063aed08c274287e8fddc23aeda0b28" squid-7.5.tar.xz.asc | "sha256sum" -c -
	echo "${SQUID_SIGNATURE_DIGEST_HASH}" "$SQUID_SIGNATURE" | "${SQUID_SIGNATURE_DIGEST_ALG}sum" -c -
	# verify squid sources tarball with the gpg signature
	key="$( grep -Eo '^Key\s+:\s+([A-Z0-9]+)' $SQUID_SIGNATURE | sed 's/Key\s*:\s*//g' )"
	keyring="$( grep -Eo '^Keyring\s*:.*' $SQUID_SIGNATURE | sed 's/Keyring\s*:\s*//g' )"
	keyserver="$( grep -Eo '^Keyserver\s*:.*' $SQUID_SIGNATURE | sed 's/Keyserver\s*:\s*//g' )"
	echo "key=$key"
	echo "keyring=$keyring"
	echo "keyserver=$keyserver"
	gpg --status-fd 1 --keyserver "$keyserver" --recv-keys "$key"
	gpg --status-fd 1 --verify "$SQUID_SIGNATURE" "$SQUID_ARCHIVE"
	# extract the squid sources tarball
	tar xvf "$SQUID_ARCHIVE"
EOR

WORKDIR "/tmp/squid-${SQUID_VERSION_DOTTED}"

# Build Squid
RUN --mount=type=cache,target=/tmp \
	<<EOR
	./configure \
		--build=x86_64-linux-gnu \
		--host=x86_64-linux-gnu \
		--bindir=/usr/local/bin \
		--sbindir=/usr/local/sbin \
		--libexecdir=/usr/local/bin \
		--sysconfdir=/etc/squid \
		--datarootdir=/usr/share \
		--without-man \
		--with-default-user=squid \
		--with-swapdir=/var/cache/squid \
		--with-pidfile=/var/run/squid/squid.pid \
		--with-openssl \
		--with-large-files \
		--enable-ipv6 \
		--enable-ssl \
		--enable-ssl-crtd \
		--enable-arch-native \
		--enable-silent-rules \
		--disable-strict-error-checking \
		--disable-auto-locale \
		--disable-dependency-tracking \
		--disable-auth \
		--disable-icap-client \
		--disable-snmp \
		--disable-eui \
		--disable-htcp \
		--disable-select \
		--disable-poll \
		--disable-kqueue \
		--disable-epoll \
		--disable-devpoll \
		--without-psapi \
		--without-nettle \
		--without-gnutls \
		--without-mit-krb5 \
		--without-heimdal-krb5 \
		--without-gss \
		--without-ldap \
		--without-sasl \
		--without-systemd \
		--without-netfilter-conntrack \
		--without-tdb \
		--without-cppunit \
		CFLAGS="-g0 -O2" \
		CXXFLAGS="-g0 -O2" \
		LDFLAGS="-s"
	make -j "$NPROC"
	make install
EOR

#
# final stage
#
FROM base AS final

RUN rm -rf /var/lib/{apt,dpkg,cache,log}/*

COPY --from=build /usr/local/bin /usr/local/bin
COPY --from=build /usr/local/sbin /usr/local/sbin
COPY --from=build /etc/squid /etc/squid
COPY --from=build /usr/share /usr/share

USER squid

VOLUME /var/cache/squid

EXPOSE 3128

COPY --chmod=0644 Dockerfile.d/etc /etc/squid
COPY --chmod=+x Dockerfile.d/entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]

HEALTHCHECK \
	--interval=30s --timeout=5s --retries=3 \
	--start-period=5s --start-interval=5s \
	CMD /bin/bash -Eeuo pipefail -c "test -f /var/run/squid/squid.pid"
