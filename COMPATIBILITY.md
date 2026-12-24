# ПРОВЕРКА СОВМЕСТИМОСТИ С ALTIUM DESIGNER 21.8.1

Версия: 1.1, 2026-12-21
Основание: анализ кода 4 файлов репозитория, официальная документация Altium,
официальный пример PlaceSchObjects.PAS, справочник TR0120 Delphi Script,
разбор переписки с Qwen (реальная ошибка «Undeclared identifier: CurrentSheet»).

---

## 1. Вердикт

Ни один из 4 файлов не гарантированно компилируется в 21.8.1. Причины —
НЕ версия Altium (скриптовый движок DelphiScript с AD18 не менялся), а:
1. несуществующие члены API, выдуманные нейросетями при генерации;
2. опечатки-константы, использованные без объявления;
3. неверно подобранные типы (PCB-объекты в схемном скрипте).

Панель Messages в Altium показывает файл и строку каждой ошибки компиляции —
по ним исправление точечное, файл целиком не трогаем.

## 2. Ограничения DelphiScript (обязательны для любых правок)

| Конструкция | Статус | Замена |
|---|---|---|
| `uses ...` | НЕ использовать | все модули уже доступны хосту |
| параметры по умолчанию `procedure Foo(a: Integer = 0)` | запрещено | перегрузка не нужна, передавать явно |
| `for x in y do` | запрещено | `for i := 0 to N-1 do` |
| generics, `TObjectList<T>` | запрещено | `TStringList`, параллельные массивы |
| объявления своих классов/интерфейсов/записей | запрещено | процедуры + TStringList |
| динамические массивы `Array Of T` + `SetLength` | РИСК (в части сборок падает) | статический `Array[0..N] Of Variant` или TStringList |
| `overload`, `inline`, анонимные методы | запрещено | отдельные имена процедур |
| `Try/Finally`, `Try/Except`, `Break`, `Continue`, `Inc/Dec` | поддерживаются | — |
| `String[i]` (индексация, 1-базная), `Ord()`, `Chr()`, `Copy`, `Pos`, `Trim`, `UpperCase`, `IntToStr`, `StrToIntDef`, `FloatToStr`, `Format` | поддерживаются | — |
| верхний уровень файла: только `Procedure/Function/Const/Var/Type`; вызов `Run Xxx;` вне процедуры | запрещено (синтаксическая ошибка) | удалять строки вида `Run AddBOMTableToSheet;` |
| процедуры без параметров | видны в диалоге Run Script; с параметрами — НЕ видны | точка входа всегда без параметров |

## 3. Главный принцип (объясняет все «странные» ошибки)

**DelphiScript проверяет члены типизированных интерфейсов при компиляции.**
Если у `ISch_Document` нет свойства `CurrentSheet` — ошибка
«Undeclared identifier: CurrentSheet» возникает ДО запуска, и `Try/Except`
вокруг неё не помогает.

Следствия:
1. Любой «предположительный» API в коде = блок компиляции всей единицы.
2. `Try/Except` защищает только ошибки ВРЕМЕНИ выполнения.
3. Для сомнительного члена — промежуточная Variant-переменная (позднее
   связывание, ошибка перехватывается):

```pascal
Var V : Variant;
...
V := SchDoc;
Try
    W := V.GetState_SheetSizeX;
Except
    W := 0;
End;
```

4. Но лучше: не использовать членов из списка [WRONG] (FUNCTIONS.md §3) вообще,
   а [VERIFY]-члены проверять автодополнением до вставки.

## 4. Ключевые различия схемного и PCB API (частая ошибка генерации)

| Объект | Схема (SCH) | PCB |
|---|---|---|
| линия | `ISch_Line`, `eLine`, Location/Corner | `IPCB_Track`, `eTrackObject`, X1/Y1/X2/Y2 |
| фабрика | `SchServer.SchObjectFactory` | `PCBServer.PCBObjectFactory` |
| уведомление | `SchServer.RobotManager.SendMessage` | `PCBServer.SendMessageToRobots` |
| текст | `ISch_Text`/`ISch_Label`, `eText`/`eLabel` | `IPCB_Text`, `eTextObject` |

`ISch_Track` и `eTrack` в схемном API НЕ существуют — это часть PCB-словаря.

## 5. Конкретные ошибки по файлам (патч-лист)

### 5.1 Perechen_Elementov.pas — не компилируется
| Место | Было | Стало | Основание |
|---|---|---|---|
| Var блока DrawLine | `Line : ISch_Track;` | `Line : ISch_Line;` | ISch_Track не существует в SCH API |
| DrawLine | `SchObjectFactory(eTrack, ...)` | `eLine` | там же |
| DrawLine | `Line.X1 := X1; ... Line.Y2 := Y2;` | `Line.Location := Point(X1,Y1); Line.Corner := Point(X2,Y2);` | офиц. пример |
| DrawLine | `Line.LineWidth := LINE_WIDTH_MILS;` (число) | `Line.LineWidth := eSmall;` | LineWidth — перечисление |
| DrawText | `T.X := X; T.Y := Y;` (фолбэк) | убрать фолбэк, оставить `T.Location := Point(X, Y);` | фолбэк всё равно компилируется раньше |
| DrawText | `T.TextString` (фолбэк) | убрать, оставить `T.Text` | |
| главный Var | `Des, Spec : Array Of String` + `SetLength` | TStringList (шаблон SpecForEskd.pas) | риск динамических массивов |
| CreatePartsList | `Client.ShowDocument(SchDoc);` | удалить строку | тип аргумента не совпадает |
| CreatePartsList | `Client.SendMessage('SCH:Document','Action=Save',255,...)` | `SaveCurrentSheet` из SpecForEskd.pas (патчем) | сомнительный вызов |
| CreatePartsList | `SchDoc.GraphicallyInvalid := True;` | `SchDoc.GraphicallyInvalidate;` | опечатка |
| CreatePartsList | `SchServer.ProcessControl.PreProcess` вне Try + `PostProcess` без пары | обернуть PreProcess…PostProcess в Try/Finally | парность |

