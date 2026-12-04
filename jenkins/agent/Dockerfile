FROM jenkins/inbound-agent:latest

USER root

# Інструменти для збірки RPM та DEB безпосередньо на агенті
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        cpio \
        curl \
        debhelper \
        devscripts \
        dpkg-dev \
        fakeroot \
        git \
        rpm \
        rpm2cpio \
        shellcheck \
    && rm -rf /var/lib/apt/lists/*

USER jenkins
