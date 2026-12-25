# Docker Registry Proxy Squid

> A Cache Proxy to any Docker registries based on [Squid](https://www.squid-cache.org/)

## About

This project provides a cache reverse proxy to prevent pull rate limiting and speed up the kick-off a local Kubernetes cluster such as [Kind](https://kind.sigs.k8s.io/), [VIND](https://github.com/loft-sh/vind) or any other "In Docker" equivalents.

It relies on Squid [SslBump Peek and Splice](https://wiki.squid-cache.org/Features/SslPeekAndSplice) feature to cache docker images.

It includes the [makefile-base](https://github.com/Didier-Lane/makefile-base) project as a Git Subtree in the [make/base](./make/base) directory.

> [!TIP]
> Operations are organized as abstract make recipes, just run `make` to see the list of available targets

## Requirements
- Docker
- Docker Compose
- OpenSSL for [generating a self-signed CA certificate](#generate-a-self-signed-ca-certificate)
- Make

## Generate a self-signed CA certificate

> [!NOTE]
>The bellow example demonstrates how to generate a self-signed ECDSA CA certificate with openssl

<details>
<summary>Generate a self-signed CA certificate</summary>

Create the private key

```shell
openssl ecparam -genkey -name secp384r1 -out CA.key
```

Create the certificate configuration file

```shell
cat <<-EOF > CA.cnf
[ req ]
default_bits       = 4096
prompt             = no
default_md         = SHA384
distinguished_name = dn
req_extensions     = v3_req
[ dn ]
countryName  = FR
stateOrProvinceName = Paris
localityName  = Paris
organizationName  = Example
organizationalUnitName = IT
commonName = Example Certification Authority
[ v3_req ]
basicConstraints = critical,CA:TRUE
keyUsage = critical, digitalSignature, cRLSign, keyCertSign
subjectKeyIdentifier = hash
EOF
```

Create the CA certificate signing request

```shell
openssl req -new -SHA384 -nodes -out CA.csr -key CA.key -config CA.cnf
```

Create the CA certificate

```shell
openssl x509 -req -SHA384 -days 3650 -in CA.csr -signkey CA.key -extfile CA.cnf -out CA.crt
```

Finally concat the CA key and cert for later use with squid

```shell
cat CA.key CA.crt > CA-key-and-cert.pem
```
</details>

### Trust the self-signed CA certificate

> [!IMPORTANT]
>You need to trust the self-signed CA certificate in order to be able to use the proxy

<details>
<summary>Debian / Ubuntu</summary>

```shell
sudo cp CA.crt /usr/local/share/ca-certificates
sudo update-ca-certificates
```

</details>

<details>
<summary>Fedora / Arch</summary>

```shell
sudo trust anchor --store CA.crt
sudo update-ca-trust
```

</details>

## Usage

Create the `.env.local` [extra environment file] with the following content to persist the `TLS_CA_PEM` variable accross the project lifecycle.

```shell
TLS_CA_PEM=/path/to/CA-key-and-cert.pem
```

Run `make` to generate the `.env` file, you can override any of the below listed [environment variables](#environment-variables) by passing them to `make` when generating the `.env` file


> [!TIP]
> You can execute `make clean` to remove the `.env` file

## Build image

Run `make build` to build the Docker image

> [!NOTE]
> Build takes about 5 minutes to compile squid depending on your system compute capabilities

## Configure Container Runtime

<details>
<summary>Docker</summary>

>Create the file `/etc/systemd/system/docker.service.d/http-proxy.conf` with the following content

```shell
sudo mkdir -p /etc/systemd/system/docker.service.d

cat <<EOF | sudo tee /etc/systemd/system/docker.service.d/http-proxy.conf
[Service]
Environment="HTTPS_PROXY=http://127.0.0.1:3128/"
EOF

sudo systemctl daemon-reload
sudo systemctl restart docker.service
```

</details>

<details>
<summary>Containerd</summary>

>Create the file `/etc/systemd/system/containerd.service.d/http-proxy.conf` with the following content

```shell
mkdir -p /etc/systemd/system/containerd.service.d

cat <<EOF | sudo tee /etc/systemd/system/containerd.service.d/http-proxy.conf
[Service]
Environment="HTTPS_PROXY=http://127.0.0.1:3128/"
EOF

sudo systemctl daemon-reload
sudo systemctl restart containerd.service
```

</details>

## Run

Run `make up` to start the Registry Proxy

## Environment variables

| Name                  |     Description               | Default value
|:--                    |:--                            |:--
| COMPOSE_PROJECT_NAME  | Name of the Docker Compose project | `registry-proxy`
| BUILDKIT_PROGRESS     | Sets the type of the [BuildKit progress output](https://docs.docker.com/build/building/variables/#buildkit_progress) | `auto`
| DEBIAN_VERSION        | Version of The [Debian Image](https://hub.docker.com/_/debian) to use for building | `13.6-slim`
| DEBIAN_DIGEST        | Digest of The [Debian Image Tag](https://hub.docker.com/_/debian/tags) to use for building | `sha256:9bb8a3626890e084ab54e888fdd7c4b6d2f119071cd4c5dc5fecb4d73062aa5f`
| SQUID_VERSION         | [Squid Release version](https://github.com/squid-cache/squid/releases) used for building | `SQUID_7_6`
| SQUID_ARCHIVE_DIGEST         | Digest of the [Squid Release](https://github.com/squid-cache/squid/releases) archive | `sha256:852178fdc37c5b0786a934fc990c7d2fffc82acf19b2284be209b96431d25992`
| SQUID_SIGNATURE_DIGEST         | Digest of the [Squid Release](https://github.com/squid-cache/squid/releases) archive signature | `sha256:3e3e929270eee0e45cbebe9d253353b991a25468de9b26126a2f6d70efd2193c`
| IMAGE_REPOSITORY      | Name of the Docker image built | `registry-proxy`
| IMAGE_TAG             | Tag of the Docker image built, defaults to the `SQUID_VERSION` with a string substitution of `_` with `.` ( eg : `7_6` to `7.6` ) | `7.6`
| TLS_CA_PEM   | Path to the self-signed CA cert and key in PEM format | null
| RESTART_POLICY        | Defines the [restart policy](https://docs.docker.com/reference/compose-file/services/#restart) of the registry proxy container | `unless-stopped`

[extra environment file]: ./make/base/docs/env.md#extra-environment-files
