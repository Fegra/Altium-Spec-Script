# АЛГОРИТМ РАБОТЫ СКРИПТА (эталон)

Версия: 1.1, 2026-12-21
Эталон соответствует структуре главного файла `SpecForEskd.pas` (карта — в PROJECT_MAP.md §5).
Точка входа: `Procedure GenerateElementList;` (без параметров — видна в DXP → Run Script).
Вторая точка входа: `Procedure DeleteElementListTable;` (только удалить прежнюю таблицу).

---

## 0. Блок-схема

```
 DXP → Run Script → GenerateElementList
        │
        ▼
 [1] SchServer <> Nil? и GetCurrentSchDocument <> Nil? ──нет──► ShowError + Exit
        │
        ▼
 [2] ComputeGeometry: мм → милы, границы таблицы
        │
        ▼
 [3] FontManager.GetFontID: выбрать шрифт (GOST type A)
        │
        ▼
 [4] ProcessControl.PreProcess  (система отмены Ctrl+Z)
        │
        ▼
 [5] RemoveOldTable: найти и удалить таблицу прошлого запуска
        │
        ▼
 [6] CollectElements: итератор по eSchComponent
       для каждого: SpecForEskd → Value → Footprint → Designator
       если SpecForEskd пуст — ЗАПИСАТЬ выбранный вариант в компонент
       дубли обозначений (U1A/U1B) → одна запись
        │
        ▼
 [7] SortElements: сортировка вставками (буква → число: C2 < C10 < DA1)
        │
        ▼
 [8] DrawTable: линии ISch_Line (рамка + графы) + текст ISch_Label
        │
        ▼
 [9] ProcessControl.PostProcess
        │
        ▼
[10] GraphicallyInvalidate → SaveCurrentSheet → ShowInfo (отчёт)
```

## 1. Проверка окружения

- `If SchServer = Nil Then Exit;`
- `gDoc := SchServer.GetCurrentSchDocument;` — единственный подтверждённый способ
  получить текущий лист (именно `GetCurrentSchDocument`, НЕ `GetCurrentSheetDocument`,
  НЕ `SchDoc.CurrentSheet`).
- Если `Nil` — `ShowError('Нет активного документа...')` и выход.

## 2. Геометрия (ComputeGeometry)

- `MM2Coord(MM) := MilsToCoord(Round(MM * 39.37))` — единственный перевод единиц.
- Таблица: `gW = 185 мм`, `gRH = 7,5 мм`; графы 20/130/10/25 мм (константы).
- Положение: `X_LEFT_MM = 20`, `Y_BOTTOM_MM = 72` (низ таблицы над штампом 5+55 мм
  с зазором 12 мм по ГОСТ 2.702); таблица растёт ВВЕРХ, строка заголовков — верхняя.

## 3. Сбор данных (CollectElements)

Итератор по листу:

```pascal
Iter := gDoc.SchIterator_Create;
Iter.AddFilter_ObjectSet(MkSet(eSchComponent));
Comp := Iter.FirstSchObject;
While Comp <> Nil Do Begin ... Comp := Iter.NextSchObject; End;
gDoc.SchIterator_Destroy(Iter);   // обязательное освобождение
```

Для каждого компонента с непустым `Designator.Text`:
1. `GetComponentParamText(Comp, 'SpecForEskd')` — дочерний итератор `MkSet(eParameter)`,
   сравнение имён без учёта регистра.
2. Если пусто → `Value` → `Footprint` → `Designator`.
3. Выбранное записывается компоненту (`AddParamToComp`), чтобы повторный запуск
   взял уже сохранённое значение.
4. Повторное обозначение (части U1A/U1B) — одна запись списка.

## 4. Запись параметра SpecForEskd (AddParamToComp)

