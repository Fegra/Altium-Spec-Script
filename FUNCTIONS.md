# ОПИСАНИЕ ФУНКЦИЙ И СВОДНАЯ ТАБЛИЦА API

Версия: 1.1, 2026-12-21
Полные описания — для главного файла `SpecForEskd.pas`; остальные файлы —
краткий inventory с указанием уникальных функций.

---

## 1. Спецификация главного файла SpecForEskd.pas

### Точка входа

| Процедура | Назначение |
|-----------|------------|
| `GenerateElementList` | ГЛАВНАЯ: собрать данные → записать SpecForEskd → отсортировать → нарисовать таблицу → сохранить. Запуск через DXP → Run Script |
| `DeleteElementListTable` | Удалить только прежнюю таблицу (без построения новой) |

### Геометрия и утилиты

| Функция | Сигнатура | Назначение |
|---------|-----------|------------|
| `MM2Coord` | `Function MM2Coord(MM : Double) : Integer` | мм → милы: `MilsToCoord(Round(MM * 39.37))`. Все размеры задаются в мм и проходят через неё |
| `EqualsNoCase` | `(A, B : String) : Boolean` | сравнение строк без учёта регистра (UpperCase) |
| `ParseDesignator` | `(Des; Var Prefix : String; Var Number : Integer)` | разбор обозначения: 'C10' → префикс 'C', номер 10 |
| `ComparePrefix` | `(A, B : String) : Integer` | сравнение буквенных частей (−1/0/1) |
| `CompareElements` | `(D1, D2 : String) : Integer` | компаратор записей: префикс → номер → строка. Даёт порядок C1, C2, ..., C10, DA1 |

### Работа с параметрами

| Функция | Сигнатура | Назначение |
|---------|-----------|------------|
| `GetComponentParamText` | `(Comp : ISch_Component; ParamName : String) : String` | текст параметра компонента по имени (без учёта регистра), '' если нет. Дочерний итератор `Comp.SchIterator_Create` + `MkSet(eParameter)` |
| `AddParamToComp` | `(Comp; ParamName, ParamValue : String)` | создаёт скрытый параметр: фабрика `eParameter` + `Comp.AddSchObject` + `RobotManager.SendMessage(...SCHM_PrimitiveRegistration...)` |

### Сбор и сортировка данных

| Процедура | Назначение |
|-----------|------------|
| `ComputeGeometry(Dummy)` | заполняет глобальные размеры gW, gRH, gX0, gY0, ширины граф (вызывается с параметром 0) |
| `CollectElements(Dummy)` | итератор по `eSchComponent`; цепочка SpecForEskd → Value → Footprint → Designator; запись недостающих SpecForEskd; дубли обозначений (U1A/U1B) схлопываются |
| `SortElements(Dummy)` | сортировка вставками двух параллельных TStringList по CompareElements |

### Удаление прежней таблицы

| Функция | Назначение |
|---------|------------|
| `RemoveSchObj(Obj)` | удаление объекта + уведомление RobotManager (корректная отмена) |
| `FindOldTableTop` | поиск верха прежней таблицы по вертикальным линиям `eLine`, идущим от нижней границы |
| `RemoveOldLines(TopY)` | удаление линий в области прежней таблицы (следующий объект берётся ДО удаления) |
| `RemoveOldLabels(TopY)` | удаление текстов `eLabel` в области |
| `RemoveOldTable` | координатор: FindOldTableTop → RemoveOldLines → RemoveOldLabels |

### Отрисовка

| Функция | Назначение |
|---------|------------|
| `AddTableLine(X1,Y1,X2,Y2)` | линия `ISch_Line`: фабрика `eLine`, `Location/Corner := Point(...)`, `LineWidth := eSmall/eMedium`, `LineStyle := eLineStyleSolid`, `RegisterSchObjectInContainer` + RobotManager |
| `AddTableText(S, X, Y, Justif)` | текст `ISch_Label`: фабрика `eLabel`, Text/FontId/Color/Justification/Location |
| `DrawTable` | сетка: N+2 горизонтальных, 5 вертикальных линий; заголовки граф в верхней строке; записи сверху вниз; графа «Примечание» пустая |

### Сохранение и завершение

