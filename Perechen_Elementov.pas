{******************************************************************************}
{*  Перечень элементов по ЕСКД (ГОСТ 2.701) — скрипт для Altium Designer      *}
{*  ==========================================================================*}
{*  Скрипт строит на открытом листе принципиальной схемы таблицу              *}
{*  «Перечень элементов». Это НЕ «Спецификация» (ГОСТ 2.104, форма 8) —       *}
{*  именно перечень элементов: 4 графы, над основной надписью.                 *}
{*                                                                            *}
{*  Форма таблицы:                                                            *}
{*    - ширина: 185 мм;                                                       *}
{*    - графы: «Поз. обозначение» 15 мм, «Наименование» 130 мм,               *}
{*      «Кол.» 15 мм, «Примечание» 25 мм;                                     *}
{*    - высота строки: 7,5 мм (настраивается);                                *}
{*    - размещение: над основной надписью (форма 1 ГОСТ 2.104, 185x55 мм),    *}
{*      с зазором 5 мм; строки растут вверх, заголовок — верхняя строка.      *}
{*                                                                            *}
{*  Логика данных (для каждого компонента листа):                             *}
{*    1. параметр SpecForEskd — если есть, используется как есть;             *}
{*    2. иначе Value (или Comment);                                           *}
{*    3. иначе Footprint (параметр или модель посадочного места);             *}
{*    4. иначе позиционное обозначение.                                       *}
{*  Найденное значение записывается обратно в параметр SpecForEskd,           *}
{*  поэтому повторный запуск использует уже сохранённые наименования.         *}
{*                                                                            *}
{*  Запуск: DXP -> Run Script... -> выбрать этот файл ->                      *}
{*          процесс CreatePartsList.                                          *}
{*                                                                            *}
{*  ВНИМАНИЕ (кодировка): этот файл сохранён в UTF-8. Перед запуском в        *}
{*  Altium преобразуйте его в ANSI (Windows-1251): Notepad++ -> Кодировки ->  *}
{*  Преобразовать в ANSI, сохранить. Иначе русские тексты превратятся         *}
{*  в кракозябры.                                                             *}
{******************************************************************************}

Const
    SPEC_PARAM = 'SpecForEskd';

    { Геометрия таблицы, мм }
    TABLE_WIDTH_MM  = 185.0;
    ROW_HEIGHT_MM   = 7.5;
    COL1_MM         = 15.0;    { Поз. обозначение }
    COL2_MM         = 130.0;   { Наименование }
    COL3_MM         = 15.0;    { Кол. }
    COL4_MM         = 25.0;    { Примечание }

    { Размещение: над основной надписью формы 1 (185 x 55 мм) }
    TITLEBLOCK_H_MM = 55.0;
    GAP_MM          = 5.0;
    TOP_MARGIN_MM   = 10.0;

    { Запасной размер листа (A4 альбомный); реальный размер скрипт
      пытается определить сам. Если у вас другой лист и автоматика
      не сработала — поправьте эти две константы. }
    SHEET_W_MM      = 297.0;
    SHEET_H_MM      = 210.0;

    TEXT_INSET_MM    = 1.0;    { отступ текста от левой линии графы }
    LINE_WIDTH_MILS  = 10;     { толщина линий таблицы (~0,25 мм) }
    TEXT_HEIGHT_MILS = 100;    { высота текста по умолчанию (~2,54 мм) }
    CHAR_WIDTH_MILS  = 55;     { оценка ширины одного символа }

Var
    SchDoc    : ISch_Document;
    GErrCount : Integer;

{------------------------------------------------------------------------------}
{  Миллиметры -> милы (внутренние единицы схемы)                               }
{------------------------------------------------------------------------------}
Function Mm(Value : Double) : Integer;
Begin
    Result := Trunc(Value * 1000.0 / 25.4 + 0.5);
End;

{------------------------------------------------------------------------------}
{  Вспомогательные функции сортировки                                          }
{------------------------------------------------------------------------------}
Function IsDigit(C : Char) : Boolean;
Begin
    Result := (C >= '0') And (C <= '9');
End;

Function UpChar(C : Char) : Char;
Begin
    If (C >= 'a') And (C <= 'z') Then
        Result := Chr(Ord(C) - Ord('a') + Ord('A'))
    Else
        Result := C;
End;