### 5.2 SpecForEskd.pas (главная) — риски компиляции
| Место | Было | Стало |
|---|---|---|
| AddParamToComp | `Param.ParamType := eParameterType_String;` | удалить строку |
| AddParamToComp | `Param.ReadOnlyState := eReadOnly_None;` | удалить строку |
| GenerateElementList | `If gDoc.ObjectID <> eSheet Then ...` | удалить проверку (или через Variant) |
| CollectElements и др. | `Iter.SetState_IterationDepth(eIterateFirstLevel);` | удалить строку (итератор по листу и так верхний уровень) |
| FindOldTableTop | `Min(...)`, `Max(...)` | если компилятор не знает Min/Max — заменить на If-выражения |
| AddTableText | `Lbl.Justification := Justif;` (Integer) | если тип не Integer — передавать перечисление; имена значений `eJustify_*` проверить автодополнением |

### 5.3 ESKD_ElementList.pas — не компилируется
| Место | Было | Стало |
|---|---|---|
| Const | НЕТ `TABLE_TOP_MM` | добавить `TABLE_TOP_MM = 292;` (А4 вертикальный: 297 − 5 мм рамка; уточнить у владельца) |
| главный блок | `SCHServer.GetCurrentSheetDocument` | `SchServer.GetCurrentSchDocument` |
| ProcessComponent | `Txt := TrimStr(Comp.CurrentFootprint);` | `Txt := ReadParamText(Comp, 'Footprint');` |
| WriteSpecParam | `SCHServer.CreateObject(eParameter)` | `SchServer.SchObjectFactory(eParameter, eCreate_Default)` |
| WriteSpecParam | `P.Hidden := True;` | `P.IsHidden := True;` (и проверить автодополнением) |
| DrawLine/DrawCellText | `...I_SchObjectId);` | `...I_ObjectAddress);` |
| DrawCellText | `T.FontName := FONT_NAME; T.Size := TextH;` | через FontID: `SchServer.FontManager.GetFontID(...)` + `T.FontId` (см. шаблон SpecForEskd.pas); `Size` — проверить |
| DrawCellText | `Justify_CenterCenter` / `Justify_CenterLeft` | схемные имена вида `eJustify_*` — проверить автодополнением |
| финал | `Doc.DM_Save;` | [VERIFY] — если нет, удалить (сохранение через SaveCurrentSheet) |

### 5.4 GostElementList.pas — риски (уже в Windows-1251)
| Место | Было | Стало |
|---|---|---|
| Var | `SchFontMgr     ;` (без типа) | `SchFontMgr : Variant;` |
| шаг 6 | `Sheet.SheetYSize` | `Sheet.SheetSizeY` |
| CellText | `Lb.Justification := eJustify_Center;` | [VERIFY] имя значения |
| итераторы | `MkSet(eComponent)` | для единообразия `MkSet(eSchComponent)` (оба встречаются; проверить оба автодополнением) |

### 5.5 Общее для всех
- UTF-8 файлы (SpecForEskd, Perechen_Elementov, ESKD_ElementList) перед запуском
  конвертировать в ANSI Windows-1251: Notepad++ → Кодировки → Преобразовать в ANSI.
  Проверка: открыть в Notepad++ → меню Кодировки — галочка должна стоять на ANSI.
- Запуск только через процедуры БЕЗ параметров.
- Если компилятор ругнётся на `ShowError/ShowInfo/ShowWarning` (в справочнике
  TR0120 они есть, но в конкретной сборке могут отсутствовать) — заменить на
  `ShowMessage(...)` патчем по каждому вызову.

## 6. Кодировка: как отличить проблему кодировки от ошибки кода

| Симптом в Messages | Причина |
|---|---|
| ошибка на строке 1 или «invalid character» на строках с русским текстом | файл не ANSI (UTF-8/BOM) — конвертировать |
| кракозябры в ДИАЛОГАХ/таблице после запуска | строки скомпилировались, но файл был не 1251 — перекодировать и перезапустить |
| Undeclared identifier на обычной латинской строке | несуществующий API или не объявленная константа — см. §5 |

## 7. Протокол поэтапной отладки (выполняется в порядке этапов)

Этап 0 — окружение. Создать отдельный файл `Test00.pas` (только этот код):

```pascal
Procedure Test00_EnvCheck;
Begin
    ShowMessage('0: файл загружен');
    If SchServer = Nil Then Begin ShowMessage('1: SchServer = Nil'); Exit; End;
    If SchServer.GetCurrentSchDocument = Nil Then
        ShowMessage('2: открыт НЕ лист схемы')
    Else
        ShowMessage('3: схема открыта - окружение готово');
End;
```

Ожидание: 4 сообщения по порядку. Ошибка компиляции на русском тексте = кодировка.

Этап 1 — компоненты:

```pascal
Procedure Test01_CountComponents;
Var Doc : ISch_Document; It : ISch_Iterator; C : ISch_Component; N : Integer;
Begin
    If SchServer = Nil Then Exit;
    Doc := SchServer.GetCurrentSchDocument;
    If Doc = Nil Then Exit;
    N := 0;
    It := Doc.SchIterator_Create;
    It.AddFilter_ObjectSet(MkSet(eSchComponent));
    C := It.FirstSchObject;
    While C <> Nil Do Begin
        N := N + 1;
        C := It.NextSchObject;
    End;
    Doc.SchIterator_Destroy(It);
    ShowMessage('Компонентов: ' + IntToStr(N));
End;
```

Этап 2 — запись SpecForEskd: в Test01 добавить чтение/запись параметра по
шаблону AddParamToComp (FUNCTIONS.md §1) на ПЕРВОМ компоненте; проверить,
что параметр появился в свойствах компонента.

Этап 3 — проба линии: создать одну `ISch_Line` по шаблону из ALGORITHM.md §7;
если компиляция падает на каком-то члене — этот член помечается [VERIFY] и
проверяется автодополнением.

Этап 4 — полный запуск исправленного SpecForEskd.pas на ТЕСТОВОЙ копии схемы
(не на рабочем проекте).

Этап 5 — повторный запуск (проверка удаления прежней таблицы) + Ctrl+Z
(отмена одним шагом благодаря ProcessControl).

## 8. Порядок действий владельца (кратко)

