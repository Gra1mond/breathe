# Модели города

Автомобиль адаптирован из предоставленной пользователем модели. Интерьеры и шейдеры созданы в проекте. Три дома за ларьком и соседний дом у мостика используют `game/models/house.glb`. Остальные ближние дома собираются в `game/world/nearby_houses.gd` из повторяющихся деталей MultiMesh. Для бака используется `water_tower.glb`. Дальние кварталы собираются в `world.gd` с фиксированным зерном 4182. Их окна и кирпич рисует `facade.gdshader`.

## Цветочные ящики

Пользовательская модель «green plant 3d model.glb» сохранена без изменений как `game/models/flower_box.glb`. При импорте Godot извлекает текстуру рядом с GLB. В Git храним оба файла и их параметры импорта. Скрипт `game/world/flower_boxes.gd` добавляет цветы отдельной поверхностью к копии меша и размещает ящики через MultiMesh. Опорная точка модели находится в центре дна.

## Купе

В отдельной сессии Baku открой копию пользовательского файла `cartoon_car_model_ (1).blend`, затем запусти `ba --session <имя> script tools/baku/coupe.js --root .`. Скрипт соединяет кузов и четыре колеса, уменьшает число треугольников до 7 230 и экспортирует `game/models/city_coupe.glb`. Внешняя студийная HDR-карта для игры не требуется. Старый `cartoon_car.glb` остаётся в исходном наборе и в движении не участвует.

## Водонапорная башня

В отдельной пустой сессии Baku 0.7.5 выполни из корня проекта следующую команду. Скрипт очищает объекты этой сессии и перезаписывает `game/models/water_tower.glb`.

```sh
ba --session breathe-tank script tools/baku/water_tower.js --root .
```

Общие функции геометрии находятся в `tools/baku/rooftop.js`. Проверь опоры, лестницу и обручи на фоне неба. Для остальных моделей см. [сборку](../README.md).

## Импорт

Запусти `godot --headless --path . --import` в чистой копии. Сохрани рядом с GLB файл `.glb.import`. Проверь [сцену днём и ночью](rendering.md). Для запуска игры достаточно экспортированных GLB.

## Реквизит магазина

[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Файлы без изменений, масштаб и положение заданы в сцене.

- [Cardboard Box – PSX Style](https://sketchfab.com/3d-models/cardboard-box-psx-style-e8e936db3531424ca27da68ae43385f8) — Claudjr96 (https://sketchfab.com/Claudjr96), `cardboard.glb`.
- [PS1 Fire Extinguisher – Low Poly 3D Model](https://sketchfab.com/3d-models/ps1-fire-extinguisher-low-poly-3d-model-600875e605494dcc8b8d5082912b3505) — Claudjr96 (https://sketchfab.com/Claudjr96), `extinguisher.glb`.
- [Wooden Box Low Poly Model](https://sketchfab.com/3d-models/wooden-box-low-poly-model-10416ceb5eb84c1e88d7eb336eae25f3) — Andrey.V (https://sketchfab.com/Andrey.V), `wooden.glb`.