{------------------------------------------------------------------------------}
{  Естественное сравнение позиционных обозначений:                             }
{  буквенные части — по алфавиту (без учёта регистра латиницы),                }
{  числовые — по значению: R2 < R10, C1 < DA1 < DA2                            }
{------------------------------------------------------------------------------}
Function NaturalCompare(A, B : String) : Integer;
Var
    ia, ib, k  : Integer;
    sa, sb     : String;
    na, nb     : Integer;
    aDig, bDig : Boolean;
Begin
    Result := 0;
    ia := 1;
    ib := 1;
    While (ia <= Length(A)) And (ib <= Length(B)) Do
    Begin
        aDig := IsDigit(A[ia]);
        bDig := IsDigit(B[ib]);
        If aDig <> bDig Then
        Begin
            If aDig Then
                Result := -1
            Else
                Result := 1;
            Exit;
        End;
        If aDig Then
        Begin
            sa := '';
            While ia <= Length(A) Do
            Begin
                If Not IsDigit(A[ia]) Then Break;
                sa := sa + A[ia];
                ia := ia + 1;
            End;
            sb := '';
            While ib <= Length(B) Do
            Begin
                If Not IsDigit(B[ib]) Then Break;
                sb := sb + B[ib];
                ib := ib + 1;
            End;
            na := StrToInt(sa);
            nb := StrToInt(sb);
            If na < nb Then Begin Result := -1; Exit; End;
            If na > nb Then Begin Result := 1;  Exit; End;
        End
        Else
        Begin
            sa := '';
            While ia <= Length(A) Do
            Begin
                If IsDigit(A[ia]) Then Break;
                sa := sa + UpChar(A[ia]);
                ia := ia + 1;
            End;
            sb := '';
            While ib <= Length(B) Do
            Begin
                If IsDigit(B[ib]) Then Break;
                sb := sb + UpChar(B[ib]);
                ib := ib + 1;
            End;
            k := 1;
            While (k <= Length(sa)) And (k <= Length(sb)) Do
            Begin
                If sa[k] < sb[k] Then Begin Result := -1; Exit; End;
                If sa[k] > sb[k] Then Begin Result := 1;  Exit; End;
                k := k + 1;
            End;
            If Length(sa) < Length(sb) Then Begin Result := -1; Exit; End;
            If Length(sa) > Length(sb) Then Begin Result := 1;  Exit; End;
        End;
    End;
    If ia <= Length(A) Then Begin Result := 1;  Exit; End;
    If ib <= Length(B) Then Begin Result := -1; Exit; End;
End;

{------------------------------------------------------------------------------}
{  Позиционное обозначение компонента                                          }
{------------------------------------------------------------------------------}
Function GetDesignator(Component : ISch_Component) : String;
Var
    D : String;
Begin
    D := '';
    Try
        D := Trim(Component.Designator.Text);
    Except
        Try
            D := Trim(Component.SourceDesignator);
        Except
            D := '';
        End;
    End;
    Result := D;
End;

{------------------------------------------------------------------------------}
{  Значение параметра компонента по имени (без учёта регистра);                }
{  если параметра нет или он пуст — возвращает ''                              }
{------------------------------------------------------------------------------}
Function GetParamValue(Component : ISch_Component; PName : String) : String;
Var
    Iterator : ISch_Iterator;
    Param    : ISch_Parameter;
Begin
    Result := '';
    Iterator := Component.SchIterator_Create;
    Iterator.AddFilter_ObjectSet(MkSet(eParameter));
    Try
        Param := Iterator.FirstSchObject;
        While Param <> Nil Do
        Begin
            If Uppercase(Trim(Param.Name)) = Uppercase(PName) Then
            Begin
                Result := Trim(Param.Text);
                Break;
            End;
            Param := Iterator.NextSchObject;
        End;
    Finally
        Component.SchIterator_Destroy(Iterator);
    End;
End;

{------------------------------------------------------------------------------}
{  Посадочное место: сначала параметр Footprint, затем модели компонента       }
{------------------------------------------------------------------------------}
Function GetFootprint(Component : ISch_Component) : String;
Var
    I      : Integer;
    Count  : Integer;
    FpName : String;
Begin
    Result := GetParamValue(Component, 'Footprint');
    If Result <> '' Then Exit;

    FpName := '';
    Try
        Count := Component.ImplementationList.ImplementationCount;
        For I := 0 To Count - 1 Do
        Begin
            If Uppercase(Trim(Component.ImplementationList.Implementation[I].ImplementationType)) = 'FOOTPRINT' Then
            Begin
                FpName := Trim(Component.ImplementationList.Implementation[I].Name);
                Break;
            End;
        End;
    Except
        FpName := '';
    End;
    Result := FpName;