1. Прислать текст ошибок панели Messages для SpecForEskd.pas после конвертации в 1251.
2. Прогнать этапы 0–3 (Test00/Test01 — минуты).
3. Применить патч-лист §5.2 к главной версии (может выполнить нейросеть по AI_PROMPT.md).
4. Этап 4–5, зафиксировать результат в PROJECT_MAP §4.

## 9. Журнал отладки (заполняется по результатам реальных прогонов)

### Прогон 1 — 2026-12-21, SpecForEskd.pas, AD 21.8.1

**Симптом:** диалог `Error: Undeclared identifier: Clear`; точка останова —
процедура `CollectElements`, строка `Else gDesignators.Clear;` (строка 237
версии до патча). Скрипт скомпилировался (всё до строки 237 валидно) и упал
при исполнении.

**Причина:** в DelphiScript объекты скриптовых классов создаются только через
`CreateObject(TStringList)` — так делают все рабочие скрипты из
Altium-Designer-addons (`CreateObject(TInterfaceList)` в RotateSymbol.pas и др.).
`TStringList.Create` возвращает объект, члены которого движок разрешить не может;
у скриптового `TStringList` недоступен и метод `Clear`. Глобальные переменные
скрипта живут между запусками, поэтому ошибка проявлялась на ветке `Else`
(объект уже существовал с прошлого прогона).

**Исправление (rev. 2026-12-21, коммит b5a3960):**

1. В `CollectElements` списки создаются заново при каждом запуске:
   `gDesignators := CreateObject(TStringList); gNames := CreateObject(TStringList);`
   — без `Nil`-проверки, без `.Clear`, без `.Free`.
2. `eJustify_Center` не существует (перечисление TTextJustification:
   Bottom*/Center*/Top* × Left/Center/Right). Заменено на `eJustify_CenterCenter`;
   выравнивание передаётся параметром `Center : Boolean`, присваивание — прямое
   (`Lbl.Justification := eJustify_CenterCenter`), как в LRJustify.pas.
   **[ОТМЕНЕНО прогоном 2 — идентификатора `eJustify_CenterCenter` в этой
   сборке нет, вернули исходный `eJustify_Center`; см. Прогон 2 ниже.]**
3. Убраны спорные члены: `Ln.LineStyle` (сплошная — значение по умолчанию),
   `ServerDoc.SetModified(True)` (`DoFileSave('')` сохраняет и без него —
   по проверенному шаблону save_document.pas из BackplaneWorks/Backplane).
4. `Min`/`Max` заменены собственными `MinI`/`MaxI` (гарантированно есть).

**Выводы для следующих прогонов (обязательны к учёту любой нейросетью):**

- Члены API, стоящие В КОДЕ ДО строки первой ошибки, скомпилировались и валидны:
  `SchObjectFactory(eParameter, eCreate_Default)`, `ParamType`, `ReadOnlyState`,
  `IsHidden`, `Comp.AddSchObject`, `RobotManager.SendMessage`,
  `SCHM_PrimitiveRegistration`, `I_ObjectAddress`, `Comp.SchIterator_Create`,
  `MkSet(eParameter)`, `MilsToCoord` — их НЕ трогать.
- Всё, что после строки ошибки, компилятором ещё не проверено — при следующем
  падении смотреть только на НОВУЮ строку ошибки.
- Приём «оберну в Try/Except — и сойдёт» НЕ работает для несуществующих членов:
  типизированные интерфейсы проверяются на компиляции, а `CreateObject`-объекты
  дают runtime-ошибку на первом же обращении к отсутствующему члену.
- Правило fixed: ошибка → точечный патч → запись в этот журнал. Файл целиком
  не перегенерировать.

**Статус:** ожидает прогона 2.

### Прогон 2 — 2026-12-21, SpecForEskd.pas (rev. 1 патча), AD 21.8.1

**Симптом:** диалог `Error: Undeclared identifier: eJustify_CenterCenter`,
строка `If Center Then Lbl.Justification := eJustify_CenterCenter;`.
Компиляция — то есть rev. 1 патча не запустилась вовсе.

**Причина:** ошибка самого патча 1 (нейросети). В исходной версии
`Ord(eJustify_Center)` и `Ord(eJustify_CenterLeft)` компилировались: прогон 1
дошёл до runtime-ошибки на строке 237, значит ВСЕ идентификаторы файла были
валидны. Замена `eJustify_Center` на «более правильное» `eJustify_CenterCenter`
была необоснованной и внесла ошибку компиляции. В перечислении
TTextJustification этой сборки центр-центр называется просто `eJustify_Center`.

**Исправление (rev. 2):** в `AddTableText` —
`If Center Then Lbl.Justification := eJustify_Center
Else Lbl.Justification := eJustify_CenterLeft;` (прямое присваивание
констант, шаблон LRJustify). Больше ничего не менялось.

**Главный урок (жёсткое правило для всех последующих правок):**

- Идентификатор, который скомпилировался в предыдущем прогоне, ВАЛИДЕН.
  Заменять его «по памяти» на другое имя категорически запрещено.
- Менять можно только то, что реально дало ошибку в этом прогоне, и только
  на проверенный факт (рабочий шаблон из addons/официальных скриптов), а не
  на предположение об именах перечислений.
- Тест имён перечислений, если очень нужно: `_GetConstantCount`/автодополнение
  в редакторе скриптов Altium, но лучше вообще не трогать компилирующееся.

**Статус:** ожидает прогона 3 (первое реальное исполнение кода рисования:
`FindOldTableTop`, `AddTableLine`, `AddTableText`, `DrawTable`, `DoFileSave`).
Если следующая ошибка — runtime в этих местах, смотреть на НОВУЮ строку,
ранее скомпилированные идентификаторы не трогать.

### Прогон 3 — 2026-12-21, SpecForEskd.pas (rev. 2), AD 21.8.1 — УСПЕХ

Перечень элементов построен и документ сохранён (скриншот пользователя).
Все члены rev. 2 подтвердились на исполнении. Проверенный набор дополнен:
`FontManager.GetFontID(размер, 0, underline, italic, bold, False, имя)`,
`Ln.LineWidth := eMedium`, `Point()`, `eCreate_Default`,
`ProcessControl.PreProcess/PostProcess`, `GraphicallyInvalidate`,
`Client.GetDocumentByPath + DoFileSave('')`, `ShowError/ShowInfo`.

