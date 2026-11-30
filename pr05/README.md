# ПР05 — QoS датчика, namespace `robot_a`, запись и реплей MCAP

Самостоятельный colcon-workspace: `src/patrol` (ноды `pose_relay`,
`sensor_listener`), `src/course_bringup` (launch), `src/turtle_bringup` (симулятор),
`config/qos-overrides.yaml` (профиль для реплея). Оценка — только внутри папки.

- `CHECKPOINT` — реализация `2641635f` / evidence `82d5f1f0` / зелёный CI.
- `verify.sh` — сборка + тесты (`--base-paths src` из-за `COLCON_IGNORE`).
- `evidence -> ../evidence` — `evidence/pr05/` (`report.json`, `qos-before.txt`,
  `qos-after.txt`, `bag-metadata.yaml`, `tests.txt`). Сам bag в git не коммитится
  (`.gitignore`: `evidence/pr05/bag/`) — он перезаписывается командой ниже.

## Что проверяется (claims)

| claim | где доказано |
|---|---|
| public_tests_passed | `./verify.sh`: `colcon test` — 37 тестов, 0 errors, 0 failures (3 skip); pytest patrol — 30 passed, course_bringup — 2 passed |
| defect_reproduced | `qos-before.txt`: `/robot_a/sensor_pose` виден, у издателя `RELIABILITY: BEST_EFFORT`, reliable-подписчик — 0 сообщений за 25 с; в том же запуске best-effort читатель пишет bag (356 сообщений) — поток жив |
| defect_fixed | `qos-after.txt`: `subscriber_reliability:=best_effort` — живой поток, строк incompatible QoS — 0; `echo --qos-reliability best_effort` выдаёт Pose |
| replay_verified | `ros2 bag info`: 1 топик `/robot_a/sensor_pose`, 3141 сообщение; реплей с `config/qos-overrides.yaml`: reliable — тишина (124), best_effort — Pose |

Дефект: издатель `pose_relay` предлагает BEST_EFFORT, подписчик запрашивает RELIABLE.
Best-effort не может обслужить reliable-подписчика (нет повторных доставок) —
DDS-стыковка не состоится: топик виден в графе, данных нет. Запись/реплей MCAP
наследуют профиль, поэтому на реплее надёжный читатель тоже молчит.

## Ручная проверка

```bash
./verify.sh && source install/setup.bash && export ROS_DOMAIN_ID=16 ROS_LOCALHOST_ONLY=1

# дефект: reliable-подписчик молчит
ros2 launch course_bringup patrol.launch.py namespace:=robot_a subscriber_reliability:=reliable record:=false
timeout 3s ros2 topic echo /robot_a/sensor_pose --qos-reliability reliable --once   # exit 124

# исправление + запись (bag в /tmp, чтобы не трогать evidence)
ros2 launch course_bringup patrol.launch.py namespace:=robot_a subscriber_reliability:=best_effort \
    record:=true bag_dir:=/tmp/bag-pr05
timeout 20s ros2 topic echo /robot_a/sensor_pose --qos-reliability best_effort --once
ros2 bag info /tmp/bag-pr05

# реплей с наложением QoS (путь к профилю — из этой папки)
ros2 bag play /tmp/bag-pr05 --loop --qos-profile-overrides-path config/qos-overrides.yaml
timeout 5s ros2 topic echo /robot_a/sensor_pose --qos-reliability best_effort --once
```
Остановить launch — Ctrl+C (bag-рекодер завершается по SIGTERM и дописывает metadata).

## Проверка контракта сдачи (checker курса)

```bash
cd "$(git rev-parse --show-toplevel)"
ev=$(sed -n 's/^evidence=//p' pr05/CHECKPOINT)
git worktree add --detach /tmp/pr05-check "$ev"
python3 .course-kit/v1/tools/check_practice.py PR05 --submission /tmp/pr05-check
git worktree remove --force /tmp/pr05-check
```

## Изоляция

`src/patrol` здесь — состояние ПР05 (добавлены `pose_relay`, `sensor_listener`).
`config/qos-overrides.yaml` лежит и в корне репозитория (живая копия для разработки
ПР07+), и в этой папке (снимок сдачи) — required_path манифеста находится в обоих.
