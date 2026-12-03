#!/bin/bash
# LICENSE UPL 1.0
#
# Copyright (c) 1982-2026 Oracle and/or its affiliates. All rights reserved.
#
# Since: December, 2016
# Author: gerald.venzl@oracle.com
# Description: Sets up the unix environment for DB installation.
# 
# DO NOT ALTER OR REMOVE COPYRIGHT NOTICES OR THIS HEADER.

set -e
# 

## Use OCI yum repos on OCI instead of public yum
# Remove any variable file inherited from the base image. DNF loads variable
# files after environment variables, so an empty file would override DNF_VAR_.
rm -f /etc/yum/vars/ociregion /etc/dnf/vars/ociregion
region="${OCI_REGION:-}"
export DNF_VAR_ociregion="${region:+-$region}"
if [ -n "$region" ]; then
    export no_proxy="${no_proxy:+$no_proxy,}yum-${region}.oracle.com"
    echo "no_proxy: $no_proxy"
fi

# Setup filesystem and oracle user
# Adjust file permissions, go to /opt/oracle as user 'oracle' to proceed with Oracle installation
# ------------------------------------------------------------
mkdir -p "$ORACLE_BASE"/scripts/setup && \
mkdir "$ORACLE_BASE"/scripts/startup && \
mkdir -p "$ORACLE_BASE"/scripts/extensions/setup && \
mkdir "$ORACLE_BASE"/scripts/extensions/startup && \
ln -s "$ORACLE_BASE"/scripts /docker-entrypoint-initdb.d && \
mkdir -p "$ORACLE_BASE"/oradata /home/oracle && \
mkdir -p "$ORACLE_HOME" && \
chmod ug+x "$ORACLE_BASE"/*.sh && \
dnf update -y && \
dnf install -y oraclelinux-developer-release-el8 && \
dnf -y install oracle-ai-database-preinstall-26ai openssl hostname file expect && \
rm -rf /var/cache/yum && \
ln -s "$ORACLE_BASE"/"$PWD_FILE" /home/oracle/ && \
echo oracle:oracle | chpasswd && \
chown -R oracle:dba "$ORACLE_BASE" && \
if [ "${ORACLE_SID}" = "FREE" ]; then
    sed -ie 's/^root:\*/root:/' /etc/shadow
fi

setup_status=$?
if [ "$setup_status" -ne 0 ]; then
    echo "ERROR: Linux environment setup failed." >&2
    exit "$setup_status"
fi