**Выявленная проблема (по скриншоту):** при ~50 записях таблица «таблица
растёт вверх» без учёта размера листа — колонка ушла далеко за верх листа.
Размер листа скрипт не читал. → привело к v2.0.

### Прогон 4 (v2.0) — что НОВОГО вводится и откуда

Код: колонки справа налево над основной надписью, размер листа читается,
записи/колонки считаются до отрисовки, заголовок вверху КАЖДОЙ колонки,
рисование в конце, предпросмотр (сводка до + откат после), объединение
последовательных одинаковых обозначений с согласованием, формула
наименований `#Параметр#`, окно редактирования названий (ThemedInputQuery
по одному элементу с записью в SpecForEskd), продолжение на новом листе
через номер первой записи (скрипт не создаёт документы сам).

**Новые идентификаторы (все с источником, менять точечно при ошибке):**

- `GetState_SheetSizeY` — проверен в рабочем CreateTableOfContents
  (Altium-Designer-addons): `CoordToMils(Sheet.GetState_SheetSizeY)`.
- `GetState_SheetSizeX` — парный член того же интерфейса, НЕ проверен.
  Запасной план при ошибке компиляции: убрать чтение ширины, ширину листа
  спросить ThemedInputQuery (высота читается проверенным Y).
- `CoordToMils` — тот же CreateTableOfContents (проверен).
- `ThemedInputQuery(caption, prompt, var value): Boolean` и
  `ConfirmNoYes(msg): Boolean`, `StrToIntDef(s, def)` — список глобальных
  функций DelphiScript (справочник, сгенерированный из библиотек AD:
  altium-scripts-skill). Запасной план: `InputBox` (без сигнала отмены).
