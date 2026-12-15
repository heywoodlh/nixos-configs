# Ubuntu target
FROM docker.io/heywoodlh/systemd:ubuntu AS ubuntu-test

COPY ansible/server/files/scripts/install-ansible.sh /install-ansible.sh
RUN /install-ansible.sh \
    && mkdir -p /etc/ansible \
    && printf "[defaults]\nlog_path: /ansible.log\n" > /etc/ansible/ansible.cfg

COPY . /nixos-configs
RUN chmod -R a+rX /nixos-configs

ENV ANSIBLE_REMOTE_TMP="/tmp/ansible"

ENTRYPOINT [ "/docker-entrypoint.sh", "/bin/bash", "/nixos-configs/ansible/entrypoint.sh" ]

# Debian target
FROM docker.io/heywoodlh/systemd:debian-trixie AS debian-test

COPY ansible/server/files/scripts/install-ansible.sh /install-ansible.sh
RUN /install-ansible.sh \
    && mkdir -p /etc/ansible \
    && printf "[defaults]\nlog_path: /ansible.log\n" > /etc/ansible/ansible.cfg

COPY . /nixos-configs
RUN chmod -R a+rX /nixos-configs

ENV ANSIBLE_REMOTE_TMP="/tmp/ansible"

ENTRYPOINT [ "/docker-entrypoint.sh", "/bin/bash", "/nixos-configs/ansible/entrypoint.sh" ]

# "Unifi" target
FROM docker.io/heywoodlh/systemd:debian-trixie AS unifi-test

COPY ansible/server/files/scripts/install-ansible.sh /install-ansible.sh
RUN /install-ansible.sh \
    && mkdir -p /etc/ansible \
    && printf "[defaults]\nlog_path: /ansible.log\n" > /etc/ansible/ansible.cfg

COPY . /nixos-configs
RUN chmod -R a+rX /nixos-configs

# Configure things we need to emulate that are provided in UDM
RUN apt update \
    && apt install -y openssh-server syslog-ng \
    && rm -rf /var/lib/apt/lists/* \
    && touch /usr/bin/ubios-udapi-server \
    && printf 'test-secret-key' > /root/duo.key \
    && printf 'test-integration-key' > /root/duo-integration.key \
    && printf 'api.example.invalid' > /root/duo-api-host \
    && chmod 0600 /root/duo.key /root/duo-integration.key /root/duo-api-host

COPY ansible/server/files/etc/syslog-ng/docker.conf /etc/syslog-ng/conf.d/docker.conf

ENV ANSIBLE_REMOTE_TMP="/tmp/ansible"

ENTRYPOINT [ "/docker-entrypoint.sh", "/bin/bash", "/nixos-configs/ansible/entrypoint.sh" ]

# Arch Linux target
FROM docker.io/heywoodlh/systemd:archlinux AS archlinux-test

COPY ansible/server/files/scripts/install-ansible.sh /install-ansible.sh
RUN pacman -Syu --noconfirm --needed python bash grep && /install-ansible.sh \
    && mkdir -p /etc/ansible \
    && printf "[defaults]\nlog_path: /ansible.log\n" > /etc/ansible/ansible.cfg

COPY . /nixos-configs
RUN chmod -R a+rX /nixos-configs

ENV ANSIBLE_REMOTE_TMP="/tmp/ansible"

ENTRYPOINT [ "/docker-entrypoint.sh", "/bin/bash", "/nixos-configs/ansible/entrypoint.sh" ]

# Alpine target
FROM docker.io/heywoodlh/openrc AS alpine-test

COPY ansible/server/files/scripts/install-ansible.sh /install-ansible.sh
RUN apk --no-cache add bash grep pipx python3 py3-pip git curl \
    && /install-ansible.sh \
    && mkdir -p /etc/ansible \
    && printf "[defaults]\nlog_path: /ansible.log\n" > /etc/ansible/ansible.cfg

COPY . /nixos-configs
RUN chmod -R a+rX /nixos-configs

ENV ANSIBLE_REMOTE_TMP="/tmp/ansible"

ENTRYPOINT [ "/openrc.sh", "/bin/bash", "/nixos-configs/ansible/entrypoint.sh" ]

# Fedora target
FROM docker.io/heywoodlh/systemd:fedora AS fedora-test

COPY ansible/server/files/scripts/install-ansible.sh /install-ansible.sh
RUN dnf install -y bash grep python3 \
    && /install-ansible.sh \
    && mkdir -p /etc/ansible \
    && printf "[defaults]\nlog_path: /ansible.log\ninterpreter_python: /usr/bin/python3.13\n" > /etc/ansible/ansible.cfg

COPY . /nixos-configs
RUN chmod -R a+rX /nixos-configs

ENV ANSIBLE_REMOTE_TMP="/tmp/ansible"

ENTRYPOINT [ "/docker-entrypoint.sh", "/bin/bash", "/nixos-configs/ansible/entrypoint.sh" ]