```pascal
Param := SchServer.SchObjectFactory(eParameter, eCreate_Default);
Param.Name := ...;  Param.Text := ...;
Param.IsHidden := True;
Comp.AddSchObject(Param);
SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast,
                                   SCHM_PrimitiveRegistration, Param.I_ObjectAddress);
```

`RobotManager.SendMessage` регистрирует объект в системе отмены/документа —
подтверждённый шаблон официальных примеров. Только `I_ObjectAddress`
(НЕ `I_SchObjectId`). Свойства `ParamType`/`ReadOnlyState` НЕ использовать —
не подтверждены (COMPATIBILITY.md §4).

## 5. Сортировка (SortElements, ParseDesignator, ComparePrefix, CompareElements)

Буквенный префикс по алфавиту, затем номер ЧИСЛЕННО: C1, C2, ..., C10, DA1.
Сортировка вставками по параллельным `TStringList` (обозначения и наименования).

## 6. Удаление прежней таблицы (RemoveOldTable)

- `FindOldTableTop` — ищет вертикальные `ISch_Line` (фильтр `MkSet(eLine)`),
  привязанные к нижней границе таблицы; определяет её верх.
- `RemoveOldLines` / `RemoveOldLabels` — удаляют линии (`eLine`) и тексты
  (`eLabel`) внутри области. При удалении во время итерации следующий объект
  берётся ДО удаления текущего (`Nxt := Iter.NextSchObject` до `RemoveSchObject`).
- Выключается константой `AUTO_DELETE_OLD = False`.

## 7. Отрисовка (AddTableLine, AddTableText, DrawTable)

Подтверждённый официальный шаблон объекта-линии:

```pascal
Ln := SchServer.SchObjectFactory(eLine, eCreate_Default);
Ln.Location := Point(X1, Y1);
Ln.Corner   := Point(X2, Y2);
Ln.LineWidth := eSmall;        // eSmall/eMedium/eLarge — ТОЛЬКО перечисление
Ln.LineStyle := eLineStyleSolid;
Ln.Color := $000000;
gDoc.RegisterSchObjectInContainer(Ln);
```

- Горизонтальные линии: N+2 штук (низ, строки, верх).
- Вертикальные: 5 штук (внешние + 3 разделителя граф).
- Текст: `ISch_Label` через `eLabel` (Text, Color, FontId, Justification, Location).
  Если автодополнение не покажет нужные свойства — см. COMPATIBILITY.md §4.
- Заголовки граф — верхняя строка; записи сверху вниз: первая строка под
  заголовком, последняя — над основной надписью.

## 8. Сохранение (SaveCurrentSheet)

```pascal
ServerDoc := Client.GetDocumentByPath(gDoc.DocumentName);
If ServerDoc <> Nil Then Begin
    ServerDoc.SetModified(True);
    ServerDoc.DoFileSave('');
End;
```

Шаблон широко используется в скриптах, но `DoFileSave` — проверить
автодополнением на 21.8.1. Надёжный фолбэк: ручной Ctrl+S после отчёта скрипта.

## 9. Граничные случаи

| Ситуация | Поведение |
|----------|-----------|
| Открыт не лист схемы / ничего не открыто | ShowError + Exit |
| Нет компонентов с обозначениями | ShowInfo + Exit, таблица не рисуется |
| Все источники пусты | наименование = Designator |
| Длинное наименование | в эталоне не обрезается (перенос по словам реализован в ESKD_ElementList.pas — функция SplitName, портируется патчем при необходимости) |
| Повторный запуск | прежняя таблица удаляется автоматически (AUTO_DELETE_OLD = True) |

## 10. Запрещено при правках (порча проекта)

- Замена перечня элементов на спецификацию; изменение 185 мм / 7,5 мм без запроса.
- Переписывание файла целиком; правки только патчами (AI_PROMPT.md).
- Использование API из списка «ошибочные/неподтверждённые» (COMPATIBILITY.md §4).
- Конструкции, запрещённые в DelphiScript (COMPATIBILITY.md §2).