End;

{------------------------------------------------------------------------------}
{  Наименование для перечня: SpecForEskd -> Value/Comment -> Footprint ->      }
{  позиционное обозначение                                                     }
{------------------------------------------------------------------------------}
Function ResolveSpec(Component : ISch_Component; D : String) : String;
Var
    S : String;
Begin
    S := GetParamValue(Component, SPEC_PARAM);
    If S <> '' Then
    Begin
        Result := S;
        Exit;
    End;
    S := GetParamValue(Component, 'Value');
    If S = '' Then S := GetParamValue(Component, 'Comment');
    If S = '' Then S := GetFootprint(Component);
    If S = '' Then S := D;
    Result := S;
End;

{------------------------------------------------------------------------------}
{  Запись значения в параметр SpecForEskd: обновить существующий или создать   *}
{  новый скрытый параметр компонента                                           }
{------------------------------------------------------------------------------}
Function SetOrCreateParam(Component : ISch_Component; PName, PValue : String) : Boolean;
Var
    Iterator : ISch_Iterator;
    Param    : ISch_Parameter;
    NewParam : ISch_Parameter;
    Found    : Boolean;
Begin
    Result := False;
    Found := False;

    Iterator := Component.SchIterator_Create;
    Iterator.AddFilter_ObjectSet(MkSet(eParameter));
    Try
        Param := Iterator.FirstSchObject;
        While Param <> Nil Do
        Begin
            If Uppercase(Trim(Param.Name)) = Uppercase(PName) Then
            Begin
                Param.Text := PValue;
                Found := True;
                Break;
            End;
            Param := Iterator.NextSchObject;
        End;
    Finally
        Component.SchIterator_Destroy(Iterator);
    End;

    If Found Then
    Begin
        Result := True;
        Exit;
    End;

    { параметра нет — создаём скрытый }
    Try
        NewParam := SchServer.SchObjectFactory(eParameter, eCreate_Default);
        NewParam.Name := PName;
        NewParam.Text := PValue;
        Try
            NewParam.IsHidden := True;
        Except
            Try
                NewParam.Visible := False;
            Except
            End;
        End;
        Try
            NewParam.Location.X := Component.Location.X;
            NewParam.Location.Y := Component.Location.Y;
        Except
        End;
        Component.AddSchObject(NewParam);
        Result := True;
    Except
        Result := False;
    End;
End;

{------------------------------------------------------------------------------}
{  Отрисовка: линия таблицы                                                    }
{------------------------------------------------------------------------------}
Procedure DrawLine(X1, Y1, X2, Y2 : Integer);
Var
    Line : ISch_Track;
Begin
    Try
        Line := SchServer.SchObjectFactory(eTrack, eCreate_Default);
        Line.X1 := X1;
        Line.Y1 := Y1;
        Line.X2 := X2;
        Line.Y2 := Y2;
        Try
            Line.LineWidth := LINE_WIDTH_MILS;
        Except
        End;
        Try
            Line.Color := $000000;
        Except
        End;
        SchDoc.AddSchObject(Line);
    Except
        GErrCount := GErrCount + 1;
    End;
End;

{------------------------------------------------------------------------------}
{  Отрисовка: текстовая строка в точке (X, Y)                                  }
{------------------------------------------------------------------------------}
Procedure DrawText(X, Y : Integer; S : String);
Var
    T : ISch_Text;
Begin
    If S = '' Then Exit;
    Try
        T := SchServer.SchObjectFactory(eText, eCreate_Default);
        Try
            T.Location.X := X;
            T.Location.Y := Y;
        Except
            T.X := X;
            T.Y := Y;
        End;
        Try
            T.Text := S;
        Except
            T.TextString := S;
        End;
        Try
            T.Color := $000000;
        Except
        End;
        SchDoc.AddSchObject(T);
    Except
        GErrCount := GErrCount + 1;
    End;
End;

{------------------------------------------------------------------------------}
{  Текст, отцентрированный по горизонтали в полосе [XL..XR]                     }
{------------------------------------------------------------------------------}
Procedure DrawTextCentered(XL, XR, YBottom : Integer; S : String);
Var
    X : Integer;
