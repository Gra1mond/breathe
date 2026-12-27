# Навыки агентов Breathe

Для игровой задачи открой локальный [router](../.agents/skills/router/SKILL.md), затем этот указатель и только подходящие `SKILL.md`. Второй навык нужен только для отдельной части задачи.

| Задача | Первый навык | Когда добавить второй |
|---|---|---|
| Игровой дизайн и дизайн-документы | [game-docs](../.agents/skills/game-docs/SKILL.md) | [writing-for-agents](../.agents/skills/writing-for-agents/SKILL.md), если меняешь и инструкции агентам. |
| Инструкции и указатели для агентов | [writing-for-agents](../.agents/skills/writing-for-agents/SKILL.md) | [game-docs](../.agents/skills/game-docs/SKILL.md), если меняешь и согласованный дизайн. |
| Референс / модель / спрайт | [create-game-assets](../.agents/skills/create-game-assets/SKILL.md) | [game-visuals](../.agents/skills/game-visuals/SKILL.md), если меняется и внешний вид сцены вокруг ассета. |
| Свет / материалы / туман | [game-visuals](../.agents/skills/game-visuals/SKILL.md) | [godot-3d-essentials](../.agents/skills/godot-3d-essentials/SKILL.md) для реализации в Godot. |
| Шейдер | [godot-shaders](../.agents/skills/godot-shaders/SKILL.md) | [shader-programming](../.agents/skills/shader-programming/SKILL.md) для математики эффекта. |
| Планировка крыши, силуэты и читаемость прохода | [level-design](../.agents/skills/level-design/SKILL.md) | [game-visuals](../.agents/skills/game-visuals/SKILL.md), если проход нужно обозначить светом или цветом. |
| Вид от первого лица и управление | [camera-systems](../.agents/skills/camera-systems/SKILL.md) | [input-systems](../.agents/skills/input-systems/SKILL.md) для ввода; начинай с него, если камера не меняется. |
| Интерфейс и движение | [game-ui-ux](../.agents/skills/game-ui-ux/SKILL.md) | [godot-ui-control](../.agents/skills/godot-ui-control/SKILL.md) для виджетов Godot. Для ритма и читаемости: [emil-design-eng](../.agents/skills/emil-design-eng/SKILL.md), [animate](../.agents/skills/animate/SKILL.md) для одного перехода или [choreograph](../.agents/skills/choreograph/SKILL.md) для нескольких. Применяй принципы, не веб-технологии. |
| Сцены и персонаж | [godot-nodes-scenes](../.agents/skills/godot-nodes-scenes/SKILL.md) | [godot-3d-essentials](../.agents/skills/godot-3d-essentials/SKILL.md) для сборки 3D-сцены или [godot-animation](../.agents/skills/godot-animation/SKILL.md) для анимации. |
| Физика и лучи | [godot-physics](../.agents/skills/godot-physics/SKILL.md) | — |
| GDScript | [godot-gdscript](../.agents/skills/godot-gdscript/SKILL.md) | — |
| Игровой звук | [godot-audio](../.agents/skills/godot-audio/SKILL.md) | [audio-design](../.agents/skills/audio-design/SKILL.md) для микса. |
| FPS и статтер | [performance-optimization](../.agents/skills/performance-optimization/SKILL.md) | — |
| Исправление ошибки | [diagnosing-bugs](../.agents/skills/diagnosing-bugs/SKILL.md) | — |
| Ревью изменений | [code-review](../.agents/skills/code-review/SKILL.md) | — |
| Доказательство механики | [tdd](../.agents/skills/tdd/SKILL.md) | [godot-gdscript-headless-testing](../.agents/skills/godot-gdscript-headless-testing/SKILL.md) для проверок Godot. |
| Туман, фасады, отражения | [godot-shaders](../.agents/skills/godot-shaders/SKILL.md) | [game-loop](../.agents/skills/game-loop/SKILL.md) и [проверка освещения](rendering.md) |
| Экспорт игры | [godot-export](../.agents/skills/godot-export/SKILL.md) | — |
| Передача незавершённой задачи по запросу | [handoff](../.agents/skills/handoff/SKILL.md) | Постоянная карта проекта — [CONTEXT.md](../CONTEXT.md). |

Пример: павильон и свет в окнах → `router` → `create-game-assets` для модели → `game-visuals` + `godot-3d-essentials` для света. Для обновления дизайна и инструкций агентам — `game-docs` + `writing-for-agents`.

[Полная таблица маршрутов](../.agents/skills/router/references/routing-table.md) · [Источники и версии навыков](../.agents/sources.md)
