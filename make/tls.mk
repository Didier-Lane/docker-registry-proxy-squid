# Path where the TLS CA cert and key pem file is located
ifndef TLS_CA_PEM
$(error variable TLS_CA_PEM is undefined)
endif