Begin
    If S = '' Then Exit;
    X := XL + ((XR - XL) - Length(S) * CHAR_WIDTH_MILS) Div 2;
    If X < XL Then X := XL;
    DrawText(X, YBottom, S);
End;

{******************************************************************************}
{*  ГЛАВНАЯ ПРОЦЕДУРА — запускать её через DXP -> Run Script                  *}
{******************************************************************************}
Procedure CreatePartsList;
Var
    Iterator    : ISch_Iterator;
    Component   : ISch_Component;
    Des         : Array Of String;
    Spec        : Array Of String;
    N, Cap      : Integer;
    TotalComps  : Integer;
    D, S        : String;
    I, J        : Integer;
    SheetW, SheetH : Integer;
    TableL, TableR, TableB, TableT, RowH : Integer;
    X0, X1, X2, X3, X4 : Integer;
    MaxRows, DataRows, Rows, Missed : Integer;
    RowHeaderB, RowBottom, TextY : Integer;
    WriteFail, OverflowCount : Integer;
    AnyChanges  : Boolean;
    Msg         : String;
Begin
    SchDoc := SchServer.GetCurrentSchDocument;
    If SchDoc = Nil Then
    Begin
        ShowError('Откройте лист схемы, на котором нужно построить перечень элементов.');
        Exit;
    End;

    GErrCount := 0;
    WriteFail := 0;
    OverflowCount := 0;
    AnyChanges := False;
    N := 0;
    Cap := 0;
    TotalComps := 0;

    { 1. Сбор компонентов, определение наименований, запись SpecForEskd }
    Iterator := SchDoc.SchIterator_Create;
    Iterator.AddFilter_ObjectSet(MkSet(eSchComponent));
    Try
        Component := Iterator.FirstSchObject;
        While Component <> Nil Do
        Begin
            D := GetDesignator(Component);
            If D <> '' Then
            Begin
                TotalComps := TotalComps + 1;
                If N >= Cap Then
                Begin
                    Cap := Cap + 32;
                    SetLength(Des, Cap);
                    SetLength(Spec, Cap);
                End;
                S := ResolveSpec(Component, D);
                Des[N] := D;
                Spec[N] := S;
                N := N + 1;

                If GetParamValue(Component, SPEC_PARAM) = '' Then
                Begin
                    If SetOrCreateParam(Component, SPEC_PARAM, S) Then
                        AnyChanges := True
                    Else
                        WriteFail := WriteFail + 1;
                End;
            End;
            Component := Iterator.NextSchObject;
        End;
    Finally
        SchDoc.SchIterator_Destroy(Iterator);
    End;

    If N = 0 Then
    Begin
        ShowInfo('На листе не найдено компонентов с позиционными обозначениями.');
        Exit;
    End;

    { 2. Сортировка по позиционным обозначениям }
    For I := 1 To N - 1 Do
    Begin
        D := Des[I];
        S := Spec[I];
        J := I - 1;
        While J >= 0 Do
        Begin
            If NaturalCompare(Des[J], D) <= 0 Then Break;
            Des[J + 1] := Des[J];
            Spec[J + 1] := Spec[J];
            J := J - 1;
        End;
        Des[J + 1] := D;
        Spec[J + 1] := S;
    End;

    { 3. Удаление дубликатов обозначений (части многокомпонентных корпусов) }
    J := 0;
    For I := 0 To N - 1 Do
    Begin
        If J > 0 Then
        Begin
            If Uppercase(Des[J - 1]) = Uppercase(Des[I]) Then
                Continue;
        End;
        Des[J] := Des[I];
        Spec[J] := Spec[I];
        J := J + 1;
    End;
    N := J;

    { 4. Геометрия: размер листа и границы таблицы }
    SheetW := Mm(SHEET_W_MM);
    SheetH := Mm(SHEET_H_MM);
    Try
        If (SchDoc.XSize > Mm(100)) And (SchDoc.XSize < Mm(700)) And
           (SchDoc.YSize > Mm(100)) And (SchDoc.YSize < Mm(700)) Then
        Begin
            SheetW := SchDoc.XSize;
            SheetH := SchDoc.YSize;
        End;
    Except
    End;

    TableR := SheetW;
    TableL := TableR - Mm(TABLE_WIDTH_MM);
    TableB := Mm(TITLEBLOCK_H_MM) + Mm(GAP_MM);
    RowH   := Mm(ROW_HEIGHT_MM);

    MaxRows := (SheetH - TableB - Mm(TOP_MARGIN_MM)) Div RowH - 1;
    If MaxRows < 1 Then MaxRows := 1;

    DataRows := N;
    Missed := 0;
    If DataRows > MaxRows Then
    Begin
        Missed := DataRows - MaxRows;
        DataRows := MaxRows;
    End;
    Rows := DataRows + 1;
    TableT := TableB + Rows * RowH;

    { 5. Режим отмены (Ctrl+Z), если поддерживается данной сборкой }
    Try
        SchServer.ProcessControl.PreProcess(SchDoc, '');
    Except
    End;

    { 6. Сетка таблицы }
    X0 := TableL;
    X1 := TableL + Mm(COL1_MM);
    X2 := TableL + Mm(COL1_MM + COL2_MM);
    X3 := TableL + Mm(COL1_MM + COL2_MM + COL3_MM);
    X4 := TableR;

    For I := 0 To Rows Do
        DrawLine(X0, TableB + I * RowH, X4, TableB + I * RowH);
    DrawLine(X0, TableB, X0, TableT);
    DrawLine(X1, TableB, X1, TableT);
    DrawLine(X2, TableB, X2, TableT);
    DrawLine(X3, TableB, X3, TableT);
    DrawLine(X4, TableB, X4, TableT);

    AnyChanges := True;

    { 7. Заголовки граф (первая графа — в две строки) }
    RowHeaderB := TableB + DataRows * RowH;
    DrawTextCentered(X0, X1, RowHeaderB + 195, 'Поз.');
    DrawTextCentered(X0, X1, RowHeaderB + 75, 'обозначение');
    DrawTextCentered(X1, X2, RowHeaderB + (RowH - TEXT_HEIGHT_MILS) Div 2, 'Наименование');
    DrawTextCentered(X2, X3, RowHeaderB + (RowH - TEXT_HEIGHT_MILS) Div 2, 'Кол.');
    DrawTextCentered(X3, X4, RowHeaderB + (RowH - TEXT_HEIGHT_MILS) Div 2, 'Примечание');

    { 8. Строки данных: первая строка списка — под заголовком,
        последняя — над основной надписью }
    For I := 0 To DataRows - 1 Do
    Begin
        RowBottom := TableB + (DataRows - 1 - I) * RowH;
        TextY := RowBottom + (RowH - TEXT_HEIGHT_MILS) Div 2;

        DrawTextCentered(X0, X1, TextY, Des[I]);
        DrawText(X1 + Mm(TEXT_INSET_MM), TextY, Spec[I]);
        If Length(Spec[I]) * CHAR_WIDTH_MILS > (X2 - X1) - Mm(2.0) Then
            OverflowCount := OverflowCount + 1;
        DrawTextCentered(X2, X3, TextY, '1');
        { графа «Примечание» остаётся пустой }
    End;

    { 9. Завершение: перерисовка, отметка изменений, сохранение }
    Try
        SchServer.ProcessControl.PostProcess(SchDoc, '');
    Except
    End;
    Try
        SchDoc.Modified := True;
    Except
    End;
    Try
        SchDoc.GraphicallyInvalid := True;
    Except
    End;
    Try
        Client.ShowDocument(SchDoc);
    Except
    End;
    If AnyChanges Then
    Begin
        Try
            Client.SendMessage('SCH:Document', 'Action=Save', 255, Client.GetCurrentDocument);
        Except
        End;
    End;

    { 10. Отчёт }
    Msg := 'Перечень элементов построен.' + #13#10 +
           'Компонентов на листе: ' + IntToStr(TotalComps) + #13#10 +
           'Строк в таблице: ' + IntToStr(DataRows);
    If Missed > 0 Then
        Msg := Msg + #13#10 + 'Не поместилось строк: ' + IntToStr(Missed) +
               ' (увеличьте лист или уменьшите высоту строки).';
    If OverflowCount > 0 Then
        Msg := Msg + #13#10 + 'Наименований, не влезающих в графу: ' + IntToStr(OverflowCount) + '.';
    If WriteFail > 0 Then
        Msg := Msg + #13#10 + 'Не удалось записать SpecForEskd у компонентов: ' + IntToStr(WriteFail) + '.';
    If GErrCount > 0 Then
        Msg := Msg + #13#10 + 'Ошибок при отрисовке: ' + IntToStr(GErrCount) +
               ' — сообщите разработчику.';
    ShowInfo(Msg);
End;
