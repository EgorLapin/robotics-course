# ПР01 — Окружение и первый граф вычислений

Самостоятельная папка для оценки ПР01. Код здесь не пишется: оцениваются
наблюдения за графом (ноды, топики, типы, частоты) и воспроизведение отказа
области discovery DDS.

- `CHECKPOINT` — коммиты сдачи (реализация / evidence) и зелёный прогон CI.
- `verify.sh` — быстрая проверка свидетельств и ROS CLI: `./verify.sh`.
- `evidence -> ../evidence` — симлинк; отчёт и замеры в `evidence/pr01/`
  (`report.json`, `environment.json`, `doctor.txt`, `graph.md`, `pose-broken.txt`,
  `pose-fixed.txt`).

## Что проверяется (claims из report.json)

| claim | где доказано |
|---|---|
| public_tests_passed | `evidence/pr01/report.json → tests[]`, `python3 -m json.tool evidence/pr01/environment.json` |
| defect_reproduced | `pose-broken.txt`: домен 17 — только `/teleop_turtle`, `echo /turtle1/pose` по таймауту (exit 124) |
| defect_fixed | возврат в домен 16 — `echo` получает позу (exit 0), стрелки двигают черепаху |

Дефект: `ROS_DOMAIN_ID` читается процессом при старте. Teleop, перезапущенный с
`ROS_DOMAIN_ID=17`, оказался в другой области discovery, чем turtlesim в домене 16:
имена топиков совпадают, но издателя в домене 17 нет — подписчик не находит топик.

## Ручная проверка (нужен GUI turtlesim, WSLg)

```bash
source /opt/ros/jazzy/setup.bash && export ROS_DOMAIN_ID=16
ros2 run turtlesim turtlesim_node            # терминал A
ros2 run turtlesim turtle_teleop_key         # терминал B (стрелки, фокус здесь)
# терминал C:
ros2 node list --no-daemon --spin-time 5
ros2 topic list -t
ros2 node info /turtlesim
ros2 topic echo /turtle1/pose --once
ros2 topic hz /turtle1/pose                  # ~62,5 Гц
# разрыв и восстановление:
export ROS_DOMAIN_ID=17; ros2 node list --no-daemon --spin-time 5   # только /teleop_turtle
export ROS_DOMAIN_ID=16; timeout 5s ros2 topic echo /turtle1/pose --once   # exit 0
```

## Проверка контракта сдачи (checker курса)

Checker сравнивает diff от `report.json → commit` до HEAD, поэтому его запускают на
evidence-коммите, а не на HEAD (`AGENTS.md`/`README` более поздних коммитов иначе
попадают в «неожиданные пути»):

```bash
cd "$(git rev-parse --show-toplevel)"
ev=$(sed -n 's/^evidence=//p' pr01/CHECKPOINT)
git worktree add --detach /tmp/pr01-check "$ev"
python3 .course-kit/v1/tools/check_practice.py PR01 --submission /tmp/pr01-check
git worktree remove --force /tmp/pr01-check
```

## Изоляция

В папке нет ROS-пакетов, она не влияет на сборку других ПР. Изменения в папку после
сдачи не вносятся.
