#!/bin/bash
# Inside the dedicated MainDorExam distribution only. Foreground session anchors WSL.
set -euo pipefail
[[ "${WSL_DISTRO_NAME:-}" == MainDorExam && "$(id -u)" == 0 ]] || exit 1
cd /root/exam
export DOCKER_HOST=unix:///run/exam.sock
umask 077
if ! docker info >/dev/null 2>&1; then
 /usr/bin/dockerd --host="$DOCKER_HOST" --data-root=/var/lib/exam-docker --exec-root=/run/exam-engine --pidfile=/run/exam.pid --ip=127.0.0.1 --bip=172.29.230.1/24 --default-address-pool base=172.28.0.0/16,size=24 >/tmp/engine.log 2>&1 &
 for i in $(seq 1 30); do docker info >/dev/null 2>&1 && break; sleep 1; done
fi
[[ "$(docker info --format '{{.DockerRootDir}}')" == /var/lib/exam-docker ]]
supabase start -x studio,postgres-meta,edge-runtime,logflare,vector,supavisor,realtime,imgproxy >/root/exam-start.log 2>&1
docker ps --format '{{.Names}} {{.Status}}'
wait
