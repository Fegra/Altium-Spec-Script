{******************************************************************************}
{*  ПЕРЕЧЕНЬ ЭЛЕМЕНТОВ ПО ЕСКД ДЛЯ ALTIUM DESIGNER                            *}
{*                                                                            *}
{*  Скрипт строит таблицу «Перечень элементов» (ГОСТ 2.701, ЕСКД) в рамке     *}
{*  активного листа принципиальной схемы, заполняет её данными компонентов    *}
{*  и записывает сформированную строку обратно в параметр SpecForEskd.        *}
{*  Это именно перечень элементов, а НЕ спецификация.                         *}
{*                                                                            *}
{*  Источник данных для графы «Наименование» (для каждого компонента):        *}
{*    1) параметр SpecForEskd (если уже заполнен — используется как есть);    *}
{*    2) параметр Value;                                                      *}
{*    3) посадочное место (Footprint);                                        *}
{*    4) позиционное обозначение (Designator).                                *}
{*                                                                            *}
{*  Altium Designer 21.8.1, DelphiScript (.pas).                              *}
{*  Запуск: File -> Run Script -> GenerateEskdElementList                     *}
{*                                                                            *}
{*  ВНИМАНИЕ: файл в кодировке UTF-8. Перед запуском в Altium преобразуйте    *}
{*  его в ANSI (Windows-1251), см. README.                                    *}
{******************************************************************************}

{------------------------------ НАСТРОЙКИ -------------------------------------}

Const
    // Положение таблицы на листе, мм от ЛЕВОГО НИЖНЕГО угла листа.
    // Ось Y направлена ВВЕРХ. Значения по умолчанию рассчитаны на формат
    // А4 вертикальный (высота 297 мм): таблица начинается сразу под
    // верхней линией рамки. Для другого листа поменяйте значения.
    TABLE_LEFT_MM    = 20;      // левый край таблицы (совпадает с левой линией рамки)

    // Ширины граф, мм (по ГОСТ 2.701, сумма = 185 мм)
    COL_POZ_W_MM     = 30;      // «Поз. обозначение»
    COL_NAME_W_MM    = 105;     // «Наименование»
    COL_CNT_W_MM     = 5;       // «Кол.»
    COL_NOTE_W_MM    = 45;      // «Примечание»

    ROW_HEIGHT_MM    = 7.5;     // высота строки, мм
    HEADER_ROWS      = 1;       // число строк заголовка (1 = 7,5 мм)
    TEXT_HEIGHT_MM   = 2.5;     // высота шрифта, мм
    LINE_W_OUTER_MM  = 0.5;     // толщина внешних линий таблицы, мм
    LINE_W_INNER_MM  = 0.3;     // толщина внутренних линий, мм
    NAME_INDENT_MM   = 2.0;     // отступ текста «Наименование» от линии графы, мм
    MAX_NAME_CHARS   = 60;      // предельная длина строки «Наименование» (дальше — перенос)
    FONT_NAME        = 'GOST type A'; // если шрифт не установлен, Altium подставит свой
    PARAM_NAME       = 'SpecForEskd'; // имя параметра для обратной записи

Var
    gCompCount : Integer;       // счётчик обработанных компонентов

{******************************************************************************}
{*  СЛУЖЕБНЫЕ ФУНКЦИИ                                                         *}
{******************************************************************************}

{ Перевод миллиметров в координаты Altium (через милы: 1 мм = 39,3701 мила) }
Function MMToCoord(MM : Double) : Integer;
Begin
    Result := MilsToCoord(Round(MM * 39.3700787402));
End;

{ Обрезка пробелов и табуляции с обоих концов строки }
Function TrimStr(const S : String) : String;
Var
    A, B, L : Integer;
