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
| uses | НЕ использовать | все модули уже доступны хосту |
| параметры по умолчанию procedure Foo(a: Integer = 0) | запрещено | передавать явно |
| for x in y do | запрещено | for i := 0 to N-1 do |
| generics, TObjectList<T> | запрещено | TStringList, параллельные массивы |
| объявления своих классов/интерфейсов/записей | запрещено | процедуры + TStringList |
| динамические массивы Array Of T + SetLength | РИСК (в части сборок падает) | статический Array[0..N] Of Variant или TStringList |
| overload, inline, анонимные методы | запрещено | отдельные имена процедур |
| Try/Finally, Try/Except, Break, Continue, Inc/Dec | поддерживаются | — |
| String[i] (1-базная), Ord, Chr, Copy, Pos, Trim, UpperCase, IntToStr, StrToIntDef, FloatToStr, Format | поддерживаются | — |
| вызов Run Xxx; вне процедуры | запрещено (синтаксическая ошибка) | удалять такие строки |
| процедуры без параметров | видны в диалоге Run Script; с параметрами — НЕ видны | точка входа всегда без параметров |

## 3. Главный принцип (объясняет все «странные» ошибки)

**DelphiScript проверяет члены типизированных интерфейсов при компиляции.**
Если у ISch_Document нет свойства CurrentSheet — ошибка
«Undeclared identifier: CurrentSheet» возникает ДО запуска, и Try/Except
вокруг неё не помогает.

Следствия:
1. Любой «предположительный» API в коде = блок компиляции всей единицы.
2. Try/Except защищает только ошибки ВРЕМЕНИ выполнения.
3. Для сомнительного члена — промежуточная Variant-переменная (позднее
   связывание, ошибка перехватывается):

