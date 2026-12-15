#!/usr/bin/env bash
# Usage: ./test.sh <os> <target> <hostname>
# ./test.sh ubuntu server hetzner-cloud
export LC_ALL="C.UTF-8"
dir=$(dirname -- "$( readlink -f -- "$0"; )";)
repo_dir=$(dirname -- "${dir}")
operating_systems=("ubuntu" "debian" "unifi" "alpine" "fedora")
# If AMD64, also test Arch Linux
[[ $(arch) == "x86_64" ]] && operating_systems+=("archlinux")

# If argument provided, test single OS
if [[ -n "$1" ]]
then
  if printf '%s\0' "${operating_systems[@]}" | grep -q -F -x -z -- "$1"
  then
    operating_systems=("$1")
  else
    printf "Operating system not available on %s: %s\n" "$(arch)" "$1"
    exit 3
  fi
fi

targets=("server" "workstation")
if [[ -n "$2" ]]
then
  if [[ "$2" == "server" || "$2" == "workstation" ]]
  then
    printf '%s\0' "${targets[@]}" | grep -q -F -x -z -- "$2" && targets=("$2")
  else
    printf "Invalid target: %s\n" "$2"
    exit 3
  fi
fi

echo "Operating systems that will be tested: ${operating_systems[*]}"
echo "Targets that will be tested: ${targets[*]}"

retry() {
  local attempt=1
  until "$@"
  do
    if (( attempt >= 3 ))
    then
      return 1
    fi
    attempt=$((attempt + 1))
    echo "retrying ($attempt/3): $*" >&2
    sleep 10
  done
}

for os in "${operating_systems[@]}"
do
  echo "Testing: ${os}"
  set -ex
  retry docker build -q -t ansible-${os}-test -f ${dir}/Dockerfile --target ${os}-test ${repo_dir} || {
    printf "Error occurred on operating system: %s\n" "${os}"
    exit 1
  }
  mkdir -p /tmp/ansible
  echo "" > ${dir}/.ansible.log
  for target in "${targets[@]}"
  do
    # Skip specific combinations
    if [[ "${os}" == "unifi" && "${target}" == "workstation" ]]
    then
      echo "Skipping unifi+workstation"
    elif [[ "${os}" == "fedora" && "${target}" == "server" ]]
    then
      echo "Skipping fedora+server"
    else
      echo "Testing: ${target}"
      if [[ "${os}" == "unifi" ]]
      then
        docker run -it -e ANSIBLE_INJECT_FACT_VARS=True --hostname=spencer-router --rm -v /tmp/.ansible:/root/.ansible --privileged ansible-${os}-test ${target}
      elif [[ "${os}" == "ubuntu" ]]
      then
        docker run -it -e ANSIBLE_INJECT_FACT_VARS=True --hostname="cloud" --rm -v "${dir}/.ansible.log:/ansible.log" -v /tmp/.ansible:/root/.ansible --privileged ansible-${os}-test ${target}
      elif [[ "${os}" == "fedora" ]]
      then
        docker run -it -e ANSIBLE_INJECT_FACT_VARS=True --hostname="gravity" --rm -v "${dir}/.ansible.log:/ansible.log" -v /tmp/.ansible:/root/.ansible --privileged ansible-${os}-test ${target}
      else
        docker run -it -e ANSIBLE_INJECT_FACT_VARS=True --hostname="server" --rm -v "${dir}/.ansible.log:/ansible.log" -v /tmp/.ansible:/root/.ansible --privileged ansible-${os}-test ${target}
      fi
    fi
  done
done
