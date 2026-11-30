#!/bin/bash
# ПР01 — без пакетов: проверяем свидетельства и доступность ROS CLI.
set -eo pipefail
cd "$(dirname "$0")"
python3 -m json.tool evidence/pr01/environment.json > /dev/null \
  && echo 'environment.json: валидный JSON'
for f in doctor.txt graph.md pose-broken.txt pose-fixed.txt report.json; do
  test -s "evidence/pr01/$f" || { echo "нет свидетельства: evidence/pr01/$f"; exit 1; }
done
echo 'evidence/pr01: 5 файлов свидетельств на месте'
source /opt/ros/jazzy/setup.bash
ros2 doctor --report > /tmp/pr01-doctor.txt 2>&1 || true
head -5 /tmp/pr01-doctor.txt
echo 'OK: ПР01'
