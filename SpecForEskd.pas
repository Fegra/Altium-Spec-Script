{==============================================================================}
{  ПЕРЕЧЕНЬ ЭЛЕМЕНТОВ ПО ЕСКД ДЛЯ ALTIUM DESIGNER                              }
{                                                                              }
{  Формирует на текущем листе принципиальной схемы таблицу "Перечень           }
{  элементов" по ЕСКД (ГОСТ 2.702) - именно перечень элементов, а НЕ           }
{  "Спецификацию".                                                             }
{                                                                              }
{  Проверено на Altium Designer 21.8.1. Язык - DelphiScript (.pas).            }
{  Ревизия 2026-12-21: исправлена ошибка "Undeclared identifier: Clear" -      }
{  списки TStringList создаются через CreateObject при каждом запуске;         }
{  выравнивание ячеек - через Boolean и константы eJustify_Center /            }
{  eJustify_CenterLeft; убраны спорные члены LineStyle и SetModified.          }
{  Ревизия 2 (прогон 2): eJustify_CenterCenter в этой сборке НЕ существует -   }
{  вернули eJustify_Center (он компилировался ещё в исходной версии).          }
{  Ревизия 3 (v2.0, 2026-12-21): диалоги настроек и умное размещение.          }
{   - размер листа читается из документа (GetState_SheetSizeX/Y), число        }
{     записей и колонок считается ДО отрисовки;                                }
{   - выбор шрифта и кегля в диалоге;                                          }
{   - шаблон наименования "#Параметр#" -> запись в параметр SpecForEskd;       }
{   - окно редактирования названий по одному (запись в SpecForEskd);           }
{   - объединение одинаковых последовательных обозначений (R1-R3)              }
{     с согласованием каждого объединения в диалоге;                           }
{   - колонки перечня над основной надписью справа налево; если места нет -    }
{     сводка с инструкцией по продолжению на новом листе (любого формата);     }
{   - предпросмотр: сводка до отрисовки + предложение отката после;            }
{   - строка заголовков печатается вверху КАЖДОЙ колонки;                      }
{   - таблица рисуется в конце, после сбора данных и всех диалогов.            }
{                                                                              }
{  ЗАПУСК:                                                                     }
{    1. Файл в репозитории хранится в кодировке UTF-8. Перед запуском          }
{       в Altium преобразуйте его в ANSI (Windows-1251):                       }
{       Notepad++: Кодировки -> Преобразовать в ANSI-кодировку;                }
{       либо PowerShell (см. README.md).                                       }
{    2. В Altium: File -> Open -> файл скрипта, затем DXP -> Run Script        }
{       и выберите процедуру GenerateElementList.                              }
{                                                                              }
{  ЧТО ДЕЛАЕТ:                                                                 }
{    - Читает у каждого компонента листа параметр SpecForEskd; если его нет,   }
{      берёт наименование по цепочке Value -> Footprint -> позиционное         }
{      обозначение (Designator) и ЗАПИСЫВАЕТ результат в скрытый параметр      }
{      SpecForEskd. При повторном запуске используется уже записанный          }
{      SpecForEskd.                                                            }
{    - Строит таблицу шириной 185 мм, высота строки и строки заголовков -      }
{      7,5 мм, графы: "Поз. обозначение" (20 мм), "Наименование" (130 мм),     }
{      "Кол." (10 мм), "Примечание" (25 мм).                                   }
{    - Таблица ставится над основной надписью; колонки добавляются справа      }
{      налево; размер листа читается из документа, записи и колонки            }
{      считаются заранее; строка заголовков - верхняя в каждой колонке.        }
{    - Записи сортируются по позиционным обозначениям: сначала буквенная       }
{      часть, затем номер (C1, C2, ..., C10, DA1, ...). Одинаковые             }
{      обозначения частей многотранзисторных компонентов (U1A, U1B) даёт       }
{      одну строку. Кол. всегда 1.                                             }
{    - Удаляет таблицу, построенную предыдущим запуском (если её не            }
{      перемещали вручную), и сохраняет документ.                              }
{                                                                              }
{  НАСТРОЙКА - см. константы ниже (положение таблицы, шрифт, кодировка).       }
{==============================================================================}

Const
    { --- размеры таблицы, мм --- }
    TABLE_WIDTH_MM  = 185;    { общая ширина таблицы (А4 вертикальный: 210 - 20 - 5) }
    ROW_HEIGHT_MM   = 7.5;    { высота строки и строки заголовков }
    COL_POZO_MM     = 20;     { графа "Поз. обозначение" }
    COL_QTY_MM      = 10;     { графа "Кол." }
    COL_PRIM_MM     = 25;     { графа "Примечание"; "Наименование" - остаток = 130 мм }

    { --- положение таблицы, мм (от начала координат листа - его левого нижнего угла) --- }
    X_LEFT_MM       = 20;     { левая граница рамки (ГОСТ 2.104, А4 вертикальный) }
    Y_BOTTOM_MM     = 72;     { низ таблицы: верх штампа (5 + 55 = 60 мм) + зазор 12 мм (ГОСТ 2.702) }

    TEXT_INDENT_MM  = 1.5;    { отступ текста "Наименование" от левой границы графы }

    { --- шрифт текста таблицы --- }
    FONT_NAME       = 'GOST type A';  { чертёжный шрифт; если не установлен - укажите свой }
    FONT_SIZE       = 7;              { размер в пунктах: 7 пт ~ 2,5 мм по ГОСТ 2.304 }
    FONT_BOLD       = False;
    FONT_ITALIC     = False;
    FONT_UNDERLINE  = False;

    { --- поведение --- }
    AUTO_DELETE_OLD = True;   { True: удалять прежнюю таблицу перед построением }
    PARAM_NAME      = 'SpecForEskd';

    { --- размещение по листу (v2.0) --- }
    SHEET_MARGIN_MM = 5;      { отступ рамки листа от края (ГОСТ 2.104) }
    MAX_COLUMNS     = 4;      { максимум колонок перечня на одном листе }
    FALLBACK_W_MM   = 210;    { размеры по умолчанию (A4 вертикальный),      }
    FALLBACK_H_MM   = 297;    { если размер листа прочитать не удалось       }

Var
    gDoc         : ISch_Document;
    gDesignators : TStringList;   { позиционные обозначения (записи) }
    gNames       : TStringList;   { наименования (записи) }
    gX0, gY0     : Integer;       { нижний левый угол таблицы, в координатах Altium }
    gW, gRH      : Integer;       { ширина таблицы, высота строки }
    gColPozo     : Integer;
    gColName     : Integer;
    gColQty      : Integer;
    gColPrim     : Integer;
    gIndent      : Integer;
    gEps         : Integer;       { допуск при поиске прежней таблицы }
    gFontID      : Integer;
    gRemoved     : Integer;       { сколько объектов удалено при очистке }

    { --- состояние v2.0 --- }
    gFontName    : String;        { имя шрифта из диалога }
    gFontSize    : Integer;       { кегль из диалога }
    gSheetWMM    : Integer;       { ширина листа, мм }
    gSheetHMM    : Integer;       { высота листа, мм }
    gRowsPerCol  : Integer;       { записей в одной колонке (без строки заголовков) }
    gColumns     : Integer;       { колонок на этом листе }
    gWAll        : Integer;       { ширина всех колонок текущего построения }
    gX0Rem       : Integer;       { левый край зоны удаления прежней таблицы }
    gWAllRem     : Integer;       { ширина зоны удаления (все колонки всех прогонов) }
    gNameTemplate : String;       { шаблон наименования #Параметр# ('' - старая цепочка) }
    gFirstRecord : Integer;       { номер первой записи (продолжение на новом листе) }
    gMergeCount  : Integer;       { сколько объединений сделано }
    gDeficit     : Integer;       { сколько записей не помещается на листе }
    gCancelled   : Boolean;       { отмена после предпросмотра }
    gUsePreview  : Boolean;       { предпросмотр включён }
    gDoMerge     : Boolean;       { объединять последовательные обозначения }
    gEditMode    : Boolean;       { редактировать названия по одному }
    gMergedD     : TStringList;   { обозначения после объединения }
    gMergedN     : TStringList;   { наименования после объединения }
    gMergedQ     : TStringList;   { количество в строке }
    gEditedD     : TStringList;   { отредактированные обозначения }
    gEditedN     : TStringList;   { отредактированные наименования }

{------------------------------------------------------------------------------}
{ Служебные функции                                                            }
{------------------------------------------------------------------------------}

{ Миллиметры -> координаты Altium (через милы: 1 мм = 39,37 мил) }
Function MM2Coord(MM : Double) : Integer;
Begin
    Result := MilsToCoord(Round(MM * 39.37));
End;

{ Сравнение строк без учёта регистра (латиница) }
Function EqualsNoCase(A, B : String) : Boolean;
Begin
    Result := UpperCase(A) = UpperCase(B);
End;

{ Меньшее/большее из двух целых (свои - чтобы не зависеть от Min/Max) }
Function MinI(A, B : Integer) : Integer;
Begin
    If A < B Then Result := A Else Result := B;
End;

Function MaxI(A, B : Integer) : Integer;
Begin
    If A > B Then Result := A Else Result := B;
End;

{ Разбор позиционного обозначения: буквенная часть + номер (C10 -> 'C', 10) }
Procedure ParseDesignator(Des : String; Var Prefix : String; Var Number : Integer);
Var I, L : Integer;
    Ch   : String;
Begin
    Prefix := '';
    Number := 0;
    L := Length(Des);
    I := 1;
    While I <= L Do
    Begin
        Ch := Copy(Des, I, 1);
        If Pos(Ch, '0123456789') > 0 Then Break;
        Prefix := Prefix + Ch;
        Inc(I);
    End;
    While I <= L Do
    Begin
        Ch := Copy(Des, I, 1);
        If Pos(Ch, '0123456789') = 0 Then Break;
        Number := Number * 10 + StrToInt(Ch);
        Inc(I);
    End;
End;

{ Сравнение буквенных частей обозначений }
Function ComparePrefix(A, B : String) : Integer;
Var I, N : Integer;
    CA, CB : String;
Begin
    Result := 0;
    N := Length(A);
    If Length(B) < N Then N := Length(B);
    I := 1;
    While (Result = 0) And (I <= N) Do
    Begin
        CA := UpperCase(Copy(A, I, 1));
        CB := UpperCase(Copy(B, I, 1));
        If CA < CB Then Result := -1
        Else If CA > CB Then Result := 1;
        Inc(I);
    End;
    If Result = 0 Then
    Begin
        If Length(A) < Length(B) Then Result := -1
        Else If Length(A) > Length(B) Then Result := 1;
    End;
End;

{ Сравнение двух записей: буквенная часть, затем номер, затем строка целиком }
Function CompareElements(D1, D2 : String) : Integer;
Var P1, P2 : String;
    N1, N2 : Integer;
Begin
    ParseDesignator(D1, P1, N1);
    ParseDesignator(D2, P2, N2);
    Result := ComparePrefix(P1, P2);
    If Result = 0 Then
    Begin
        If N1 < N2 Then Result := -1
        Else If N1 > N2 Then Result := 1
        Else
        Begin
            If D1 < D2 Then Result := -1
            Else If D1 > D2 Then Result := 1
            Else Result := 0;
        End;
    End;
End;

{------------------------------------------------------------------------------}
{ Параметры компонентов                                                        }
{------------------------------------------------------------------------------}

{ Текст параметра ParamName у компонента; '' если параметра нет }
Function GetComponentParamText(Comp : ISch_Component; ParamName : String) : String;
Var Iter  : ISch_Iterator;
    Param : ISch_Parameter;
Begin
    Result := '';
    Iter := Comp.SchIterator_Create;
    If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eParameter));
    Try
        Param := Iter.FirstSchObject;
        While Param <> Nil Do
        Begin
            If EqualsNoCase(Param.Name, ParamName) Then
            Begin
                Result := Param.Text;
                Break;
            End;
            Param := Iter.NextSchObject;
        End;
    Finally
        Comp.SchIterator_Destroy(Iter);
    End;
End;

{ Добавляет компоненту скрытый параметр и регистрирует его в системе отмены }
Procedure AddParamToComp(Comp : ISch_Component; ParamName, ParamValue : String);
Var Param : ISch_Parameter;
Begin
    Param := SchServer.SchObjectFactory(eParameter, eCreate_Default);
    If Param = Nil Then Exit;
    Param.Name         := ParamName;
    Param.Text         := ParamValue;
    Param.ParamType    := eParameterType_String;
    Param.ReadOnlyState := eReadOnly_None;
    Param.IsHidden     := True;
    Comp.AddSchObject(Param);
    SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast,
                                       SCHM_PrimitiveRegistration, Param.I_ObjectAddress);
