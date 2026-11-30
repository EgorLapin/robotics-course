# ПР04 — Параметры `patrol`: декларирование, валидация, живой таймер

Самостоятельный colcon-workspace: `src/patrol` (параметризованная версия) +
`src/turtle_bringup`. Оценка — только внутри папки.

- `CHECKPOINT` — реализация `f99a1147` / evidence `b28e37c2` / зелёный CI.
- `verify.sh` — сборка + тесты (`--base-paths src` из-за `COLCON_IGNORE`).
- `evidence -> ../evidence` — `evidence/pr04/` (`report.json`, `raw-fixed.txt`, `raw-broken.txt`).

## Что проверяется (claims)

| claim | где доказано |
|---|---|
| public_tests_passed | `./verify.sh`: `colcon test` — 29 тестов, 0 errors, 0 failures (2 skip); `pytest src/patrol/test` — 25 passed, 1 skipped |
| defect_reproduced | `raw-broken.txt`: с отключённой валидацией `param set publish_hz 0.0` → `ZeroDivisionError` в колбэке, процесс patrol мёртв (`pgrep` пуст) |
| defect_fixed | `raw-fixed.txt`: `param set publish_hz 0.0` → `rejected: out of range [1.0, 30.0]`, `param get` = 10.0, узел жив; `set 5.0` → поток ровно +5 сообщ/с, лог `timer recreated 0.1000 -> 0.2000` |

Дефект: без проверки `0.0` проходит валидацию и попадает в `timer_period`
(`1.0 / 0.0`) — необработанное исключение в колбэке параметров роняет весь узел.
Исправление — `on_set_parameters` отклоняет значение и сохраняет активное состояние.

## Ручная проверка

```bash
./verify.sh && source install/setup.bash && export ROS_DOMAIN_ID=16
ros2 launch turtle_bringup sim.launch.py                                        # терминал A
ros2 run patrol patrol --ros-args -r cmd_vel:=/turtle1/cmd_vel                   # терминал B
# терминал C:
ros2 param list /patrol
ros2 param get /patrol publish_hz          # Double 10.0
ros2 param set /patrol publish_hz 0.0      # rejected: out of range [1.0, 30.0] — узел жив
ros2 param set /patrol publish_hz -3.0     # rejected
ros2 param set /patrol publish_hz 5.0      # принято; hz /turtle1/cmd_vel ≈ 5
ros2 topic hz /turtle1/cmd_vel
python3 -m pytest src/patrol/test          # валидация 0/-3/NaN/inf + живой узел + команда
```

## Проверка контракта сдачи (checker курса)

```bash
cd "$(git rev-parse --show-toplevel)"
ev=$(sed -n 's/^evidence=//p' pr04/CHECKPOINT)
git worktree add --detach /tmp/pr04-check "$ev"
python3 .course-kit/v1/tools/check_practice.py PR04 --submission /tmp/pr04-check
git worktree remove --force /tmp/pr04-check
```

## Изоляция

`src/patrol` = состояние ПР04 (параметризация поверх ПР03, без QoS-узлов ПР05).
Папка заморожена на коммите реализации.