- Всё остальное — члены, уже проверенные прогонами 1–3, либо конструкции
  языка (For/While/Continue/ Break/#13#10).

**Изменённые проверенные процедуры (v2.0):** `CollectElements` (добавлена
ветка шаблона; прежняя цепочка сохранена), `DrawTable` (колонки), зоны
удаления `gX0Rem/gWAllRem` (все возможные колонки листа), `RemoveOld*`
переведены на них. Логика `AddTableLine/AddTableText/RegisterSchObjectIn
Container/RemoveSchObject/RobotManager` не менялась.

**Ограничение v2.0:** удаление прежней таблицы ищет вертикальные линии,
упирающиеся низом в Y_BOTTOM (72 мм) в зоне колонок — если пользователь
менял формат листа между прогонами, сначала запустить DeleteElementListTable.
Скрипт НЕ создаёт новые листы сам (нет проверенного шаблона) — продолжение
через новый лист пользователя + номер первой записи.

**Статус:** v2.0 прогона НЕ было — версия заменена v3.0 по требованиям
владельца (единое окно, размещение слева-направо, настройки схемы).
Идентификаторы v2.0, перенесённые в v3.0 без изменений, остаются
«не проверены исполнением» до прогона 4.

### Прогон 4 (v3.0) — что НОВОГО вводится и откуда

Код: `SpecForEskd.pas` + `SpecForEskd.dfm` (окно), запасная однофайловая
версия `SpecForEskd_v2_backup.pas` (v2.0 без изменений, имена процедур
`GenerateElementListV2Backup` / `DeleteElementListTableV2Backup`).

**Новая архитектура окна — официальный механизм script form:**

- Окно описано `.dfm` рядом с `.pas` (имена файлов совпадают). Класс
  `TSpecDialog` в .pas НЕ объявляется; компоненты DFM доступны как глобальные
  имена; обработчики объявляются как `Procedure TSpecDialog.Xxx(Sender: TObject);`.
  **Источник:** рабочий скрипт SchParameters.pas/.dfm (Altium-Designer-addons):
  `Var SchParm : TSchParm;`, `SchParm.ShowModal;`, `procedure TSchParm.OkButtonClick(Sender: TObject);`,
  компоненты по имени (`ProjName.Caption := ...`) из обычной процедуры.
- Закрытие окна: `ModalResult := mrOk;` / `ModalResult := mrCancel;` в
  обработчике кнопки. **Источник:** офиц. документация «Forms & Components»
  (ModalResult Example). Возврат: `MR := SpecDialog.ShowModal; If MR = mrOk ...`
  — там же.
- `.dfm` — текстовый формат: `object SpecDialog: TSpecDialog ... end`,
  множества вида `Options = [goFixedVertLine, ...]` — как `Font.Style = []`
  в SchParameters.dfm (парсер множеств подтверждён рабочим файлом).
- Проверка правок имени/шрифта: `BtnOk.ModalResult := mrNone;` держит окно
  открытым (mrNone — стандартный TModalResult; запасной план при ошибке
  компиляции — числовой `0`).

**Новые идентификаторы (все с источником; при ошибке менять только точку ошибки):**

| Идентификатор | Источник / статус |
|---|---|
| `TStringGrid` (Grid, ColCount, RowCount, FixedCols, FixedRows, Cells[ACol, ARow], ColWidths[i], Row, Options) | стандартный VCL; indexed properties подтверждаются работой `gDesignators.Strings[J] := ...` (прогоны 1–3);late-bound — ошибки времени выполнения перехватываются Try/Except |
| `TCheckBox.Checked`, `TCheckBox.Enabled`, `TButton.ModalResult`, `TEdit.Text`, `TLabel.Caption`, `TGroupBox` | стандартные VCL-члены, позднее связывание |
| `OnSelectCell = GridSelectCell` с сигнатурой `(Sender: TObject; ACol, ARow: Integer; Var CanSelect: Boolean)` | событие TStringGrid (VCL TSelectCellEvent) |
| `GetWorkspace.DM_FocusedProject`, `.DM_ProjectFullPath` | рабочий шаблон SchParameters.pas; в коде — через `Variant` в Try/Except (ошибка только времени выполнения) |
| `TStringList.SaveToFile / LoadFromFile` | стандартные члены TStrings (TR0120); вызовы только в Try/Except |
| `mrOk`, `mrCancel`, `mrNone` | офиц. документация (mrOk/mrCancel); mrNone — стандарт RTL |
| `GetState_SheetSizeX/Y`, `CoordToMils`, `FontManager.GetFontID(...)`, `eJustify_Center/CenterLeft`, `Point()`, `ProcessControl.*`, `Client.GetDocumentByPath + DoFileSave('')`, `ShowError/ShowInfo` | перенесены из v2.0 без изменений (прогоны 1–3 / офиц. шаблоны) |
| `ExtractFilePath/ExtractFileName` НЕ используются | замена собственными `DirOfPath/BaseNameOfPath` (Pos/Copy) — нулевой риск |
| `SetState_IterationDepth` убран из итераторов | рекомендация COMPATIBILITY.md §5.2 (итератор по листу и так верхний уровень) |

**Геометрия (требование владельца):** блоки слева направо; левые блоки — от
нижней линии рамки (`FRAME_BOTTOM_MM = 5`), блоки над штампом — низ 72 мм
у правой рамки, упаковка вплотную; заполнение записями: левые блоки первыми,
в ряду над штампом — слева направо. Удаление прежней таблицы — по координатным
спискам сетки (`gGridX/gGridY/gBlockX/gBlockXRight`): вертикальные линии
только на координатах граф от координаты строки, горизонтальные — полная
ширина блока на координате строки (безопаснее фильтра v2.0 и совместимо
с таблицами v2.0: те же 185 мм / 7,5 мм / низ 72 мм).

**Файл настроек:** `<ИмяЛиста>.SpecForEskd.ini` в каталоге проекта
(`GetWorkspace.DM_FocusedProject.DM_ProjectFullPath`, при ошибке — каталог
.SchDoc). Формат текстовый key=value; Gap=/Skip= — по обозначению строки
(объединённая строка — диапазон R1-R3).

**Что прислать после прогона:** текст панели Messages при любой ошибке
(файл + строка). Если окно не открывается вообще — запустить
`SpecForEskd_v2_backup.pas` (работает без DFM) и прислать текст ошибки окна.

**Статус:** ожидает прогона 4 (первый прогон v3.0).

### Итог прогона 4 (2026-12-21): форма ОК, одна ошибка — EFOpenError у .ini

**Что подтвердилось:**

1. **Механизм script form работает**: `SpecForEskd.dfm` загрузился, окно
   открылось (ошибка возникла в `LoadSettings`, т.е. ДО `ShowModal`).
   Официальный шаблон `TSpecDialog.Xxx(Sender)` / компоненты по имени /
   `ShowModal` — подтверждены исполнением.
2. `GetWorkspace.DM_FocusedProject` + `DM_ProjectFullPath` через `Variant`
   сработали без исключения — путь проекта получен.
3. `FileExists` доступен в DelphiScript (до правки проверен по рабочему
   скрипту gotomation.info: `FileExists(GetWorkspace.DM_FocusedDocument.DM_FullPath)`).

**Найденная ошибка** (диалог `EFOpenError «Системе не удается найти указанный
путь»` на строке `List.LoadFromFile(gSettingsFile)`):

- путь в диалоге был ЗАДВОЕН:
  `H:\PCB Project\Vladimir\У332.730.004 ...\У332.211.001 ...\PCB Project\Vladimir\...`;
- причина: `BaseNameOfPath` брала подстроку от **первого** обратного слэша
  (`Copy(P, I, Dot - I)`, где I — индекс первого `\`), а не от последнего,
  поэтому «именем» листа становилась почти половина пути;
- **исправление**: `BaseNameOfPath` переписана через индекс последнего `\`
  (`LastSlash`), имя = `Copy(P, LastSlash + 1, Dot - LastSlash - 1)`;
- **исправление 2**: в `LoadSettings` добавлен заголовок
  `If Not FileExists(gSettingsFile) Then Exit;` — к отсутствующему файлу
  `LoadFromFile` больше не вызывается.

**ВАЖНОЕ НАБЛЮДЕНИЕ (запомнить для всех правок):** исключение VCL
(`EFOpenError` от `LoadFromFile`) показало диалог Altium **несмотря на
`Try/Except` вокруг вызова** (строка была внутри `Try`). То есть
`Try/Except` в DelphiScript не гарантирует тихого перехвата исключений
поздне-связанных VCL-вызовов. Правило: **не вызывать методы, которые могут
упасть на отсутствующем объекте/файле** — сначала проверять существование
(`FileExists`), а `Try/Except` держать как последнюю страховку.
`SaveToFile` в `SaveSettings` остался в `Try/Except` (путь теперь корректный,
каталог проекта существует; при ошибке записи диалог возможен — не критично).

**Статус:** исполнено; правка готова к прогону 5 (перепроверить:
диалог больше не появляется при отсутствии .ini; после построения — создать
`<ИмяЛиста>.SpecForEskd.ini` в каталоге проекта и убедиться, что второй запуск
подхватывает настройки).

### Итог прогона 5 (2026-12-23): 'Undeclared identifier: Count' на gViewD.Count

**Симптом:** диалог `Undeclared identifier: Count`, точка останова -
`gParam0 := IntToStr(gViewD.Count);` (первая строка `UpdateStatusLine`).

**Причина (установлена точно):** в Altium обращение к члену объекта
(`.Count`), который ЕЩЁ НЕ СОЗДАН (nil), даёт именно
`Undeclared identifier: <имя члена>`, а не access violation. Путь:
в `SpecForEskd.dfm` у `ChkRowMerge` хранилось `Checked = True`;
`FillDialogFromState` ставит `ChkRowMerge.Checked := False` - Altium
вызывает `OnClick` при ПРОГРАММНОМ изменении Checked (наблюдение
ревизии 3.2) - `ChkRowMergeClick` -> `UpdateStatusLine` ->
`gViewD.Count`, а первый `RebuildView` (который создаёт gViewD) идёт
СТРОКОЙ ПОЗЖЕ. Обход пользователя в rev.b9df082
("If Not Assigned(gViewKey) Then Exit" с комментарием "Защита от
обращения к неинициализированному объекту") - тот же класс ошибки.

**ВАЖНОЕ ПРАВИЛО (дополнение к правилу прогона 4):** каждый обработчик
формы может выполниться РАНЬШЕ основного потока (программные OnClick,
события сетки при раскладке). Нельзя обращаться к глобальным спискам
без проверки `If Not Assigned(X) Then Exit;`.

**Правка 3.3.1 (системный вариант обхода пользователя):**

1. `InitLists` - идемпотентное (`If Not Assigned`) создание ВСЕХ
   глобальных списков; вызывается первым делом в `GenerateElementList`
   и в КАЖДОМ обработчике формы (GridSelectCell, GridClickProc,
   ChkMergeClick, ChkRowMergeClick, ChkRowSkipClick, ChkRowGapClick).
2. Гвардии `If Not Assigned(...) Then Exit;` во всех процедурах,
   читающих списки: UpdateStatusLine, CountSkipped, CountGaps,
   IsSkippedRow/IsGapRow (+ границы строки V), RebuildView,
   SortElements, BuildGroups, BuildOutputStream, ShowPlacementSummary,
   ApplyEditedNames, SaveSettings, SyncRowPanel/Toggle* (были).
3. `FillDialogFromState`: весь блок установки Checked обёрнут в
   `gSyncRowChecks := True / Try ... Finally gSyncRowChecks := False`
   - программные OnClick выходят сразу.
4. `ChkMergeClick`: добавлен `If gSyncRowChecks Then Exit;` и
   гвардия `gDesignators` (раньше у него не было защиты вовсе).
5. DFM: убраны все `Checked = True` / `State = cbChecked`
   (состояние флажков задаёт только код) - источник каскада устранён.
6. `RebuildView`: зажим `If I < 0 Then I := 0;` - корректная работа
   на пустых данных (обработчик мог вызваться до заполнения).

**Урок по проверкам:** баланс begin/try/end надо считать ПО ПРАВИЛАМ
PASCAL (комментарии не вкладываются, первые `{`...`}` закрывают;
`{`/`}` внутри строк - данные). Наивный подсчёт дважды маскировал бы
незакрытую шапку-комментарий (0/0/0 - вакуумно зелёный баланс);
теперь в скрипте - токенизатор строк/комментариев + assert b >= 50.

**Статус:** исполнено; ожидает прогона 6: окно открывается без
диалогов, флажки держатся, построение и просмотр работают.

### Итог прогона 6 (2026-12-23): колесо, пустая таблица у низа листа, порядок блоков

**1. Колесо мыши переключало флажки.** Прокрутка колеса над сеткой в Altium
вызывает OnClick - обработчик Toggle* выполнялся, флажки под курсором
ставились/снимались сами. Исправление: переключение перенесено с OnClick на
OnMouseUp (GridMouseUpProc с полной VCL-подписью Sender/Button/Shift/X/Y) -
у прокрутки колеса нет нажатия кнопки, OnMouseUp при ней не возникает.
В DFM у сетки вместо `OnClick = GridClickProc` теперь
`OnMouseUp = GridMouseUpProc`; GridClickProc удалён.

**2. Таблица рисовалась без строк (полоска заголовка у нижней кромки).**
В rev.3.3 DrawTable была переписана и из неё ВЫПАЛИ присваивания
`RowsThis := Cap; If R + RowsThis > gOutRows Then RowsThis := gOutRows - R;
If RowsThis <= 0 Then Break; TopY := BlkY0 + (RowsThis + 1) * gRH;`
- локальные RowsThis/TopY оставались нулями: ни одной строки данных,
шапка прилипала к нижней рамке (BlkY0 + 3.75 мм), вертикальные линии
шли в Y=0. Восстановлено из рабочей версии пользователя (d2b170f).

**3. Новый порядок блоков (ГОСТ, требование владельца).** Прежний порядок
(левые блоки от штампа, над штампом - последний) заменён на:
ПЕРВЫЙ блок - СРАЗУ НАД ШТАМПОМ (левый край = левый край штампа, низ блока =
верх основной надписи + зазор 2 мм); продолжение - слева от штампа, вплотную
справа налево, от нижней линии рамки листа вверх. ComputeLayout и DrawTable
согласованы: B=1 - над штампом (ёмкость gRowsAbove), B>=2 - левые
(ёмкость gRowsLeft). Сводка размещения: строка "над штампом" теперь первая.

**4. Высота штампа - настройка.** Шаблоны листов различаются (форма 1 -
55 мм). Новая необязательная строка ini: `StampHMM=` (мм; по умолчанию 55,
допуск 10..275). LoadSettings пересчитывает gY0 =
FRAME_BOTTOM_MM + StampHMM + STAMP_GAP_MM(2); SaveSettings пишет ключ.

**Урок по проверкам (дополнение):** после сплайсинга целой процедуры
проверять соседний комментарий-шапку: он может описывать УСТАРЕВШУЮ логику
(оставшийся комментарий над DrawTable говорил "затем блок над штампом").

**Статус:** исполнено; ожидает прогона 7: колесо не переключает флажки;
таблица - первый блок над штампом, перенос - слева от штампа снизу вверх;
в блоках - строки данных и заголовок; при отличии штампа шаблона задать
StampHMM в ini.

### Итог прогона 7 (2026-12-23): инверсия порядка заполнения (уточнение владельца)

Скриншот прогона 7 показал: геометрия исправна, но ПОРЯДОК ЗАПОЛНЕНИЯ
инвертирован - правый блок (над штампом) начинался с С1, а левый содержал
хвост. Требование владельца: ОСНОВНАЯ ЧАСТЬ (С1, С2, ...) - слева от штампа,
правый блок (ровно над штампом) - ПРОДОЛЖЕНИЕ.

Исправление (rev.3.5): в ComputeLayout левые блоки заполняются первыми
(первый блок - самый ЛЕВЫЙ, заполнение слева направо к штампу), над штампом -
последний блок с остатком строк. В DrawTable маппинг: B <= gLeftBlocks -
левые (x = StampLeftX - (gLeftBlocks - B + 1) * gW, низ - нижняя рамка),
B = gLeftBlocks + 1 - ровно над штампом (низ - верх основной надписи).
Позиции блоков не менялись (одобрены владельцем). Сводка: строка "слева от
штампа" снова первая. Тексты SumLeft/SumAbove обновлены (основная часть /
продолжение).

Симуляция раскладки (Python, без Altium): A3 гориз. 40 строк -> левый блок
C1..C37 (x=45..230мм, низ y=5мм) + над штампом C38..C40 (низ y=62мм);
A3 70 строк -> 37 + 29, дефицит 4; A4 гориз. -> только блок над штампом
(два блока 185 мм не помещаются), дефицит в сводке; A2 45 строк -> один
левый блок вплотную к штампу.

**Урок по требованиям (дополнение):** порядок заполнения и позиции блоков -
РАЗНЫЕ требования; уточнять, какая часть таблицы читается первой, а не только
где стоят блоки.

**Статус:** исполнено; ожидает прогона 8: левая таблица начинается с С1,
над штампом - последние строки.

### Итог прогона 8 (2026-12-23): распределение по правилам владельца (высота блока над штампом)

Скриншот прогона 7: порядок верный, но РАСПОЛОЖЕНИЕ неверное - при переполнении
левый блок раздувался на полную высоту, а над штампом оставался короткий хвост
(3 строки). Владелец сформулировал правила:
1) таблица влезает над штампом целиком - один блок над штампом;
2) не влезает - над штампом продолжение В ПОЛНУЮ ВЫСОТУ (от верха листа до
   штампа, gRowsAbove строк - ПОСЛЕДНИЕ строки перечня), а начало (С1..) -
   слева от штампа, от нижней рамки вверх, строк начала = остаток;
3) начало не влезает в один левый блок - добавляем левые блоки левее
   (читаются слева направо, последний вплотную к штампу); все левые блоки
   кроме последнего - полные. И так далее.

Исправление (rev.3.6): ComputeLayout - правило 1: gColumns=1, gLeftBlocks=0;
правила 2-3: Rest = Remaining - gRowsAbove, K = ceil(Rest/gRowsLeft) с
ограничением gLeftMax и MAX_COLUMNS-1, gColumns = K+1, дефицит = Rest -
K*gRowsLeft. DrawTable - левые блоки берут строки С НАЧАЛА (R = (B-1)*gRowsLeft,
обрезка по BeginRows), блок над штампом - ПОСЛЕДНИЕ строки (R = min(BeginRows,
gLeftBlocks*gRowsLeft), RowsThis <= gRowsAbove); накопление R убрано.
Позиции блоков не менялись. SumLeft/SumAbove переформулированы.

Симуляция (Python): A3 15 строк -> один блок над штампом; A3 40 -> левый
C1..C11 (низ у рамки) + над штампом C12..C40 в полную высоту; A3 66 -> левый
полный 37 + 29; A3 70 -> дефицит 4; A2 120 -> левый C1..C53 (полный) +
C54..C74 (остаток, у рамки) + над штампом C75..C120; A4 30 -> только над
штампом, дефицит 12.

**Урок по проверкам (дополнение):** количество присваиваний переменной в
правиле проверки считать ВМЕСТЕ с клампингом (If X < 0 Then X := 0) - иначе
ложный отказ уже после удачных правок.

**Статус:** исполнено; ожидает прогона 9: при переполнении блок над штампом
в полную высоту от верха листа до штампа, начало слева снизу = остаток строк.

### Итог прогона 9 (2026-12-24): пять доработок по картинке владельца

Картинка-мокап диалога: кнопка "Перегрузить" под формулой наименований и три
флажка внизу ("Читать обозначения с проекта", "Разместить на втором листе",
"Добавить наименования групп"); в панели "Выбранная строка" - флажок
"Добавить название по обозначению". Реализовано (rev.3.7):

1) НАЗВАНИЕ ПО ОБОЗНАЧЕНИЮ (флажок строки ChkRowName): к наименованию строки
   приписывается слово типа по буквенной части обозначения (таблица типов
   31 шт: R/RN -> Резистор, C -> Конденсатор, D/DA/DD -> Микросхема,
   VD -> Диод, VL -> Светодиод, VT -> Транзистор, XP -> Вилка, XS -> Гнездо,
   FU -> Предохранитель, SA/SB/SQ/Q/QF -> Выключатель/Кнопка, K/KL/KV ->
   Реле, T/TV -> Трансформатор, ...; неизвестный тип - без приписки).
   Если наименование уже начинается со слова типа - не дублируется
   ("Резистор С2-23В..." остаётся). Состояние - gPrefixD, сохраняется в ini
   (Prefix=), эффект виден в ячейке "Наименование" сразу после пересбора.

2) КНОПКА "ПЕРЕГРУЗИТЬ" (BtnRefresh, GrpCont): пересбор списка с нуля -
   CollectElements по формуле наименований + сортировка + группы + сетка;
   реакция на все флажки окна (объединение, проект, второй лист, группы).
   Правки ячеек при перегрузке сбрасываются (ожидаемо). Выделение
   восстанавливается по ключу строки.

3) ЧТЕНИЕ С ПРОЕКТА (ChkWholeProject, по умолчанию ВКЛЮЧЁН, ini WholeProject=):
   CollectElements -> CollectFromDoc по всем DM_Documents с Kind='SCH';
   закрытые листы открываются Client.OpenDocument('SCH', Path). Параметры
   SpecForEskd пишутся обратно ТОЛЬКО в текущий лист. Дубли обозначений
   между листами схлопываются (IndexOf). Нет проекта/ошибка - только текущий
   лист. DM-интерфейсы через Variant (не registered-типы DScript - шаблон
   SettingsFilePath).

4) ВТОРОЙ ЛИСТ (ChkSecondSheet, ini SecondSheet=): ComputeLayout -
   StampH := SECOND_SHEET_STAMP_MM = 15 (форма 2а по ГОСТ 2.104); gY0 и
   gRowsAbove пересчитаны от низкого штампа (A3: 35 строк над штампом вместо
   29). В координаты удаления добавлена линия 22 мм (формулы 2а) - таблица,
   построенная в режиме второго листа, удаляется и после снятия флажка.

5) НАЗВАНИЯ ГРУПП (ChkGroups, ini Groups=): перед каждой группой однотипных
   обозначений в список вставляется строка названия ("Резисторы",
   "Конденсаторы", ...); перед ней на листе - пустая строка (авто-флажок
   IsGapRow у строки названия, gViewFirst). Названия редактируются прямо в
   сетке (ReadNameEdits: RI<0 -> gGroupNames), сохраняются в ini
   (GroupName=R=Стабилизаторы) - искусственные группы. Названия и пустые
   строки участвуют в gOutRows и распределении по блокам. DrawTable не
   создаёт пустых текстов для групповых строк (проверка Des/Qty <> '').

Технические изменения: ReadNameEdits - накопление правок (IndexOf-замена
вместо дублей) + синхронизация gNames сразу (правки ячеек переживают
пересбор при переключении флажков); RebuildView - двухступенчатый (TempD..
-> gView* со вставкой групп); SyncRowPanel/ChkRowNameClick/BtnRefreshClick -
новые обработчики (DFM OnClick подтверждены); DFM: GrpRow 120px,
GrpCont 142px + BtnRefresh, три флажка (482/500/518), кнопки 548, форма 604px.
Слово-типы - встроенная локализация в ОБОИХ вариантах (Chr() и #-литералы)
+ lang.ini (68 новых ключей).

Симуляция (Python, 25 записей): 26 строк просмотра, 7 групп, 7 авто-пустых
строк; merge C1-C2/C8-C9 сохранён; префиксы без дублирования слова типа;
переименование группы KT -> "Стабилизаторы" читается из gGroupNames.

**Урок по интеграции (дополнение):** типы интерфейсов Altium (IDMProject и
пр.) не зарегистрированы в DScript - только через Variant с Try/Except;
ISch_* - registered, можно типизированно. Параметры компонентов чужих листов
не перезаписывать: только чтение (IsMain).

**Статус:** исполнено; ожидает прогона 10: проверить в Altium - флажок
"по обозначению" на реальных строках, перегрузка, сбор с многостраничного
проекта, низкий штамп, названия групп в таблице и их редактирование.

### Прогон 10 (2026-12-24): rev.3.7а - фикс "Undeclared identifier: DM_DocumentCount"

Ошибка при запуске v3.7 в Altium. Причина: Variant-позднее связывание не
работает с DM-интерфейсами - они не dual (нет IDispatch), движок не может
разрешить член даже на объекте в переменной, причём ошибка выскакивает
в диалог, НЕ глотаясь Try/Except. Урок прогона 9 ("DM через Variant")
ОШИБОЧЕН - исправлен.

Правильный подход: типизированные интерфейсы IProject и IDocument -
registered-типы DScript (шаблон из документации Altium):
  Proj := GetWorkspace.DM_FocusedProject;   { Proj : IProject }
  N := Proj.DM_DocumentCount;               { число документов проекта }
  Doc2 := Proj.DM_Documents(I);             { Doc2 : IDocument }
  Doc2.DM_DocumentKind = 'SCH';             { 'SCH'/'PCB'/'PCBLIB'/... }
  Doc2.DM_FullPath                          { полный путь файла }
Изменено: CollectElements (Proj : IProject, Doc2 : IDocument, If Proj = Nil
Then N := -1 - откат к текущему листу), SettingsFilePath (Proj : IProject -
Variant-вариант тихо падал и настройки всегда сохранялись рядом со схемой,
а не в каталоге проекта).

**Урок по интеграции (окончательный):** registered-типы DScript:
ISch_* (ISch_Document, ISch_Component...), IProject, IDocument, IWorkspace,
IClient, TStringList (через CreateObject). НЕ dual и недоступны скрипту:
прочие DM-*, внутренние интерфейсы. Variant-член вызывать нельзя -
"Undeclared identifier" вне зависимости от Try/Except. Raise в DelphiScript -
только с объектом-исключением (использовать флаги/Nil-проверки).

**Статус:** исполнено; ожидает прогона 11: повторить запуск в Altium -
сбор с проекта, сохранение настроек, остальные доработки прогона 9.

### Прогон 11 (2026-12-24): rev.3.7б - найдена настоящая причина ошибки

Скриншот показал: файл v3.7а (с IProject) был загружен, и ошибка
"Undeclared identifier: DM_DocumentCount" осталась. Значит DelphiScript
разрешает члены НА ЭТАПЕ КОМПИЛЯЦИИ, и в scriptable IProject этой версии
Altium просто НЕТ члена DM_DocumentCount.

Ground truth получен из полного списка scriptable API
(references/api/Other_Interfaces.md, 278 членов IProject, 183 члена
IDocument): у IProject перечисление документов - через
  DM_LogicalDocumentCount : Integer
  DM_LogicalDocuments(Index : Integer) : IDocument   { исходные листы }
  DM_PhysicalDocumentCount / DM_PhysicalDocuments    { экземпляры с каналами }
  DM_GeneratedDocumentCount / DM_GeneratedDocuments  { сгенерированные }
  DM_ProjectFullPath / DM_ProjectFileName : WideString
а у IDocument - DM_DocumentKind : WideString ('SCH'), DM_FullPath,
DM_FileName, DM_OwnerDocumentFullPath. Variant-vs-typed тут ни при чём:
члена DM_DocumentCount нет ни в каком виде.

Выбран LOGICAL вариант - по одному разу на каждый лист-источник (physical
повторял бы листы из повторных каналов repeat(), дубли отсекались бы
IndexOf, но лишние проходы). CollectElements: N := Proj.DM_LogicalDocumentCount;
Doc2 := Proj.DM_LogicalDocuments(I). Остальное без изменений (Kind = 'SCH',
GetSchDocumentByPath, Client.OpenDocument для закрытых листов, откат к
текущему листу при Proj = Nil).

**Урок по интеграции (окончательный, замена прежних):** 1) DelphiScript
разрешает члены на этапе компиляции - несуществующий член НЕ ловится
Try/Except, нужен правильный член. 2) Перечисление документов проекта:
IProject.DM_LogicalDocumentCount/DM_LogicalDocuments - НЕ DM_DocumentCount.
3) Внутренняя документация Altium (DM_DocumentCount) описывает не-scriptable
API; сверять члены только со scriptable-списками. 4) DM-слой фрагментарен
по версиям AD (eevblog: "DM is design manager, legacy from 15.xx").

**Статус:** исполнено; ожидает прогона 12: компиляция и запуск в Altium -
сбор с проекта, настройки, доработки прогона 9.