End;

{------------------------------------------------------------------------------}
{ Сбор и сортировка данных                                                     }
{------------------------------------------------------------------------------}

{ Геометрия таблицы в координатах Altium }
Procedure ComputeGeometry(Dummy : Integer);
Begin
    gW       := MM2Coord(TABLE_WIDTH_MM);
    gRH      := MM2Coord(ROW_HEIGHT_MM);
    gX0      := MM2Coord(X_LEFT_MM);
    gY0      := MM2Coord(Y_BOTTOM_MM);
    gColPozo := MM2Coord(COL_POZO_MM);
    gColQty  := MM2Coord(COL_QTY_MM);
    gColPrim := MM2Coord(COL_PRIM_MM);
    gColName := gW - gColPozo - gColQty - gColPrim;
    gIndent  := MM2Coord(TEXT_INDENT_MM);
    gEps     := MM2Coord(1.0);
    { зона удаления прежней таблицы: уточняется в ComputeLayout под все колонки }
    gX0Rem   := gX0;
    gWAllRem := gW;
End;

{ Сбор компонентов листа: чтение SpecForEskd / Value / Footprint, запись обратно }
Procedure CollectElements(Dummy : Integer);
Var Iter     : ISch_Iterator;
    Comp     : ISch_Component;
    Des, Spec, Val, Fp, NameStr : String;
