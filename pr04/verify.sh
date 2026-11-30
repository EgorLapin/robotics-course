#!/bin/bash
# Сборка и тесты изолированного снимка ПР (здесь свой colcon-workspace).
# --base-paths src обязателен: в каталоге лежит COLCON_IGNORE, чтобы
# корневая сборка репозитория не подхватывала этот снимок.
set -eo pipefail
cd "$(dirname "$0")"
source /opt/ros/jazzy/setup.bash
colcon build --symlink-install --base-paths src
source install/setup.bash
colcon test --base-paths src --event-handlers console_direct+
colcon test-result --verbose
