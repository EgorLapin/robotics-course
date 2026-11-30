# Robotics course workspace (ROS 2)

Учебный workspace курса «Робототехника · ROS 2» (НГУ, https://ros.lms.ci.nsu.ru).

## Структура

Каждая сданная практическая работа — в своей папке `prNN/`, полностью изолированно:
снимок кода ровно с коммита реализации этой ПР, собственный colcon-workspace,
README с планом оценки, `CHECKPOINT` (SHA коммитов сдачи и зелёного CI-прогона) и
симлинк `evidence -> ../evidence`. Оценивать ПР нужно внутри её папки:

| папка | тема | как проверить |
|---|---|---|
| [`pr01/`](pr01/README.md) | окружение и первый граф вычислений | `cd pr01 && ./verify.sh` |
| [`pr02/`](pr02/README.md) | пакет `turtle_bringup` и launch | `cd pr02 && ./verify.sh` |
| [`pr03/`](pr03/README.md) | нода `patrol` (подписка/публикация) | `cd pr03 && ./verify.sh` |
| [`pr04/`](pr04/README.md) | параметры `patrol`, живой таймер | `cd pr04 && ./verify.sh` |
| [`pr05/`](pr05/README.md) | QoS датчика, namespace, MCAP bag | `cd pr05 && ./verify.sh` |
| [`pr06/`](pr06/README.md) | модель xacro/URDF, tf2, QoS кадров | `cd pr06 && ./verify.sh` |

Папки `prNN/` заморожены на коммитах сдачи и не меняются после неё — поэтому
состояние одной ПР не влияет на оценку другой. Контракт сдачи (checker курса) для
каждой ПР проверяется на её evidence-коммите; готовая команда с worktree — в README
каждой папки.

- `src/` — живой интеграционный workspace (состояние после ПР06); здесь идёт
  разработка новых ПР (ПР07+). Из корня обычный `colcon build --symlink-install`
  собирает только `src/`: в `prNN/` лежат `COLCON_IGNORE`.
- `evidence/prNN/` — отчёты `report.json` и свидетельства всех ПР (общий каталог:
  так требует `check_practice.py`, который ищет `evidence/<prnn>/report.json`).
- `AI_USAGE.md` — декларация об использовании ИИ, обязателен для каждой ПР.
- `.github/workflows/ci.yml` — CI: интеграционная сборка корня + матрица `pr01…pr06`
  (побайтовое равенство снимка, изолированная сборка папки, checker на evidence-коммите).

## Связка

- ОС: Ubuntu 24.04 LTS (WSL2, дистрибуция `Ubuntu`)
- ROS 2: Jazzy (`/opt/ros/jazzy`)
- Gazebo: Harmonic (`ros-jazzy-ros-gz`)
- CI: GitHub Actions, контейнер `osrf/ros:jazzy-desktop-full`

## Общие команды

Сборка живого workspace:

```bash
source /opt/ros/jazzy/setup.bash
colcon build --symlink-install     # собирает src/ (prNN/ помечены COLCON_IGNORE)
source install/setup.bash
colcon test --event-handlers console_direct+
colcon test-result --verbose
export ROS_DOMAIN_ID=16            # домен курса; 17 — для опытов с разрывом discovery
```

Скачивание course-kit (в `.course-kit/`, в git не попадает; ревизия v1-w10,
sha256 `3b11d37c…`, immutable URL из `GET /api/course-kit`):

```bash
mkdir -p .course-kit
curl -fLO https://ros.lms.ci.nsu.ru/downloads/robotics-course-kit-v1-w10-3b11d37c4d46.tar.gz
curl -fLO https://ros.lms.ci.nsu.ru/downloads/robotics-course-kit-v1-w10-3b11d37c4d46.tar.gz.sha256.txt
sha256sum -c robotics-course-kit-v1-w10-3b11d37c4d46.tar.gz.sha256.txt
tar -xzf robotics-course-kit-v1-w10-3b11d37c4d46.tar.gz -C .course-kit
python3 .course-kit/v1/tools/check_practice.py PR06 --submission .   # номер проверяемой ПР
```

Порядок сдачи новых ПР (ПР07+): реализация в `src/` → коммит реализации (туда же —
папка `prNN/` со снимком) → отдельным коммитом `evidence/prNN/` + `AI_USAGE.md` →
зелёный CI на evidence-коммите. Подробности — `AGENTS.md`.

## Быстрые запуски по ПР

Живой workspace (`src/`) позволяет повторить любую демонстрацию из корня:

```bash
source install/setup.bash && export ROS_DOMAIN_ID=16
ros2 launch turtle_bringup sim.launch.py                # ПР02: симулятор
ros2 run patrol patrol --ros-args -r cmd_vel:=/turtle1/cmd_vel   # ПР03/ПР04
ros2 launch course_bringup patrol.launch.py namespace:=robot_a subscriber_reliability:=best_effort  # ПР05
ros2 launch course_description description.launch.py    # ПР06: модель + tf2
```

Свидетельства: `evidence/pr05/qos-before.txt` (топик виден, 0 сообщений),
`qos-after.txt` (живой поток + `ros2 bag info`: 1 топик, 3141 сообщение),
`bag-metadata.yaml` (копия metadata.yaml bag-а), `tests.txt`.

## Порядок запуска (ПР06: модель Ackermann, tf2 и QoS преобразований)

`course_description` — описание робота из course-kit SDF (только размеры, без
плагинов Gazebo): `urdf/vehicle.urdf.xacro` с xacro-параметрами корпуса, колеи и
колеса (REP-103: x вперёд, y влево, z вверх; колёса крутятся вокруг +y).

```bash
# развернуть Xacro и проверить структуру
xacro src/course_description/urdf/vehicle.urdf.xacro > /tmp/vehicle.urdf
check_urdf /tmp/vehicle.urdf

# дерево tf2: фиксированные звенья камеры/лидара/IMU публикуются сразу
ros2 launch course_description description.launch.py            # + rviz:=true для RViz
ros2 run tf2_ros tf2_echo base_link lidar_link
ros2 run tf2_tools view_frames

# QoS преобразований: /tf_static = RELIABLE + TRANSIENT_LOCAL (поздний
# подписчик получает кадры), volatile-подписчик не получает ничего
ros2 topic info /tf_static --verbose
timeout 4 ros2 topic echo /tf_static --once --qos-durability transient_local --qos-reliability reliable
timeout 4 ros2 topic echo /tf_static --once --qos-durability volatile --qos-reliability reliable   # exit 124
```

Свидетельства: `evidence/pr06/frames.md` (владельцы преобразований),
`model-check.txt` (xacro + check_urdf + тесты), `tf-qos.txt` (профиль /tf_static
и позднее чтение), `report.json`.

## Структура

- `src/` — ROS-пакеты (`package.xml`, `CMakeLists.txt` / `setup.py`)
- `evidence/prNN/` — отчёты и свидетельства (сдача двумя коммитами: реализация, затем evidence — см. runbook курса)
- `AI_USAGE.md` — декларация об использовании ИИ, обязателен для каждой ПР
- `.github/workflows/ci.yml` — CI курса
