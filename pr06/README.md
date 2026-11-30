# ПР06 — Модель робота (xacro/URDF), дерево tf2 и QoS преобразований

Самостоятельный colcon-workspace: `src/course_description` — описание Ackermann-робота
из размеров course-kit SDF, REP-103. Папка не зависит от пакетов других ПР.

- `CHECKPOINT` — реализация `8539200e` / evidence `ea998f9c` / зелёный CI.
- `verify.sh` — сборка + тесты (`--base-paths src` из-за `COLCON_IGNORE`).
- `evidence -> ../evidence` — `evidence/pr06/` (`report.json`, `model-check.txt`,
  `frames.md`, `tf-qos.txt`, `defect-broken.txt`, `tests.txt`).

## Что проверяется (claims)

| claim | где доказано |
|---|---|
| public_tests_passed | `./verify.sh` — в изолированной папке (один пакет `course_description`) `colcon test`: 9 тестов, 0 errors, 0 failures (1 skip); на момент сдачи в общем workspace — 46 тестов, 0 errors, 0 failures (4 skip), см. `evidence/pr06/tests.txt`; `pytest src/course_description/test` — 8 passed, 1 skipped (родители = base_link, цепочка knuckle→wheel, размеры 1.05/0.52/0.22 и 0.12/0.07, физически допустимые инерции, `check_urdf` принимает) |
| defect_reproduced | `defect-broken.txt`: ветка `pr06-broken` (коммит `ef71b8f`), `parent="camera_link"` → `tf2_echo base_link lidar_link` = `[0.560 0.000 0.760]` (offset применён дважды), `test_fixed_sensors_parent_is_base_link` FAILED — при этом `check_urdf` дерево принимает |
| defect_fixed | `model-check.txt`, `frames.md`: `parent=base_link` → `tf2_echo` = `[0.280 0.000 0.380]`, camera/imu/lidar — дети `base_link`, тесты зелёные |

Дефект: фиксированный joint задаёт преобразование **потомка относительно родителя**.
Смена родителя на `camera_link` сохраняет локальный offset, но добавляет позу нового
родителя — лидар вдвое выше и дальше корпуса. URDF остаётся корректным
структурно, поэтому `check_urdf` ошибку не ловит: нужны тест ожидаемого parent и `tf2_echo`.

## Ручная проверка

```bash
./verify.sh && source install/setup.bash && export ROS_DOMAIN_ID=16 ROS_LOCALHOST_ONLY=1

xacro src/course_description/urdf/vehicle.urdf.xacro > /tmp/vehicle.urdf
check_urdf /tmp/vehicle.urdf

ros2 launch course_description description.launch.py            # + rviz:=true для RViz (WSLg)
ros2 run tf2_ros tf2_echo base_link lidar_link                  # [0.280 0.000 0.380]
ros2 run tf2_tools view_frames                                  # → frames.pdf

ros2 topic info /tf_static --verbose   # RELIABLE + TRANSIENT_LOCAL
timeout 4 ros2 topic echo /tf_static --once --qos-durability transient_local --qos-reliability reliable   # exit 0
timeout 4 ros2 topic echo /tf_static --once --qos-durability volatile       --qos-reliability reliable   # exit 124
python3 -m pytest src/course_description/test
```

## Проверка контракта сдачи (checker курса)

```bash
cd "$(git rev-parse --show-toplevel)"
ev=$(sed -n 's/^evidence=//p' pr06/CHECKPOINT)
git worktree add --detach /tmp/pr06-check "$ev"
python3 .course-kit/v1/tools/check_practice.py PR06 --submission /tmp/pr06-check
git worktree remove --force /tmp/pr06-check
```

## Изоляция

`src/` содержит только `course_description`. Ветка с воспроизведённым дефектом
(`pr06-broken`, `ef71b8f`) сохранена в истории git — вне папки, чтобы снимок
соответствовал сданной реализации.