Begin
    { Списки создаём заново при каждом запуске. В DelphiScript скриптовые
      классы создаются ТОЛЬКО через CreateObject: TStringList.Create даёт
      объект, чьи методы движок не находит ("Undeclared identifier: Clear").
      Метод Clear у скриптового TStringList недоступен - очистка не нужна:
      новый пустой список заменяет старый. }
    gDesignators := CreateObject(TStringList);
    gNames       := CreateObject(TStringList);

    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
    Iter.SetState_IterationDepth(eIterateFirstLevel);
    Iter.AddFilter_ObjectSet(MkSet(eSchComponent));
    Try
        Comp := Iter.FirstSchObject;
        While Comp <> Nil Do
        Begin
            Des := '';
            If Comp.Designator <> Nil Then Des := Comp.Designator.Text;
            Des := Trim(Des);

            If Des <> '' Then
            Begin
                Spec := GetComponentParamText(Comp, PARAM_NAME);
                If gNameTemplate <> '' Then
                Begin
                    { режим формулы: наименование собирается из параметров компонента }
                    NameStr := ExpandNameTemplate(Comp, gNameTemplate);
                    If NameStr = '' Then
                    Begin
                        If Trim(Spec) <> '' Then NameStr := Spec
                        Else
                        Begin
                            Val := Trim(GetComponentParamText(Comp, 'Value'));
                            Fp  := Trim(GetComponentParamText(Comp, 'Footprint'));
                            If Val <> '' Then NameStr := Val
                            Else If Fp <> '' Then NameStr := Fp
                            Else NameStr := Des;
                        End;
                    End;
                    SetComponentParam(Comp, PARAM_NAME, NameStr);
                End
                Else If Trim(Spec) = '' Then
                Begin
                    { параметра нет: выбираем наименование по цепочке и записываем его }
                    Val := Trim(GetComponentParamText(Comp, 'Value'));
                    Fp  := Trim(GetComponentParamText(Comp, 'Footprint'));
                    If Val <> '' Then NameStr := Val
                    Else If Fp <> '' Then NameStr := Fp
                    Else NameStr := Des;
                    AddParamToComp(Comp, PARAM_NAME, NameStr);
                End
                Else
                    NameStr := Spec;

                { части одного многотранзисторного компонента (U1A, U1B) дают одну строку }
                If gDesignators.IndexOf(Des) < 0 Then
                Begin
                    gDesignators.Add(Des);
                    gNames.Add(NameStr);
                End;
            End;
            Comp := Iter.NextSchObject;
        End;
    Finally
        gDoc.SchIterator_Destroy(Iter);
    End;
End;

{ Сортировка записей по позиционным обозначениям (вставками) }
Procedure SortElements(Dummy : Integer);
Var I, J : Integer;
    TD, TN : String;
Begin
    I := 1;
    While I <= gDesignators.Count - 1 Do
    Begin
        TD := gDesignators.Strings[I];
        TN := gNames.Strings[I];
        J := I - 1;
        While J >= 0 Do
        Begin
            If CompareElements(gDesignators.Strings[J], TD) <= 0 Then Break;
            gDesignators.Strings[J + 1] := gDesignators.Strings[J];
            gNames.Strings[J + 1] := gNames.Strings[J];
            Dec(J);
        End;
        gDesignators.Strings[J + 1] := TD;
        gNames.Strings[J + 1] := TN;
        Inc(I);
    End;
End;

{------------------------------------------------------------------------------}
{ Процедуры v2.0: формула наименований, диалоги, редактирование названий,      }
{ объединение обозначений, расчёт размещения по размеру листа, предпросмотр    }
{------------------------------------------------------------------------------}

