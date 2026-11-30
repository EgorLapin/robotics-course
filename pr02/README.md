# ПР02 — Пакет `turtle_bringup` и launch-файл

Самостоятельный colcon-workspace этой ПР: `src/turtle_bringup` (ament_python) с
`launch/sim.launch.py`. Оценивается независимо от остальных папок репозитория.

- `CHECKPOINT` — коммиты сдачи (реализация `03510053` / evidence `2e397830`) и CI-прогон.
- `verify.sh` — сборка + тесты снимка: `./verify.sh`
  (внутри `colcon build/test --base-paths src`; флаг обязателен: в папке лежит
  `COLCON_IGNORE`, чтобы корневая сборка не подхватывала снимок).
- `evidence -> ../evidence` — отчёт и замеры в `evidence/pr02/`.

## Что проверяется (claims)

| claim | где доказано |
|---|---|
| public_tests_passed | `./verify.sh`; `colcon test`: 3 теста, 0 errors, 0 failures (1 skip — copyright) |
| defect_reproduced | `evidence/pr02/cli-raw.txt`: издатель в `/cmd_vel` — `Publisher count 1, Subscription count 0`, `Subscription count 1` у `/turtle1/cmd_vel`, поза не меняется |
| defect_fixed | то же сообщение в `/turtle1/cmd_vel`: pub+sub соединены, x 5.544 → 6.509 |

Дефект: совпадения типа `geometry_msgs/msg/Twist` недостаточно — DDS сопоставляет
издателя и подписчика по **полному имени топика**. Относительное `cmd_vel` в
namespace `/` даёт `/cmd_vel`, а подписчик turtlesim создан на `/turtle1/cmd_vel`.

## Ручная проверка

```bash
./verify.sh && source install/setup.bash && export ROS_DOMAIN_ID=16
ros2 launch turtle_bringup sim.launch.py        # терминал A: окно turtlesim (WSLg)
# терминал B — сбойное имя:
ros2 topic pub --rate 1 /cmd_vel geometry_msgs/msg/Twist '{linear: {x: 1.0}, angular: {z: 0.5}}'
ros2 topic info /cmd_vel --verbose              # pub 1 / sub 0 — черепаха стоит
# терминал B — правильное имя:
ros2 topic pub --once /turtle1/cmd_vel geometry_msgs/msg/Twist '{linear: {x: 1.0}, angular: {z: 0.5}}'
ros2 topic info /turtle1/cmd_vel --verbose      # pub 1 / sub 1 — движение
```

## Проверка контракта сдачи (checker курса)

```bash
cd "$(git rev-parse --show-toplevel)"
ev=$(sed -n 's/^evidence=//p' pr02/CHECKPOINT)
git worktree add --detach /tmp/pr02-check "$ev"
python3 .course-kit/v1/tools/check_practice.py PR02 --submission /tmp/pr02-check
git worktree remove --force /tmp/pr02-check
```
Манифест ПР02 требует `src/turtle_bringup/{package.xml,setup.py,launch/sim.launch.py}` —
эти пути есть и в корне снимка, и в самом снимке (`pr02/src/...`).

## Изоляция

`src/` содержит только `turtle_bringup`. Патчи и запуски других ПР на эту папку не
влияют; содержимое frozen на коммите реализации.
