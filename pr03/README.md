# ПР03 — Нода `patrol`: подписка на позу и публикация команд

Самостоятельный colcon-workspace: `src/patrol` (нода) + `src/turtle_bringup`
(нужен для запуска симулятора). Оценка — только внутри этой папки.

- `CHECKPOINT` — реализация `39ae0c8d` / evidence `680a9763` / зелёный CI.
- `verify.sh` — сборка + тесты снимка (`--base-paths src` из-за `COLCON_IGNORE`).
- `evidence -> ../evidence` — `evidence/pr03/` (`report.json`, `raw-broken.txt`, `raw-hz.txt`, …).

## Что проверяется (claims)

| claim | где доказано |
|---|---|
| public_tests_passed | `./verify.sh`: `colcon test` — 11 тестов, 0 errors, 0 failures (2 skip); чистые тесты `decide_command`: 7 passed, 1 skipped |
| defect_reproduced | `raw-broken.txt`: без remap `/cmd_vel` — pub 1 / sub 0, `/turtle1/cmd_vel` — pub 0 / sub 1, поза не меняется при работающем 10 Гц издателе |
| defect_fixed | `ros2 run patrol patrol --ros-args -r cmd_vel:=/turtle1/cmd_vel` — pub+sub, черепаха идёт по кругу; `hz` 10,14–10,54 Гц |

Дефект: нода публикует относительное `cmd_vel` → `/cmd_vel`; подписчик turtlesim —
на `/turtle1/cmd_vel`. Тип одинаковый, имена разные — соединения нет.

## Ручная проверка

```bash
./verify.sh && source install/setup.bash && export ROS_DOMAIN_ID=16
ros2 launch turtle_bringup sim.launch.py                       # терминал A
ros2 run patrol patrol                                         # терминал B: без remap — стоит
# терминал C: ros2 topic info /cmd_vel --verbose && ros2 topic info /turtle1/cmd_vel --verbose
ros2 run patrol patrol --ros-args -r cmd_vel:=/turtle1/cmd_vel # правильно — круг
# терминал C: ros2 topic hz /turtle1/cmd_vel                   # ~10 Гц
python3 -m pytest src/patrol/test                              # чистая логика decide_command
```

## Проверка контракта сдачи (checker курса)

```bash
cd "$(git rev-parse --show-toplevel)"
ev=$(sed -n 's/^evidence=//p' pr03/CHECKPOINT)
git worktree add --detach /tmp/pr03-check "$ev"
python3 .course-kit/v1/tools/check_practice.py PR03 --submission /tmp/pr03-check
git worktree remove --force /tmp/pr03-check
```

## Изоляция

`src/patrol` здесь — состояние ПР03 (без параметризации ПР04). Изменения более
поздних ПР в эту папку не заносятся: иначе оценка ПР03 опиралась бы на чужой код.