```pascal
Var V : Variant;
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
| линия | ISch_Line, eLine, Location/Corner | IPCB_Track, eTrackObject, X1/Y1/X2/Y2 |
| фабрика | SchServer.SchObjectFactory | PCBServer.PCBObjectFactory |
| уведомление | SchServer.RobotManager.SendMessage | PCBServer.SendMessageToRobots |
| текст | ISch_Text / ISch_Label, eText / eLabel | IPCB_Text, eTextObject |

ISch_Track и eTrack в схемном API НЕ существуют — это часть PCB-словаря.

## 5. Конкретные ошибки по файлам (патч-лист)

### 5.1 Perechen_Elementov.pas — не компилируется
| Место | Было | Стало | Основание |
|---|---|---|---|
| Var блока DrawLine | Line : ISch_Track; | Line : ISch_Line; | ISch_Track не существует в SCH API |
| DrawLine | SchObjectFactory(eTrack, ...) | eLine | там же |
| DrawLine | Line.X1 := X1; ... Line.Y2 := Y2; | Line.Location := Point(X1,Y1); Line.Corner := Point(X2,Y2); | офиц. пример |
| DrawLine | Line.LineWidth := LINE_WIDTH_MILS; (число) | Line.LineWidth := eSmall; | LineWidth — перечисление |
| DrawText | T.X := X; T.Y := Y; (фолбэк) | убрать фолбэк, оставить T.Location := Point(X, Y); | фолбэк всё равно компилируется раньше |
| DrawText | T.TextString (фолбэк) | убрать, оставить T.Text | |
| главный Var | Des, Spec : Array Of String + SetLength | TStringList (шаблон SpecForEskd.pas) | риск динамических массивов |
| CreatePartsList | Client.ShowDocument(SchDoc); | удалить строку | тип аргумента не совпадает |
| CreatePartsList | Client.SendMessage('SCH:Document','Action=Save',255,...) | SaveCurrentSheet из SpecForEskd.pas (патчем) | сомнительный вызов |
| CreatePartsList | SchDoc.GraphicallyInvalid := True; | SchDoc.GraphicallyInvalidate; | опечатка |
| CreatePartsList | PreProcess вне Try, PostProcess без пары | обернуть PreProcess…PostProcess в Try/Finally | парность |

### 5.2 SpecForEskd.pas (главная) — риски компиляции
| Место | Было | Стало |
|---|---|---|
| AddParamToComp | Param.ParamType := eParameterType_String; | удалить строку |
| AddParamToComp | Param.ReadOnlyState := eReadOnly_None; | удалить строку |
| GenerateElementList | If gDoc.ObjectID <> eSheet Then ... | удалить проверку (или через Variant) |
| CollectElements и др. | Iter.SetState_IterationDepth(eIterateFirstLevel); | удалить строку |
| FindOldTableTop | Min(...), Max(...) | если компилятор не знает Min/Max — заменить на If-выражения |
| AddTableText | Lbl.Justification := Justif; (Integer) | имена значений eJustify_* проверить автодополнением |

### 5.3 ESKD_ElementList.pas — не компилируется
| Место | Было | Стало |
|---|---|---|
| Const | НЕТ TABLE_TOP_MM | добавить TABLE_TOP_MM = 292; (уточнить у владельца) |
| главный блок | SCHServer.GetCurrentSheetDocument | SchServer.GetCurrentSchDocument |
| ProcessComponent | Txt := TrimStr(Comp.CurrentFootprint); | Txt := ReadParamText(Comp, 'Footprint'); |
| WriteSpecParam | SCHServer.CreateObject(eParameter) | SchServer.SchObjectFactory(eParameter, eCreate_Default) |
| WriteSpecParam | P.Hidden := True; | P.IsHidden := True; (проверить автодополнением) |
| DrawLine/DrawCellText | ...I_SchObjectId); | ...I_ObjectAddress); |
| DrawCellText | T.FontName := FONT_NAME; T.Size := TextH; | FontID через SchServer.FontManager.GetFontID(...) + T.FontId; Size — проверить |
| DrawCellText | Justify_CenterCenter / Justify_CenterLeft | схемные имена вида eJustify_* — проверить автодополнением |
| финал | Doc.DM_Save; | [VERIFY] — если нет, удалить (сохранение через SaveCurrentSheet) |

### 5.4 GostElementList.pas — риски (уже в Windows-1251)
| Место | Было | Стало |
|---|---|---|
| Var | SchFontMgr ; (без типа) | SchFontMgr : Variant; |
| шаг 6 | Sheet.SheetYSize | Sheet.SheetSizeY |
| CellText | Lb.Justification := eJustify_Center; | [VERIFY] имя значения |
| итераторы | MkSet(eComponent) | для единообразия MkSet(eSchComponent) (оба встречаются; проверить оба автодополнением) |

### 5.5 Общее для всех
- UTF-8 файлы (SpecForEskd, Perechen_Elementov, ESKD_ElementList) перед запуском
  конвертировать в ANSI Windows-1251: Notepad++ → Кодировки → Преобразовать в ANSI.
- Запуск только через процедуры БЕЗ параметров.
- Если компилятор ругнётся на ShowError/ShowInfo/ShowWarning (в TR0120 они есть,
  но в конкретной сборке могут отсутствовать) — заменить на ShowMessage патчем.

## 6. Кодировка: как отличить проблему кодировки от ошибки кода

| Симптом в Messages | Причина |
|---|---|
| ошибка на строке 1 или «invalid character» на строках с русским текстом | файл не ANSI (UTF-8/BOM) — конвертировать |
| кракозябры в ДИАЛОГАХ/таблице после запуска | строки скомпилировались, но файл был не 1251 — перекодировать и перезапустить |
| Undeclared identifier на обычной латинской строке | несуществующий API или не объявленная константа — см. §5 |

## 7. Протокол поэтапной отладки (выполняется в порядке этапов)

Этап 0 — окружение. Создать отдельный файл Test00.pas (только этот код):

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

Этап 3 — проба линии: создать одну ISch_Line по шаблону из ALGORITHM.md §7;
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