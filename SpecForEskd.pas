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
{    - Таблица размещается над основной надписью с зазором 12 мм               }
{      (ГОСТ 2.702: перечень заполняют СВЕРХУ ВНИЗ, строка заголовков -        }
{      верхняя; нижняя граница таблицы фиксирована, таблица растёт вверх).     }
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
                If Trim(Spec) = '' Then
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
               (X1 >= gX0 - gEps) And (X1 <= gX0 + gW + gEps) And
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
            If (X1 >= gX0 - gEps) And (X1 <= gX0 + gW + gEps) And
               (X2 >= gX0 - gEps) And (X2 <= gX0 + gW + gEps) And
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
            If (X >= gX0 - gEps) And (X <= gX0 + gW + gEps) And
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

{ Рисование таблицы: строка заголовков сверху, записи заполняются сверху вниз,
  нижняя граница фиксирована на Y_BOTTOM_MM, таблица растёт вверх }
Procedure DrawTable(Dummy : Integer);
Var I, K : Integer;
    TopY, HeaderCY, RowCY, ColX : Integer;
    N : Integer;
Begin
    N := gDesignators.Count;
    TopY := gY0 + (N + 1) * gRH;

    { горизонтальные линии: низ, границы строк, верх }
    For K := 0 To N + 1 Do
        AddTableLine(0, gX0, gY0 + K * gRH, gX0 + gW, gY0 + K * gRH);

    { вертикальные линии: границы граф }
    AddTableLine(0, gX0, gY0, gX0, TopY);
    ColX := gX0 + gColPozo;
    AddTableLine(0, ColX, gY0, ColX, TopY);
    ColX := gX0 + gColPozo + gColName;
    AddTableLine(0, ColX, gY0, ColX, TopY);
    ColX := gX0 + gColPozo + gColName + gColQty;
    AddTableLine(0, ColX, gY0, ColX, TopY);
    AddTableLine(0, gX0 + gW, gY0, gX0 + gW, TopY);

    { строка заголовков - верхняя }
    HeaderCY := gY0 + N * gRH + gRH Div 2;
    AddTableText(0, 'Поз. обозначение', gX0 + gColPozo Div 2, HeaderCY, True);
    AddTableText(0, 'Наименование', gX0 + gColPozo + gColName Div 2, HeaderCY, True);
    AddTableText(0, 'Кол.', gX0 + gColPozo + gColName + gColQty Div 2, HeaderCY, True);
    AddTableText(0, 'Примечание', gX0 + gColPozo + gColName + gColQty + gColPrim Div 2, HeaderCY, True);

    { записи: первая - непосредственно под строкой заголовков }
    For I := 0 To N - 1 Do
    Begin
        RowCY := gY0 + (N - I) * gRH - gRH Div 2;
        AddTableText(0, gDesignators.Strings[I], gX0 + gColPozo Div 2, RowCY, True);
        AddTableText(0, gNames.Strings[I], gX0 + gColPozo + gIndent, RowCY, False);
        AddTableText(0, '1', gX0 + gColPozo + gColName + gColQty Div 2, RowCY, True);
        { графа "Примечание" остаётся пустой }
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
Var I : Integer;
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
    gFontID := SchServer.FontManager.GetFontID(FONT_SIZE, 0, FONT_UNDERLINE, FONT_ITALIC,
                                               FONT_BOLD, False, FONT_NAME);

    SchServer.ProcessControl.PreProcess(gDoc, '');
    Try
        If AUTO_DELETE_OLD Then RemoveOldTable(0);
        CollectElements(0);
        If gDesignators.Count = 0 Then
        Begin
            ShowInfo('На листе не найдено компонентов с позиционным обозначением. Таблица не построена.');
            Exit;
        End;
        SortElements(0);
        DrawTable(0);
    Finally
        SchServer.ProcessControl.PostProcess(gDoc, '');
    End;

    gDoc.GraphicallyInvalidate;
    SaveCurrentSheet(0);

    I := gDesignators.Count;
    If AUTO_DELETE_OLD And (gRemoved > 0) Then
        ShowInfo('Перечень элементов построен: строк - ' + IntToStr(I) +
                 '. Прежняя таблица удалена. Документ сохранён.')
    Else
        ShowInfo('Перечень элементов построен: строк - ' + IntToStr(I) + '. Документ сохранён.');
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