| Функция | Назначение |
|---------|------------|
| `SaveCurrentSheet` | `Client.GetDocumentByPath(gDoc.DocumentName)` → `SetModified(True)` → `DoFileSave('')` |
| финал `GenerateElementList` | `GraphicallyInvalidate` + `ShowInfo` с числом строк и сводкой |

## 2. Inventory остальных файлов

### Perechen_Elementov.pas (статус: не компилируется)
`Mm, IsDigit, UpChar, NaturalCompare, GetDesignator, GetParamValue, GetFootprint,
ResolveSpec, SetOrCreateParam, DrawLine, DrawText, DrawTextCentered, CreatePartsList`.
Уникальное: `GetFootprint` читает параметр Footprint, а при пустоте — модели
компонента (`ImplementationList`); `ResolveSpec` — цепочка источников; вставка
нового параметра с координатой компонента. Дефекты: `ISch_Track`/`eTrack`,
динамические массивы, `Client.ShowDocument`/`SendMessage` — см. COMPATIBILITY §5.1.

### ESKD_ElementList.pas (статус: не компилируется)
`MMToCoord, TrimStr, DesignKey, FirstItem, CountItems, SplitName, SortGroupItems,
FindParam, ReadParamText, WriteSpecParam, ProcessComponent, DrawLine, DrawCellText,
GenerateEskdElementList`.
Уникальное: `SplitName` — перенос длинного наименования по словам на несколько
строк; группировка одинаковых наименований с подсчётом «Кол.»; `DesignKey`
('R12'→'R000012') для лексикографической сортировки. Дефекты: `TABLE_TOP_MM`,
`GetCurrentSheetDocument`, `CurrentFootprint`, `CreateObject`, `I_SchObjectId` — §5.3.

### GostElementList.pas (статус: риски; кодировка уже Windows-1251)
`ParseNum, PadNum, RemoveBlanks, MMToC, StrLess, SplitDes, GetCompParam,
SetCompParam, GetSheetParam, AddSheetParam, ReadRegion, InRect, DeleteRegionObjects,
HLine, VLine, CellText, SwapStr, SortComps, FindCompIdx, AddSortedKey, FlushRun,
CountParts, CompressDes, ChunkPos, GenerateElementList`.
Уникальное (банк функций для портирования): `CompressDes` — сжатие
'R1|R2|R3|R5' → 'R1-R3, R5'; `ChunkPos` — разбивка длинных позиций по 12 символов;
`ReadRegion/AddSheetParam` — координаты таблицы в параметрах листа ESKD_TBL...ESKD_TBT
для последующего удаления; `ConfirmNoYesCancel` — диалог «заполнить автоматически?»;
нормализация обозначений `RemoveBlanks`. Дефекты: §5.4.

## 3. Сводная таблица API Altium (статусы проверки)

Статусы: **[OK]** — подтверждено официальным примером/документацией Altium;
**[VERIFY]** — используется, требует проверки автодополнением (Ctrl+Space) на 21.8.1;
**[WRONG]** — не существует / неверно, заменить.