Begin
    L := Length(S);
    A := 1;
    While (A <= L) And ((S[A] = ' ') Or (S[A] = #9)) Do
        A := A + 1;
    B := L;
    While (B >= A) And ((S[B] = ' ') Or (S[B] = #9)) Do
        B := B - 1;
    If A > B Then Result := ''
    Else Result := Copy(S, A, B - A + 1);
End;

{ Ключ сортировки позиционного обозначения: 'R12' -> 'R000012',
  'C1' -> 'C000001'. Буквы приводятся к верхнему регистру }
Function DesignKey(const S : String) : String;
Var
    I       : Integer;
    Ch      : Char;
    Letters, Digits : String;
Begin
    Letters := '';
    Digits  := '';
    For I := 1 To Length(S) Do
    Begin
        Ch := S[I];
        If (Ch >= '0') And (Ch <= '9') Then
            Digits := Digits + Ch
        Else
            Letters := Letters + Ch;
    End;
    While Length(Digits) < 6 Do
        Digits := '0' + Digits;
    If Length(Digits) > 6 Then
        Digits := Copy(Digits, 1, 6);
    Result := Uppercase(Letters) + Digits;
End;

{ Первое обозначение из строки вида 'C1, C2, C3' }
Function FirstItem(const S : String) : String;
Var
    P : Integer;
Begin
    P := Pos(',', S);
    If P > 0 Then Result := TrimStr(Copy(S, 1, P - 1))
    Else Result := TrimStr(S);
End;

{ Число обозначений в строке вида 'C1, C2, C3' (это графа «Кол.») }
Function CountItems(const S : String) : Integer;
Var
    I : Integer;
Begin
    Result := 1;
    For I := 1 To Length(S) Do
        If S[I] = ',' Then Result := Result + 1;
End;

{ Разделение длинного наименования на строки таблицы по пробелам }
Procedure SplitName(const S : String; MaxLen : Integer; Lines : TStringList);
Var
    Rest     : String;
    SpacePos, I : Integer;
Begin
    Rest := TrimStr(S);
    While Length(Rest) > MaxLen Do
    Begin
        SpacePos := 0;
        For I := MaxLen DownTo 2 Do
            If Rest[I] = ' ' Then
            Begin
                SpacePos := I;
                Break;
            End;
        If SpacePos = 0 Then SpacePos := MaxLen;
        Lines.Add(TrimStr(Copy(Rest, 1, SpacePos)));
        Rest := TrimStr(Copy(Rest, SpacePos + 1, Length(Rest) - SpacePos));
    End;
    If Rest <> '' Then Lines.Add(Rest);
End;

{ Сортировка перечня обозначений одной группы по возрастанию }
Function SortGroupItems(const Joined : String) : String;
Var
    Items, Keys : TStringList;
    I, J  : Integer;
    S     : String;
Begin
    Items := TStringList.Create;
    Keys  := TStringList.Create;

    S := TrimStr(Joined);
    While S <> '' Do
    Begin
        I := Pos(',', S);
        If I > 0 Then
        Begin
            Items.Add(TrimStr(Copy(S, 1, I - 1)));
            S := TrimStr(Copy(S, I + 1, Length(S) - I));
        End
        Else
        Begin
            Items.Add(TrimStr(S));
            S := '';
        End;
    End;

    For I := 0 To Items.Count - 1 Do
        Keys.Add(DesignKey(Items.Strings[I]));

    For I := 0 To Keys.Count - 2 Do
        For J := 0 To Keys.Count - 2 - I Do
            If Keys.Strings[J] > Keys.Strings[J + 1] Then
            Begin
                S := Keys.Strings[J];
                Keys.Strings[J] := Keys.Strings[J + 1];
                Keys.Strings[J + 1] := S;
                S := Items.Strings[J];
                Items.Strings[J] := Items.Strings[J + 1];
                Items.Strings[J + 1] := S;
            End;

    Result := '';
    For I := 0 To Items.Count - 1 Do
    Begin
        If I > 0 Then Result := Result + ', ';
        Result := Result + Items.Strings[I];
    End;

    Items.Free;
    Keys.Free;
End;

{******************************************************************************}
{*  РАБОТА С ПАРАМЕТРАМИ КОМПОНЕНТОВ                                          *}
{******************************************************************************}

{ Поиск параметра компонента по имени (без учёта регистра) }
Function FindParam(Part : ISch_Component; const PName : String) : ISch_Parameter;
Var
    It : ISch_Iterator;
    P  : ISch_Parameter;
Begin
    Result := Nil;
    It := Part.SchIterator_Create;
    If It = Nil Then Exit;
    It.AddFilter_ObjectSet(MkSet(eParameter));
    P := It.FirstSchObject;
    While P <> Nil Do
    Begin
        If UpperCase(P.Name) = UpperCase(PName) Then
        Begin
            Result := P;
            Break;
        End;
        P := It.NextSchObject;
    End;
    Part.SchIterator_Destroy(It);
End;

{ Чтение значения параметра; '' если параметра нет }
Function ReadParamText(Part : ISch_Component; const PName : String) : String;
Var
    P : ISch_Parameter;
Begin
    Result := '';
    P := FindParam(Part, PName);
    If P <> Nil Then Result := TrimStr(P.Text);
End;

{ Запись значения в параметр; при отсутствии параметр создаётся (скрытый) }
Procedure WriteSpecParam(Part : ISch_Component; const PName, AValue : String);
Var
    P : ISch_Parameter;
Begin
    P := FindParam(Part, PName);
    If P = Nil Then
    Begin
        Try
            P := SCHServer.CreateObject(eParameter);
            If P <> Nil Then
            Begin
                P.Name    := PName;
                P.Hidden  := True;
                Part.AddSchObject(P);
                SCHServer.RobotManager.SendMessage(Part.I_ObjectAddress, c_BroadCast,
                                                   SCHM_PrimitiveRegistration,
                                                   P.I_SchObjectId);
            End;
        Except
            Exit;
        End;
    End;
    If P <> Nil Then P.Text := AValue;
End;

{ Обработка одного компонента: выбор наименования, запись в SpecForEskd,
  добавление в группы таблицы }
Procedure ProcessComponent(Comp : ISch_Component; Groups, Desigs : TStringList);
Var
    Desig, Txt : String;
    Idx : Integer;
Begin
    Desig := '';
    If Comp.Designator <> Nil Then
        Desig := TrimStr(Comp.Designator.Text);
    If (Desig = '') Or (Desig = '*') Then Exit;

    Txt := ReadParamText(Comp, PARAM_NAME);
    If Txt = '' Then Txt := ReadParamText(Comp, 'Value');
    If Txt = '' Then Txt := TrimStr(Comp.CurrentFootprint);
    If Txt = '' Then Txt := Desig;

    WriteSpecParam(Comp, PARAM_NAME, Txt);

    Idx := Groups.IndexOf(Txt);
    If Idx < 0 Then
    Begin
        Groups.Add(Txt);
        Desigs.Add(Desig);
    End
    Else
        Desigs.Strings[Idx] := Desigs.Strings[Idx] + ', ' + Desig;
End;

{******************************************************************************}
{*  РИСОВАНИЕ ТАБЛИЦЫ                                                         *}
{******************************************************************************}

{ Линия таблицы }
Procedure DrawLine(SCHDoc : ISch_Document; X1, Y1, X2, Y2, W : Integer);
Var
    L : ISch_Line;
Begin
    L := SCHServer.CreateObject(eLine);
    If L = Nil Then Exit;
    L.Location.X := X1;
    L.Location.Y := Y1;
    L.Corner.X   := X2;
    L.Corner.Y   := Y2;
    L.LineWidth  := W;
    L.Color      := 0;          // чёрный
    SCHDoc.AddSchObject(L);
    SCHServer.RobotManager.SendMessage(SCHDoc.I_ObjectAddress, c_BroadCast,
                                       SCHM_PrimitiveRegistration, L.I_SchObjectId);
End;

{ Текст в ячейке: X, Y — точка привязки с учётом выравнивания Just }
Procedure DrawCellText(SCHDoc : ISch_Document; const S : String;
                       X, Y, TextH, Just : Integer);
Var
    T : ISch_Text;
Begin
    T := SCHServer.CreateObject(eText);
    If T = Nil Then Exit;
    T.Text          := S;
    T.Location.X    := X;
    T.Location.Y    := Y;
    T.Size          := TextH;
    T.FontName      := FONT_NAME;
    T.Color         := 0;
    T.Justification := Just;
    SCHDoc.AddSchObject(T);
    SCHServer.RobotManager.SendMessage(SCHDoc.I_ObjectAddress, c_BroadCast,
                                       SCHM_PrimitiveRegistration, T.I_SchObjectId);
End;

{******************************************************************************}
{*  ГЛАВНАЯ ПРОЦЕДУРА — ЗАПУСКАТЬ ИЗ RUN SCRIPT                               *}
{******************************************************************************}

Procedure GenerateEskdElementList;
Var
    SCHDoc     : ISch_Document;
    WS         : IWorkspace;
    Proj       : IProject;
    Doc        : IDocument;
    It         : ISch_Iterator;
    Comp       : ISch_Component;
    Groups     : TStringList;
    Desigs     : TStringList;
    SortKeys   : TStringList;
    NameLines  : TStringList;
    I, J, TotalRows, CompCount : Integer;
    BlockH, BlockCenter, RowCnt : Integer;
    CW1, CW2, CW3, CW4 : Integer;
    X0, X1, X2, X3, X4 : Integer;
    YTop, YCur, YBot   : Integer;
    WOuter, WInner     : Integer;
    RowH, HeadH, TextH, Ind : Integer;
    S, Msg     : String;
    SavedOK    : Boolean;
Begin
    // 1. Документ
    If SCHServer = Nil Then Exit;
    SCHDoc := SCHServer.GetCurrentSheetDocument;
    If SCHDoc = Nil Then
    Begin
        ShowMessage('Откройте лист принципиальной схемы и запустите скрипт снова.');
        Exit;
    End;

    // 2. Сбор данных по компонентам активного листа
    Groups   := TStringList.Create;
    Desigs   := TStringList.Create;
    SortKeys := TStringList.Create;
    CompCount := 0;

    It := SCHDoc.SchIterator_Create;
    If It = Nil Then
    Begin
        Groups.Free;
        Desigs.Free;
        SortKeys.Free;
        Exit;
    End;
    It.AddFilter_ObjectSet(MkSet(eSchComponent));

    Comp := It.FirstSchObject;
    While Comp <> Nil Do
    Begin
        ProcessComponent(Comp, Groups, Desigs);
        CompCount := CompCount + 1;
        Comp := It.NextSchObject;
    End;
    SCHDoc.SchIterator_Destroy(It);

    If Groups.Count = 0 Then
    Begin
        ShowMessage('На листе не найдено компонентов с позиционным обозначением.');
        Groups.Free;
        Desigs.Free;
        SortKeys.Free;
        Exit;
    End;

    // 3. Сортировка: обозначения внутри групп, затем группы по первому обозначению
    For I := 0 To Desigs.Count - 1 Do
        Desigs.Strings[I] := SortGroupItems(Desigs.Strings[I]);

    For I := 0 To Groups.Count - 1 Do
        SortKeys.Add(DesignKey(FirstItem(Desigs.Strings[I])));

    For I := 0 To SortKeys.Count - 2 Do
        For J := 0 To SortKeys.Count - 2 - I Do
            If SortKeys.Strings[J] > SortKeys.Strings[J + 1] Then
            Begin
                S := SortKeys.Strings[J];
                SortKeys.Strings[J] := SortKeys.Strings[J + 1];
                SortKeys.Strings[J + 1] := S;
                S := Groups.Strings[J];
                Groups.Strings[J] := Groups.Strings[J + 1];
                Groups.Strings[J + 1] := S;
                S := Desigs.Strings[J];
                Desigs.Strings[J] := Desigs.Strings[J + 1];
                Desigs.Strings[J + 1] := S;
            End;

    // 4. Геометрия таблицы
    CW1   := MMToCoord(COL_POZ_W_MM);
    CW2   := MMToCoord(COL_NAME_W_MM);
    CW3   := MMToCoord(COL_CNT_W_MM);
    CW4   := MMToCoord(COL_NOTE_W_MM);
    RowH  := MMToCoord(ROW_HEIGHT_MM);
    HeadH := RowH * HEADER_ROWS;
    TextH := MMToCoord(TEXT_HEIGHT_MM);
    Ind   := MMToCoord(NAME_INDENT_MM);
    WOuter := MMToCoord(LINE_W_OUTER_MM);
    WInner := MMToCoord(LINE_W_INNER_MM);

    X0 := MMToCoord(TABLE_LEFT_MM);
    X1 := X0 + CW1;
    X2 := X1 + CW2;
    X3 := X2 + CW3;
    X4 := X3 + CW4;
    YTop := MMToCoord(TABLE_TOP_MM);

    // Общее число строк: заголовок + строки наименований (с переносами)
    TotalRows := HEADER_ROWS;
    For I := 0 To Groups.Count - 1 Do
    Begin
        NameLines := TStringList.Create;
        SplitName(Groups.Strings[I], MAX_NAME_CHARS, NameLines);
        TotalRows := TotalRows + NameLines.Count;
        NameLines.Free;
    End;
    YBot := YTop - TotalRows * RowH;

    // 5. Рисование линий
    DrawLine(SCHDoc, X0, YTop, X0, YBot, WOuter);
    DrawLine(SCHDoc, X1, YTop, X1, YBot, WInner);
    DrawLine(SCHDoc, X2, YTop, X2, YBot, WInner);
    DrawLine(SCHDoc, X3, YTop, X3, YBot, WInner);
    DrawLine(SCHDoc, X4, YTop, X4, YBot, WOuter);

    DrawLine(SCHDoc, X0, YTop, X4, YTop, WOuter);
    YCur := YTop;
    For I := 1 To TotalRows - 1 Do
    Begin
        YCur := YCur - RowH;
        DrawLine(SCHDoc, X0, YCur, X4, YCur, WInner);
    End;
    DrawLine(SCHDoc, X0, YBot, X4, YBot, WOuter);

    // 6. Заголовок таблицы
    DrawCellText(SCHDoc, 'Поз. обозначение', (X0 + X1) div 2, YTop - HeadH div 2,
                 TextH, Justify_CenterCenter);
    DrawCellText(SCHDoc, 'Наименование', (X1 + X2) div 2, YTop - HeadH div 2,
                 TextH, Justify_CenterCenter);
    DrawCellText(SCHDoc, 'Кол.', (X2 + X3) div 2, YTop - HeadH div 2,
                 TextH, Justify_CenterCenter);
    DrawCellText(SCHDoc, 'Примечание', (X3 + X4) div 2, YTop - HeadH div 2,
                 TextH, Justify_CenterCenter);

    // 7. Строки таблицы
    YCur := YTop - HeadH;
    For I := 0 To Groups.Count - 1 Do
    Begin
        NameLines := TStringList.Create;
        SplitName(Groups.Strings[I], MAX_NAME_CHARS, NameLines);
        RowCnt := NameLines.Count;
        BlockH := RowCnt * RowH;
        BlockCenter := YCur - BlockH div 2;

        // Поз. обозначение — по центру блока строк
        DrawCellText(SCHDoc, Desigs.Strings[I], (X0 + X1) div 2, BlockCenter,
                     TextH, Justify_CenterCenter);
        // Кол. — в первой строке блока
        DrawCellText(SCHDoc, IntToStr(CountItems(Desigs.Strings[I])),
                     (X2 + X3) div 2, YCur - RowH div 2, TextH, Justify_CenterCenter);
        // Наименование — построчно, выравнивание влево
        For J := 0 To RowCnt - 1 Do
            DrawCellText(SCHDoc, NameLines.Strings[J], X1 + Ind,
                         YCur - J * RowH - RowH div 2, TextH, Justify_CenterLeft);
        // Примечание — пусто

        YCur := YCur - BlockH;
        NameLines.Free;
    End;

    // 8. Сохранение документа
    SavedOK := False;
    Try
        WS   := GetWorkspace;
        Proj := WS.DM_FocusedProject;
        If Proj <> Nil Then
        Begin
            Doc := Proj.DM_FocusedDocument;
            If Doc <> Nil Then
                If UpperCase(Doc.DM_FullPath) = UpperCase(SCHDoc.FileName) Then
                Begin
                    Doc.DM_Save;
                    SavedOK := True;
                End;
        End;
    Except
    End;

    // 9. Итоговое сообщение
    Msg := 'Таблица «Перечень элементов» построена.' + #13#10 +
           'Компонентов обработано: ' + IntToStr(CompCount) + #13#10 +
           'Строк в таблице: ' + IntToStr(Groups.Count) + #13#10 +
           'Значения записаны в параметр ' + PARAM_NAME + '.' + #13#10;
    If SavedOK Then
        Msg := Msg + 'Документ сохранён.'
    Else
        Msg := Msg + 'Не забудьте сохранить документ (Ctrl+S).';
    ShowMessage(Msg);

    Groups.Free;
    Desigs.Free;
    SortKeys.Free;
End;