{ Сборка наименования по шаблону: #ИмяПараметра# заменяется значением
  параметра компонента; специмя #Designator# - позиционное обозначение. }
Function ExpandNameTemplate(Comp : ISch_Component; Template : String) : String;
Var OutS, Param, Val : String;
    I, Start : Integer;
Begin
    Result := '';
    OutS := '';
    I := 1;
    While I <= Length(Template) Do
    Begin
        If Copy(Template, I, 1) = '#' Then
        Begin
            Start := I + 1;
            I := Start;
            Param := '';
            While (I <= Length(Template)) And (Copy(Template, I, 1) <> '#') Do
                Inc(I);
            Param := Copy(Template, Start, I - Start);
            If Copy(Template, I, 1) = '#' Then Inc(I);
            If EqualsNoCase(Param, 'Designator') Then
            Begin
                If Comp.Designator <> Nil Then OutS := OutS + Comp.Designator.Text;
            End
            Else
            Begin
                Val := GetComponentParamText(Comp, Param);
                OutS := OutS + Val;
            End;
        End
        Else
        Begin
            OutS := OutS + Copy(Template, I, 1);
            Inc(I);
        End;
    End;
    Result := Trim(OutS);
End;

{ Запись значения в параметр компонента: обновляет существующий параметр,
  иначе добавляет новый через AddParamToComp }
Procedure SetComponentParam(Comp : ISch_Component; ParamName, ParamValue : String);
Var Iter  : ISch_Iterator;
    Param : ISch_Parameter;
    Found : Boolean;
Begin
    Found := False;
    Iter := Comp.SchIterator_Create;
    If Iter = Nil Then
    Begin
        AddParamToComp(Comp, ParamName, ParamValue);
        Exit;
    End;
    Try
        Iter.AddFilter_ObjectSet(MkSet(eParameter));
        Param := Iter.FirstSchObject;
        While Param <> Nil Do
        Begin
            If EqualsNoCase(Param.Name, ParamName) Then
            Begin
                Param.Text := ParamValue;
                Found := True;
                Break;
            End;
            Param := Iter.NextSchObject;
        End;
    Finally
        Comp.SchIterator_Destroy(Iter);
    End;
    If Not Found Then AddParamToComp(Comp, ParamName, ParamValue);
End;

{ Размеры листа в мм. GetState_SheetSizeY - проверенный шаблон из рабочего
  скрипта CreateTableOfContents (Altium-Designer-addons); GetState_SheetSizeX -
  парный член того же интерфейса. }
Procedure ReadSheetSize(Dummy : Integer);
Begin
    gSheetWMM := 0;
    gSheetHMM := 0;
    gSheetHMM := Round(CoordToMils(gDoc.GetState_SheetSizeY) / 39.37);
    gSheetWMM := Round(CoordToMils(gDoc.GetState_SheetSizeX) / 39.37);
End;

{ Диалог выбора шрифта. FontManager.GetFontID - проверенный шаблон. }
Procedure AskFont(Dummy : Integer);
Var S : String;
Begin
    gFontName := FONT_NAME;
    gFontSize := FONT_SIZE;
    S := gFontName;
    If ThemedInputQuery('Перечень элементов (1/3): шрифт',
        'Название чертёжного шрифта (должен быть установлен в Windows):', S) Then
        If Trim(S) <> '' Then gFontName := Trim(S);
    S := IntToStr(gFontSize);
    If ThemedInputQuery('Перечень элементов (1/3): размер шрифта',
        'Кегль в пунктах (по ГОСТ 2.304 обычно 5-7):', S) Then
        If StrToIntDef(Trim(S), gFontSize) > 0 Then
            gFontSize := StrToIntDef(Trim(S), gFontSize);
    gFontID := SchServer.FontManager.GetFontID(gFontSize, 0, False, False, False, False, gFontName);
End;

{ Диалоги настроек: формула наименований, продолжение на новом листе,
  редактирование названий, объединение обозначений, предпросмотр }
Procedure AskOptions(Dummy : Integer);
Var S : String;
Begin
    gNameTemplate := '';
    gEditMode     := False;
    gDoMerge      := True;
    gUsePreview   := True;
    gFirstRecord  := 1;
    { пустые списки правок - чтобы Count был безопасен, если редактирование выключено }
    gEditedD := CreateObject(TStringList);
    gEditedN := CreateObject(TStringList);

    S := '';
    If ThemedInputQuery('Перечень элементов (2/3): формула наименований',
        'Шаблон: #ИмяПараметра#, пример: #Comment# #Value#' + #13#10 +
        '(пусто - прежняя цепочка Value -> Footprint -> Designator):', S) Then
        gNameTemplate := Trim(S);

    S := '';
    If ThemedInputQuery('Перечень элементов (2/3): продолжение',
        'Если этот лист - продолжение перечня, введите номер ПЕРВОЙ записи этого листа.' + #13#10 +
        'Пусто - размещать с первой:', S) Then
        If StrToIntDef(Trim(S), 0) > 0 Then gFirstRecord := StrToIntDef(Trim(S), 1);

    S := '1';
    If ThemedInputQuery('Перечень элементов (2/3): названия по одному',
        'Показывать окно редактирования названия для каждого элемента? (1 - да, 0 - нет):', S) Then
        gEditMode := Trim(S) = '1';

    S := '1';
    If ThemedInputQuery('Перечень элементов (2/3): объединение обозначений',
        'Объединять одинаковые последовательные обозначения (R1-R3) с согласованием? (1 - да, 0 - нет):', S) Then
        gDoMerge := Trim(S) = '1';

    S := '1';
    If ThemedInputQuery('Перечень элементов (3/3): предпросмотр',
        'Показать сводку размещения перед отрисовкой? (1 - да, 0 - нет):', S) Then
        gUsePreview := Trim(S) = '1';
End;

{ Окно редактирования названия каждого элемента (запись в SpecForEskd).
  Отмена (Esc) завершает редактирование; введённые значения применяются. }
Procedure EditNames(Dummy : Integer);
Var I : Integer;
    S : String;
Begin
    gEditedD := CreateObject(TStringList);
    gEditedN := CreateObject(TStringList);
    I := gFirstRecord - 1;
    While I <= gDesignators.Count - 1 Do
    Begin
        S := gNames.Strings[I];
        If Not ThemedInputQuery('Названия: ' + gDesignators.Strings[I] + ' (' +
            IntToStr(I + 1) + ' из ' + IntToStr(gDesignators.Count) + ')',
            'Наименование для параметра ' + PARAM_NAME + ' (Отмена - закончить):', S) Then Break;
        If Trim(S) <> '' Then
        Begin
            gEditedD.Add(gDesignators.Strings[I]);
            gEditedN.Add(Trim(S));
        End;
        Inc(I);
    End;
End;

{ Запись отредактированных названий в параметры компонентов }
Procedure ApplyEditedNames(Dummy : Integer);
Var Iter : ISch_Iterator;
    Comp : ISch_Component;
    Des  : String;
    Idx  : Integer;
Begin
    If gEditedD.Count = 0 Then Exit;
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
    Iter.SetState_IterationDepth(eIterateFirstLevel);
    Iter.AddFilter_ObjectSet(MkSet(eSchComponent));
    Try
        Comp := Iter.FirstSchObject;
        While Comp <> Nil Do
        Begin
            Des := '';
            If Comp.Designator <> Nil Then Des := Trim(Comp.Designator.Text);
            If Des <> '' Then
            Begin
                Idx := gEditedD.IndexOf(Des);
                If Idx >= 0 Then
                    SetComponentParam(Comp, PARAM_NAME, gEditedN.Strings[Idx]);
            End;
            Comp := Iter.NextSchObject;
        End;
    Finally
        gDoc.SchIterator_Destroy(Iter);
    End;
End;

{ Объединение записей с одинаковыми обозначениями, идущими последовательно
  (одна буквенная часть, номера подряд, одно наименование).
  Каждое объединение согласуется в диалоге; Отмена - оставить по одной строке. }
Procedure BuildMergedRows(Dummy : Integer);
Var I, J, Q, Num, NNum : Integer;
    Des, Pfx, NPfx, Proposed, RangeStr : String;
Begin
    gMergedD := CreateObject(TStringList);
    gMergedN := CreateObject(TStringList);
    gMergedQ := CreateObject(TStringList);
    gMergeCount := 0;

    I := gFirstRecord - 1;
    While I <= gDesignators.Count - 1 Do
    Begin
        Des := gDesignators.Strings[I];
        ParseDesignator(Des, Pfx, Num);
        Q := 1;
        While I + Q <= gDesignators.Count - 1 Do
        Begin
            ParseDesignator(gDesignators.Strings[I + Q], NPfx, NNum);
            If (ComparePrefix(Pfx, NPfx) <> 0) Or (NNum <> Num + Q) Or
               (gNames.Strings[I + Q] <> gNames.Strings[I]) Then Break;
            Inc(Q);
        End;
        If gDoMerge And (Q > 1) Then
        Begin
            RangeStr  := Pfx + IntToStr(Num) + ' - ' + Pfx + IntToStr(Num + Q - 1);
            Proposed  := Pfx + IntToStr(Num) + '-' + Pfx + IntToStr(Num + Q - 1);
            If ThemedInputQuery('Объединение обозначений',
                'Записи ' + RangeStr + ' идут последовательно с одним наименованием.' + #13#10 +
                'Наименование: ' + gNames.Strings[I] + #13#10 +
                'Обозначение в перечне (Отмена - не объединять):', Proposed) Then
            Begin
                gMergedD.Add(Proposed);
                gMergedN.Add(gNames.Strings[I]);
                gMergedQ.Add(IntToStr(Q));
                Inc(gMergeCount);
                Inc(I, Q);
                Continue;
            End;
        End;
        For J := 0 To Q - 1 Do
        Begin
            gMergedD.Add(gDesignators.Strings[I + J]);
            gMergedN.Add(gNames.Strings[I + J]);
            gMergedQ.Add('1');
        End;
        Inc(I, Q);
    End;
End;

{ Расчёт размещения: размер листа, строк в колонке, число колонок, позиция.
  Колонки ставятся над основной надписью справа налево (правая колонка
  упирается в рамку, каждая следующая - левее). }
Procedure ComputeLayout(Dummy : Integer);
Var AvailTopMM, RowH10, ColsFit : Integer;
Begin
    ReadSheetSize(0);
    If (gSheetWMM <= 0) Or (gSheetHMM <= 0) Then
    Begin
        gSheetWMM := FALLBACK_W_MM;
        gSheetHMM := FALLBACK_H_MM;
    End;
    RowH10 := Round(ROW_HEIGHT_MM * 10);
    AvailTopMM := gSheetHMM - SHEET_MARGIN_MM;
    gRowsPerCol := ((AvailTopMM - Y_BOTTOM_MM) * 10 Div RowH10) - 1;
    If gRowsPerCol < 1 Then gRowsPerCol := 1;
    ColsFit := (gSheetWMM - 2 * SHEET_MARGIN_MM) Div Round(TABLE_WIDTH_MM);
    If ColsFit < 1 Then ColsFit := 1;
    gColumns := MinI(ColsFit, MAX_COLUMNS);
    gX0   := MM2Coord(gSheetWMM - SHEET_MARGIN_MM) - gColumns * gW;
    gWAll := gColumns * gW;
    { зона удаления прежней таблицы: все возможные колонки этого листа }
    gX0Rem   := MM2Coord(gSheetWMM - SHEET_MARGIN_MM) - MAX_COLUMNS * gW;
    gWAllRem := MAX_COLUMNS * gW;
    If gMergedD <> Nil Then
    Begin
        gDeficit := gMergedD.Count - gColumns * gRowsPerCol;
        If gDeficit < 0 Then gDeficit := 0;
    End
    Else
        gDeficit := 0;
End;

{ Сводка размещения до отрисовки (предпросмотр) + подтверждение }
Procedure ShowPlacementSummary(Dummy : Integer);
Var S : String;
Begin
    S := 'Записей к размещению: ' + IntToStr(gMergedD.Count) +
         ' (объединений: ' + IntToStr(gMergeCount) + ')' + #13#10 +
         'Размер листа: ' + IntToStr(gSheetWMM) + ' x ' + IntToStr(gSheetHMM) + ' мм' + #13#10 +
         'Строк записей в колонке: ' + IntToStr(gRowsPerCol) + #13#10 +
         'Колонок на листе: ' + IntToStr(gColumns) + #13#10 +
         'Вместится на этом листе: ' + IntToStr(MinI(gMergedD.Count, gColumns * gRowsPerCol)) + #13#10 +
         'Шрифт: ' + gFontName + ' ' + IntToStr(gFontSize) + ' пт';
    If gDeficit > 0 Then
        S := S + #13#10 + 'НЕ помещается на этом листе: ' + IntToStr(gDeficit) + ' зап.' + #13#10 +
             'Создайте новый лист нужного формата, добавьте его в проект и' + #13#10 +
             'запустите скрипт на нём, указав номер первой записи продолжения.';
    ShowInfo(S);
    If Not ConfirmNoYes('Строить перечень элементов на этом листе?') Then
        gCancelled := True;
End;

{------------------------------------------------------------------------------}
{ Удаление таблицы, построенной предыдущим запуском                            }
{------------------------------------------------------------------------------}

{ Удаление объекта с уведомлением системы отмены Altium }
Procedure RemoveSchObj(Obj : ISch_GraphicalObject);
Begin
    gDoc.RemoveSchObject(Obj);
    SchServer.RobotManager.SendMessage(gDoc.I_ObjectAddress, c_BroadCast,
                                       SCHM_PrimitiveRegistration, Obj.I_ObjectAddress);
    Inc(gRemoved);
End;

{ Верх прежней таблицы: по вертикальным линиям, идущим от нижней границы таблицы вверх }
Function FindOldTableTop(Dummy : Integer) : Integer;
Var Iter : ISch_Iterator;
    Ln   : ISch_Line;
    X1, Y1, X2, Y2, T : Integer;
Begin
    Result := 0;
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
    Iter.SetState_IterationDepth(eIterateFirstLevel);
    Iter.AddFilter_ObjectSet(MkSet(eLine));
    Try
        Ln := Iter.FirstSchObject;
        While Ln <> Nil Do
        Begin
            X1 := Ln.Location.X;
            Y1 := Ln.Location.Y;
            X2 := Ln.Corner.X;
            Y2 := Ln.Corner.Y;
            If (Abs(X1 - X2) <= gEps) And
               (X1 >= gX0Rem - gEps) And (X1 <= gX0Rem + gWAllRem + gEps) And
               (Abs(MinI(Y1, Y2) - gY0) <= gEps) Then
            Begin
                T := MaxI(Y1, Y2);
                If (T - MinI(Y1, Y2) >= gRH Div 2) And (T > Result) Then Result := T;
            End;
            Ln := Iter.NextSchObject;
        End;
    Finally
        gDoc.SchIterator_Destroy(Iter);
    End;
End;

{ Удаление линий внутри области прежней таблицы }
Procedure RemoveOldLines(Dummy : Integer; TopY : Integer);
Var Iter  : ISch_Iterator;
    Obj, ToDel : ISch_GraphicalObject;
    Ln    : ISch_Line;
    X1, Y1, X2, Y2 : Integer;
Begin
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
    Iter.SetState_IterationDepth(eIterateFirstLevel);
    Iter.AddFilter_ObjectSet(MkSet(eLine));
    Try
        Obj := Iter.FirstSchObject;
        While Obj <> Nil Do
        Begin
            Ln := Obj;
            X1 := Ln.Location.X;
            Y1 := Ln.Location.Y;
            X2 := Ln.Corner.X;
            Y2 := Ln.Corner.Y;
            If (X1 >= gX0Rem - gEps) And (X1 <= gX0Rem + gWAllRem + gEps) And
               (X2 >= gX0Rem - gEps) And (X2 <= gX0Rem + gWAllRem + gEps) And
               (Y1 >= gY0 - gEps) And (Y1 <= TopY + gEps) And
               (Y2 >= gY0 - gEps) And (Y2 <= TopY + gEps) Then
            Begin
                ToDel := Obj;
                Obj := Iter.NextSchObject;
                RemoveSchObj(ToDel);
            End
            Else
                Obj := Iter.NextSchObject;
        End;
    Finally
        gDoc.SchIterator_Destroy(Iter);
    End;
End;

{ Удаление текстов внутри области прежней таблицы }
Procedure RemoveOldLabels(Dummy : Integer; TopY : Integer);
Var Iter  : ISch_Iterator;
    Obj, ToDel : ISch_GraphicalObject;
    X, Y  : Integer;
Begin
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
    Iter.SetState_IterationDepth(eIterateFirstLevel);
    Iter.AddFilter_ObjectSet(MkSet(eLabel));
    Try
        Obj := Iter.FirstSchObject;
        While Obj <> Nil Do
        Begin
            X := Obj.Location.X;
            Y := Obj.Location.Y;
            If (X >= gX0Rem - gEps) And (X <= gX0Rem + gWAllRem + gEps) And
               (Y >= gY0 - gEps) And (Y <= TopY + gEps) Then
            Begin
                ToDel := Obj;
                Obj := Iter.NextSchObject;
                RemoveSchObj(ToDel);
            End
            Else
                Obj := Iter.NextSchObject;
        End;
    Finally
        gDoc.SchIterator_Destroy(Iter);
    End;
End;

{ Полное удаление прежней таблицы (если она есть) }
Procedure RemoveOldTable(Dummy : Integer);
Var TopY : Integer;
Begin
    TopY := FindOldTableTop(0);
    If TopY <= 0 Then Exit;
    RemoveOldLines(0, TopY);
    RemoveOldLabels(0, TopY);
    gDoc.GraphicallyInvalidate;
End;

{------------------------------------------------------------------------------}
{ Построение таблицы                                                           }
{------------------------------------------------------------------------------}

{ Линия таблицы }
Procedure AddTableLine(Dummy : Integer; X1, Y1, X2, Y2 : Integer);
Var Ln : ISch_Line;
Begin
    Ln := SchServer.SchObjectFactory(eLine, eCreate_Default);
    If Ln = Nil Then Exit;
    Ln.LineWidth := eMedium;   { стиль по умолчанию - сплошная; eSmall - тоньше, eLarge - толще }
    Ln.Color     := $000000;
    Ln.Location  := Point(X1, Y1);
    Ln.Corner    := Point(X2, Y2);
    gDoc.RegisterSchObjectInContainer(Ln);
    SchServer.RobotManager.SendMessage(gDoc.I_ObjectAddress, c_BroadCast,
                                       SCHM_PrimitiveRegistration, Ln.I_ObjectAddress);
End;

{ Текст в ячейке таблицы; Center=True - по центру графы, False - слева.
  Выравнивание задаётся прямым присваиванием констант перечисления -
  как в рабочем скрипте LRJustify (Altium-Designer-addons). }
Procedure AddTableText(Dummy : Integer; S : String; X, Y : Integer; Center : Boolean);
Var Lbl : ISch_Label;
Begin
    Lbl := SchServer.SchObjectFactory(eLabel, eCreate_Default);
    If Lbl = Nil Then Exit;
    Lbl.Text         := S;
    Lbl.FontId       := gFontID;
    Lbl.Color        := $000000;
    Lbl.Location     := Point(X, Y);
    If Center Then Lbl.Justification := eJustify_Center
    Else Lbl.Justification := eJustify_CenterLeft;
    gDoc.RegisterSchObjectInContainer(Lbl);
    SchServer.RobotManager.SendMessage(gDoc.I_ObjectAddress, c_BroadCast,
                                       SCHM_PrimitiveRegistration, Lbl.I_ObjectAddress);
End;

{ Отрисовка таблицы по колонкам справа налево; строка заголовков - верхняя
  В КАЖДОЙ колонке (продолжение таблицы). Записи заполняются сверху вниз,
  нижняя граница фиксирована на Y_BOTTOM_MM. Вызывается в конце работы,
  после сбора данных и всех диалогов. }
Procedure DrawTable(Dummy : Integer);
Var I, K, R, C : Integer;
    ColX0, TopY, HeaderCY, RowCY, ColX : Integer;
    RowsThis, FirstIdx : Integer;
Begin
    R := 0;
    For C := 1 To gColumns Do
    Begin
        RowsThis := gRowsPerCol;
        If R + RowsThis > gMergedD.Count Then RowsThis := gMergedD.Count - R;
        If RowsThis <= 0 Then Break;
        FirstIdx := R;
        ColX0 := MM2Coord(gSheetWMM - SHEET_MARGIN_MM) - C * gW;
        TopY := gY0 + (RowsThis + 1) * gRH;

        { горизонтальные линии: низ, границы строк, верх }
        For K := 0 To RowsThis + 1 Do
            AddTableLine(0, ColX0, gY0 + K * gRH, ColX0 + gW, gY0 + K * gRH);

        { вертикальные линии: границы граф }
        AddTableLine(0, ColX0, gY0, ColX0, TopY);
        ColX := ColX0 + gColPozo;
        AddTableLine(0, ColX, gY0, ColX, TopY);
        ColX := ColX0 + gColPozo + gColName;
        AddTableLine(0, ColX, gY0, ColX, TopY);
        ColX := ColX0 + gColPozo + gColName + gColQty;
        AddTableLine(0, ColX, gY0, ColX, TopY);
        AddTableLine(0, ColX0 + gW, gY0, ColX0 + gW, TopY);

        { строка заголовков - верхняя, в каждой колонке (продолжении таблицы) }
        HeaderCY := gY0 + RowsThis * gRH + gRH Div 2;
        AddTableText(0, 'Поз. обозначение', ColX0 + gColPozo Div 2, HeaderCY, True);
        AddTableText(0, 'Наименование', ColX0 + gColPozo + gColName Div 2, HeaderCY, True);
        AddTableText(0, 'Кол.', ColX0 + gColPozo + gColName + gColQty Div 2, HeaderCY, True);
        AddTableText(0, 'Примечание', ColX0 + gColPozo + gColName + gColQty + gColPrim Div 2, HeaderCY, True);

        { записи: первая - непосредственно под строкой заголовков }
        For I := 0 To RowsThis - 1 Do
        Begin
            RowCY := gY0 + (RowsThis - I) * gRH - gRH Div 2;
            AddTableText(0, gMergedD.Strings[FirstIdx + I], ColX0 + gColPozo Div 2, RowCY, True);
            AddTableText(0, gMergedN.Strings[FirstIdx + I], ColX0 + gColPozo + gIndent, RowCY, False);
            AddTableText(0, gMergedQ.Strings[FirstIdx + I], ColX0 + gColPozo + gColName + gColQty Div 2, RowCY, True);
        End;
        R := R + RowsThis;
    End;
End;

{------------------------------------------------------------------------------}
{ Сохранение документа                                                         }
{------------------------------------------------------------------------------}

Procedure SaveCurrentSheet(Dummy : Integer);
Var ServerDoc : IServerDocument;
Begin
    ServerDoc := Client.GetDocumentByPath(gDoc.DocumentName);
    If ServerDoc <> Nil Then
    Begin
        ServerDoc.DoFileSave('');
    End;
End;

{------------------------------------------------------------------------------}
{ ГЛАВНАЯ ПРОЦЕДУРА: построить перечень элементов                              }
{------------------------------------------------------------------------------}

Procedure GenerateElementList;
Var Placed, NRaw : Integer;
Begin
    If SchServer = Nil Then Exit;
    gDoc := SchServer.GetCurrentSchDocument;
    If gDoc = Nil Then
    Begin
        ShowError('Нет активного документа. Откройте лист принципиальной схемы.');
        Exit;
    End;
    If gDoc.ObjectID <> eSheet Then
    Begin
        ShowError('Текущий документ - не лист схемы. Откройте лист .SchDoc.');
        Exit;
    End;

    gRemoved   := 0;
    gCancelled := False;
    ComputeGeometry(0);

    { 1. Диалоги настроек: шрифт, формула, продолжение, редактирование,
         объединение, предпросмотр }
    AskFont(0);
    AskOptions(0);

    { 2. Сбор компонентов с записью параметра SpecForEskd }
    SchServer.ProcessControl.PreProcess(gDoc, '');
    Try
        CollectElements(0);
    Finally
        SchServer.ProcessControl.PostProcess(gDoc, '');
    End;

    NRaw := gDesignators.Count;
    If NRaw = 0 Then
    Begin
        ShowInfo('На листе не найдено компонентов с позиционным обозначением. Таблица не построена.');
        Exit;
    End;
    If gFirstRecord > NRaw Then
    Begin
        ShowError('Номер первой записи (' + IntToStr(gFirstRecord) + ') больше числа записей (' +
                  IntToStr(NRaw) + ').');
        Exit;
    End;

    { 3. Сортировка и редактирование названий }
    SortElements(0);
    If gEditMode Then EditNames(0);

    { 4. Запись отредактированных названий в параметры компонентов }
    If gEditedD.Count > 0 Then
    Begin
        SchServer.ProcessControl.PreProcess(gDoc, '');
        Try
            ApplyEditedNames(0);
        Finally
            SchServer.ProcessControl.PostProcess(gDoc, '');
        End;
    End;

    { 5. Объединение обозначений (с согласованием) и расчёт размещения }
    BuildMergedRows(0);
    ComputeLayout(0);

    { 6. Предпросмотр: сводка до отрисовки }
    If gUsePreview Then ShowPlacementSummary(0);

    If Not gCancelled Then
    Begin
        { 7. Таблица рисуется в конце: удаление прежней и отрисовка новой }
        SchServer.ProcessControl.PreProcess(gDoc, '');
        Try
            If AUTO_DELETE_OLD Then RemoveOldTable(0);
            DrawTable(0);
        Finally
            SchServer.ProcessControl.PostProcess(gDoc, '');
        End;

        gDoc.GraphicallyInvalidate;
        SaveCurrentSheet(0);

        Placed := MinI(gMergedD.Count, gColumns * gRowsPerCol);

        { 8. Предпросмотр-откат: оставить таблицу или удалить только что построенную }
        If gUsePreview Then
            If Not ConfirmNoYes('Перечень построен и сохранён. Оставить его на листе?' + #13#10 +
                                '("Нет" - таблица будет удалена, откат)') Then
            Begin
                SchServer.ProcessControl.PreProcess(gDoc, '');
                Try
                    RemoveOldTable(0);
                Finally
                    SchServer.ProcessControl.PostProcess(gDoc, '');
                End;
                gDoc.GraphicallyInvalidate;
                SaveCurrentSheet(0);
                ShowInfo('Таблица удалена (откат). Параметры ' + PARAM_NAME +
                         ' у компонентов сохранены.');
                Exit;
            End;

        ShowInfo('Перечень построен: записей на листе - ' + IntToStr(Placed) +
                 ' (всего записей - ' + IntToStr(gMergedD.Count) + ', объединений - ' +
                 IntToStr(gMergeCount) + ').' + #13#10 +
                 'Колонок: ' + IntToStr(gColumns) + ', строк в колонке: ' +
                 IntToStr(gRowsPerCol) + '. Документ сохранён.');
        If gDeficit > 0 Then
            ShowInfo('На этом листе не хватает места для ' + IntToStr(gDeficit) + ' записей.' + #13#10 +
                     'Создайте новый лист (File -> New -> Schematic, нужный формат,' + #13#10 +
                     'например A4), добавьте его в проект и запустите скрипт на нём,' + #13#10 +
                     'указав в диалоге "продолжение" номер первой записи: ' +
                     IntToStr(gFirstRecord + Placed) + '.');
    End
    Else
        ShowInfo('Построение отменено. Прежняя таблица не тронута; параметр ' + PARAM_NAME +
                 ' у компонентов записан.');
End;

{------------------------------------------------------------------------------}
{ Вспомогательная процедура: удалить только таблицу (без построения новой)     }
{------------------------------------------------------------------------------}

Procedure DeleteElementListTable;
Begin
    If SchServer = Nil Then Exit;
    gDoc := SchServer.GetCurrentSchDocument;
    If gDoc = Nil Then
    Begin
        ShowError('Нет активного документа. Откройте лист принципиальной схемы.');
        Exit;
    End;
    If gDoc.ObjectID <> eSheet Then
    Begin
        ShowError('Текущий документ - не лист схемы. Откройте лист .SchDoc.');
        Exit;
    End;

    gRemoved := 0;
    ComputeGeometry(0);
    ComputeLayout(0);   { зона удаления - под все колонки прежней таблицы }

    SchServer.ProcessControl.PreProcess(gDoc, '');
    Try
        RemoveOldTable(0);
    Finally
        SchServer.ProcessControl.PostProcess(gDoc, '');
    End;

    gDoc.GraphicallyInvalidate;

    If gRemoved > 0 Then
    Begin
        SaveCurrentSheet(0);
        ShowInfo('Удалено объектов таблицы: ' + IntToStr(gRemoved) + '. Документ сохранён.');
    End
    Else
        ShowInfo('Ранее построенная таблица не найдена (возможно, она была перемещена вручную).');
End;