| Вызов / член | Статус | Комментарий |
|---|---|---|
| `SchServer.GetCurrentSchDocument` | [OK] | единственный правильный способ получить лист |
| `Doc.SchIterator_Create / SchIterator_Destroy` | [OK] | освобождение обязательно |
| `Iter.AddFilter_ObjectSet(MkSet(eSchComponent))` | [OK] | константа без подчёркивания |
| `Iter.AddFilter_ObjectSet(MkSet(eParameter))` | [OK] | для параметров компонента и листа |
| `Iter.AddFilter_ObjectSet(MkSet(eLine))` / `(eLabel)` | [VERIFY] | имена констант проверить |
| `Iter.FirstSchObject / NextSchObject` | [OK] | |
| `Comp.SchIterator_Create` (дочерний) | [OK] | параметры, пины и пр. |
| `Comp.Designator.Text` | [OK] | Designator — объект |
| `Param.Name`, `Param.Text` | [OK] | |
| `SchServer.SchObjectFactory(eLine, eCreate_Default/GlobalCopy)` | [OK] | фабрика объектов; только у SchServer |
| фабрика `eParameter / ePort / eJunction / eNetlabel / eWire` | [OK] | |
| фабрика `eText / eLabel / eRectangle` | [VERIFY] | тип текста таблицы уточнить автодополнением |
| `ISch_Line.Location := Point(x,y)`, `.Corner := Point(x,y)` | [OK] | офиц. пример PlaceSchObjects |
| `ISch_Line.LineWidth := eSmall/eMedium/eLarge` | [OK] | только перечисление, НЕ число милов |
| `ISch_Line.LineStyle := eLineStyleSolid` | [OK] | |
| `Doc.RegisterSchObjectInContainer(Obj)` | [OK] | офиц. способ добавления в лист |
| `Doc.AddSchObject(Obj)` | [OK] | тоже существует (документация) |
| `Doc.RemoveSchObject(Obj)` | [VERIFY] | используется в 2 файлах |
| `Doc.GraphicallyInvalidate` | [OK] | |
| `Doc.DocumentName` | [OK] | свойство ISch_Document |
| `Doc.SheetSizeX / SheetSizeY` | [OK] | свойства ISch_Document; `SheetYSize` — [WRONG] |
| `SchServer.ProcessControl.PreProcess/PostProcess(Doc,'')` | [OK] | система отмены |
| `SchServer.RobotManager.SendMessage(Doc.I_ObjectAddress, c_BroadCast, SCHM_PrimitiveRegistration, Obj.I_ObjectAddress)` | [OK] | только `I_ObjectAddress`; `I_SchObjectId` — [WRONG] |
| `SCHM_BeginModify / SCHM_EndModify` при изменении | [OK] | шаблон изменения примитивов |
| `SchServer.FontManager.GetFontID(...)` | [VERIFY] | сигнатуру проверить автодополнением |
| `Client.GetDocumentByPath(...)` | [OK] | System API |
| `IServerDocument.SetModified(True)`, `.DoFileSave('')` | [VERIFY] | проверить автодополнением |
| `MilsToCoord`, `CoordToMils`, `Point`, `MkSet` | [OK] | RTL |
| `ShowMessage`, `ShowError`, `ShowInfo`, `ShowWarning` | [OK] | RTL DelphiScript (TR0120) |
| `ConfirmNoYesCancel`, `mrYes/mrNo/mrCancel` | [VERIFY] | диалоги RTL; проверить |
| `RunProcess('Sch:Zoom')` + `ResetParameters` + `AddStringParameter` | [OK] | процессный механизм |
| `GetWorkSpace`, `WS.DM_FocusedProject`, `Doc.DM_FullPath` | [OK] | DM-API |
| `Doc.DM_Save` | [VERIFY] | проверить |
| `SchDoc.CurrentSheet` | [WRONG] | реальная ошибка пользователя |
| `SchServer.GetCurrentSheetDocument` | [WRONG] | правильно GetCurrentSchDocument |
| `Comp.CurrentFootprint` | [WRONG] | брать параметр Footprint |
| `ISch_Track`, `eTrack` | [WRONG] | это PCB-объект; в схеме — ISch_Line/eLine |
| `SchServer.CreateObject` | [WRONG] | фабрика — SchObjectFactory |
| `Obj.I_SchObjectId` | [WRONG] | правильно I_ObjectAddress |
| `Sheet.SheetYSize` | [WRONG] | правильно SheetSizeY |
| `Param.ParamType`, `Param.ReadOnlyState` | [VERIFY→снять] | не подтверждены, лучше удалить |
| `Doc.ObjectID <> eSheet` | [VERIFY] | проверку типа можно убрать |
| `Iter.SetState_IterationDepth(eIterateFirstLevel)` | [VERIFY] | в итераторе по листу можно опустить |
| `T.FontName`, `T.Size` (ISch_Text) | [VERIFY] | см. COMPATIBILITY §4 |
| `Justify_CenterCenter` | [VERIFY] | схемные имена перечислений вида eJustify_* |

## 4. Как проверять [VERIFY]-члены (без гаданий)

1. Автодополнение: в редакторе скриптов Altium наберите `Ln.` / `Param.` / `Doc.` —
   редактор покажет реальные члены интерфейса. Нет члена в списке — не используйте.
2. Мини-скрипт пробы (этап 3 протокола, COMPATIBILITY.md §7) — одна строка
   кода, если компилируется, член существует.
3. Правило: типизированная переменная → проверка на этапе компиляции;
   `Variant`-переменная → позднее связывание, ошибка времени выполнения
   перехватывается `Try/Except`. Для сомнительных членов — только через Variant
   (шаблон в COMPATIBILITY.md §6).
