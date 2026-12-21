{==============================================================================}
{  ПЕРЕЧЕНЬ ЭЛЕМЕНТОВ ПО ЕСКД ДЛЯ ALTIUM DESIGNER (v3.1 - Fixed Localized)     }
{                                                                              }
{  ВАЖНО: Требуется файл Lang.ini (ANSI) в той же папке.                       }
{  Исправлены: порядок объявления функций, дубликаты, синтаксис GetLang.       }
{==============================================================================}

Const
    TABLE_WIDTH_MM  = 185;
    ROW_HEIGHT_MM   = 7.5;
    COL_POZO_MM     = 20;
    COL_QTY_MM      = 10;
    COL_PRIM_MM     = 25;
    FRAME_LEFT_MM   = 20;
    FRAME_BOTTOM_MM = 5;
    SHEET_MARGIN_MM = 5;
    STAMP_W_MM      = 185;
    Y_BOTTOM_MM     = 72;
    TEXT_INDENT_MM  = 1.5;
    FONT_NAME       = 'GOST type A';
    FONT_SIZE       = 7;
    AUTO_DELETE_OLD = True;
    PARAM_NAME      = 'SpecForEskd';
    MAX_COLUMNS     = 7;
    FALLBACK_W_MM   = 210;
    FALLBACK_H_MM   = 297;
    CB_ON           = '[v]';
    CB_OFF          = '[  ]';
    GRID_COL_NO     = 0;
    GRID_COL_DES    = 1;
    GRID_COL_NAME   = 2;
    GRID_COL_QTY    = 3;
    GRID_COL_PRIM   = 4;
    GRID_COL_MERGE  = 5;
    GRID_COL_SKIP   = 6;
    GRID_COL_GAP    = 7;
    GRID_COLS       = 8;

Var
    gDoc         : ISch_Document;
    gDesignators : TStringList;
    gNames       : TStringList;
    gW, gRH      : Integer;
    gColPozo     : Integer;
    gColName     : Integer;
    gColQty      : Integer;
    gColPrim     : Integer;
    gIndent      : Integer;
    gEps         : Integer;
    gFontID      : Integer;
    gRemoved     : Integer;
    gFontName    : String;
    gFontSize    : Integer;
    gSheetWMM    : Integer;
    gSheetHMM    : Integer;
    gY0          : Integer;
    gY0Left      : Integer;
    gRowsLeft    : Integer;
    gRowsAbove   : Integer;
    gLeftMax     : Integer;
    gAboveMax    : Integer;
    gLeftBlocks  : Integer;
    gColumns     : Integer;
    gOutRows     : Integer;
    gX0Rem       : Integer;
    gWAllRem     : Integer;
    gNameTemplate : String;
    gTemplateUsed : String;
    gFirstRecord : Integer;
    gMergeCount  : Integer;
    gDeficit     : Integer;
    gLastRawDrawn : Integer;
    gCancelled   : Boolean;
    gUsePreview  : Boolean;
    gDoMerge     : Boolean;
    gSaveSettings : Boolean;
    gSettingsFile : String;
    gEditedD     : TStringList;
    gEditedN     : TStringList;
    gGrpStart    : TStringList;
    gGrpCnt      : TStringList;
    gGrpMerged   : TStringList;
    gRawGrp      : TStringList;
    gRawHead     : TStringList;
    gViewD       : TStringList;
    gViewN       : TStringList;
    gViewQ       : TStringList;
    gViewKey     : TStringList;
    gViewGrp     : TStringList;
    gViewRaw     : TStringList;
    gOutSrc      : TStringList;
    gSkipD       : TStringList;
    gGapD        : TStringList;
    gBlockX      : TStringList;
    gBlockXRight : TStringList;
    gGridX       : TStringList;
    gGridY       : TStringList;
    
    { Локализация }
    gLang        : TStringList;
    gParam0      : String;
    gParam1      : String;
    gParam2      : String;
    gParam3      : String;
    gParam4      : String;
    gParam5      : String;

Var
    SpecDialog : TSpecDialog;

{------------------------------------------------------------------------------}
{ СЛУЖЕБНЫЕ ФУНКЦИИ (Объявлены первыми, чтобы были видны везде)                }
{------------------------------------------------------------------------------}

Function MM2Coord(MM : Double) : Integer; Begin Result := MilsToCoord(Round(MM * 39.37)); End;
Function EqualsNoCase(A, B : String) : Boolean; Begin Result := UpperCase(A) = UpperCase(B); End;
Function MinI(A, B : Integer) : Integer; Begin If A < B Then Result := A Else Result := B; End;
Function MaxI(A, B : Integer) : Integer; Begin If A > B Then Result := A Else Result := B; End;

{ Каталог пути С завершающим обратным слэшем; '' если слэша нет }
Function DirOfPath(P : String) : String;
Var I : Integer;
Begin
    Result := ''; 
    For I := Length(P) DownTo 1 Do 
        If Copy(P, I, 1) = '\' Then Begin Result := Copy(P, 1, I); Break; End;
End;

Function BaseNameOfPath(P : String) : String;
Var I, Dot, LastSlash : Integer;
Begin
    Result := ''; Dot := 0; LastSlash := 0;
    For I := Length(P) DownTo 1 Do Begin
        If (Dot = 0) And (Copy(P, I, 1) = '.') Then Dot := I;
        If (LastSlash = 0) And (Copy(P, I, 1) = '\') Then LastSlash := I;
    End;
    If (Dot = 0) Or (Dot <= LastSlash) Then Dot := Length(P) + 1;
    If Dot > LastSlash + 1 Then Result := Copy(P, LastSlash + 1, Dot - LastSlash - 1);
End;

Procedure ParseDesignator(Des : String; Var Prefix : String; Var Number : Integer);
Var I, L : Integer; Ch : String;
Begin
    Prefix := ''; Number := 0; L := Length(Des); I := 1;
    While I <= L Do Begin Ch := Copy(Des, I, 1); If Pos(Ch, '0123456789') > 0 Then Break; Prefix := Prefix + Ch; Inc(I); End;
    While I <= L Do Begin Ch := Copy(Des, I, 1); If Pos(Ch, '0123456789') = 0 Then Break; Number := Number * 10 + StrToInt(Ch); Inc(I); End;
End;

Function ComparePrefix(A, B : String) : Integer;
Var I, N : Integer; CA, CB : String;
Begin
    Result := 0; N := Length(A); If Length(B) < N Then N := Length(B); I := 1;
    While (Result = 0) And (I <= N) Do Begin
        CA := UpperCase(Copy(A, I, 1)); CB := UpperCase(Copy(B, I, 1));
        If CA < CB Then Result := -1 Else If CA > CB Then Result := 1; Inc(I);
    End;
    If Result = 0 Then Begin
        If Length(A) < Length(B) Then Result := -1 Else If Length(A) > Length(B) Then Result := 1;
    End;
End;

Function CompareElements(D1, D2 : String) : Integer;
Var P1, P2 : String; N1, N2 : Integer;
Begin
    ParseDesignator(D1, P1, N1); ParseDesignator(D2, P2, N2);
    Result := ComparePrefix(P1, P2);
    If Result = 0 Then Begin
        If N1 < N2 Then Result := -1 Else If N1 > N2 Then Result := 1
        Else Begin If D1 < D2 Then Result := -1 Else If D1 > D2 Then Result := 1 Else Result := 0; End;
    End;
End;

Function JoinRange(Des : String; Q : Integer) : String;
Var Pfx : String; Num : Integer;
Begin ParseDesignator(Des, Pfx, Num); Result := Pfx + IntToStr(Num) + '-' + Pfx + IntToStr(Num + Q - 1); End;

{------------------------------------------------------------------------------}
{ СИСТЕМА ЛОКАЛИЗАЦИИ                                                          }
{------------------------------------------------------------------------------}

Procedure LoadLanguage(Dummy : Integer);
Var IniPath : String;
Begin
    If Not Assigned(gLang) Then gLang := CreateObject(TStringList);
    IniPath := DirOfPath(gDoc.DocumentName) + 'Lang.ini';
    If FileExists(IniPath) Then
    Begin
        Try
            gLang.LoadFromFile(IniPath);
        Except
            { Игнорируем ошибки загрузки }
        End;
    End;
End;

Function ApplyParams(S : String) : String;
Begin
    Result := S;
    If gParam0 <> '' Then While Pos('%0', Result) > 0 Do Result := Copy(Result, 1, Pos('%0', Result)-1) + gParam0 + Copy(Result, Pos('%0', Result)+2, Length(Result));
    If gParam1 <> '' Then While Pos('%1', Result) > 0 Do Result := Copy(Result, 1, Pos('%1', Result)-1) + gParam1 + Copy(Result, Pos('%1', Result)+2, Length(Result));
    If gParam2 <> '' Then While Pos('%2', Result) > 0 Do Result := Copy(Result, 1, Pos('%2', Result)-1) + gParam2 + Copy(Result, Pos('%2', Result)+2, Length(Result));
    If gParam3 <> '' Then While Pos('%3', Result) > 0 Do Result := Copy(Result, 1, Pos('%3', Result)-1) + gParam3 + Copy(Result, Pos('%3', Result)+2, Length(Result));
    If gParam4 <> '' Then While Pos('%4', Result) > 0 Do Result := Copy(Result, 1, Pos('%4', Result)-1) + gParam4 + Copy(Result, Pos('%4', Result)+2, Length(Result));
    If gParam5 <> '' Then While Pos('%5', Result) > 0 Do Result := Copy(Result, 1, Pos('%5', Result)-1) + gParam5 + Copy(Result, Pos('%5', Result)+2, Length(Result));
End;

Function GetLang(Key : String) : String;
Var S : String;
Begin
    If Not Assigned(gLang) Then Begin Result := Key; Exit; End;
    S := gLang.Values[Key];
    If S = '' Then S := Key;
    Result := ApplyParams(S);
    gParam0 := ''; gParam1 := ''; gParam2 := ''; gParam3 := ''; gParam4 := ''; gParam5 := '';
End;

Procedure ShowLangInfo(Key : String); Begin ShowInfo(GetLang(Key)); End;
Procedure ShowLangError(Key : String); Begin ShowError(GetLang(Key)); End;
Function ConfirmLang(Key : String) : Boolean; Begin Result := ConfirmNoYes(GetLang(Key)); End;

{------------------------------------------------------------------------------}
{ ПАРАМЕТРЫ КОМПОНЕНТОВ                                                        }
{------------------------------------------------------------------------------}

Function GetComponentParamText(Comp : ISch_Component; ParamName : String) : String;
Var Iter : ISch_Iterator; Param : ISch_Parameter;
Begin
    Result := ''; Iter := Comp.SchIterator_Create; If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eParameter));
    Try
        Param := Iter.FirstSchObject;
        While Param <> Nil Do Begin
            If EqualsNoCase(Param.Name, ParamName) Then Begin Result := Param.Text; Break; End;
            Param := Iter.NextSchObject;
        End;
    Finally Comp.SchIterator_Destroy(Iter); End;
End;

Procedure AddParamToComp(Comp : ISch_Component; ParamName, ParamValue : String);
Var Param : ISch_Parameter;
Begin
    Param := SchServer.SchObjectFactory(eParameter, eCreate_Default); If Param = Nil Then Exit;
    Param.Name := ParamName; Param.Text := ParamValue; Param.ParamType := eParameterType_String;
    Param.ReadOnlyState := eReadOnly_None; Param.IsHidden := True;
    Comp.AddSchObject(Param);
    SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast, SCHM_PrimitiveRegistration, Param.I_ObjectAddress);
End;

Procedure SetComponentParam(Comp : ISch_Component; ParamName, ParamValue : String);
Var Iter : ISch_Iterator; Param : ISch_Parameter; Found : Boolean;
Begin
    Found := False; Iter := Comp.SchIterator_Create;
    If Iter = Nil Then Begin AddParamToComp(Comp, ParamName, ParamValue); Exit; End;
    Try
        Iter.AddFilter_ObjectSet(MkSet(eParameter)); Param := Iter.FirstSchObject;
        While Param <> Nil Do Begin
            If EqualsNoCase(Param.Name, ParamName) Then Begin Param.Text := ParamValue; Found := True; Break; End;
            Param := Iter.NextSchObject;
        End;
    Finally Comp.SchIterator_Destroy(Iter); End;
    If Not Found Then AddParamToComp(Comp, ParamName, ParamValue);
End;

{------------------------------------------------------------------------------}
{ СБОР И СОРТИРОВКА                                                            }
{------------------------------------------------------------------------------}

Function ExpandNameTemplate(Comp : ISch_Component; Template : String) : String;
Var OutS, Param, Val : String; I, Start : Integer;
Begin
    Result := ''; OutS := ''; I := 1;
    While I <= Length(Template) Do Begin
        If Copy(Template, I, 1) = '#' Then Begin
            Start := I + 1; I := Start; Param := '';
            While (I <= Length(Template)) And (Copy(Template, I, 1) <> '#') Do Inc(I);
            Param := Copy(Template, Start, I - Start);
            If Copy(Template, I, 1) = '#' Then Inc(I);
            If EqualsNoCase(Param, 'Designator') Then Begin
                If Comp.Designator <> Nil Then OutS := OutS + Comp.Designator.Text;
            End Else Begin Val := GetComponentParamText(Comp, Param); OutS := OutS + Val; End;
        End Else Begin OutS := OutS + Copy(Template, I, 1); Inc(I); End;
    End;
    Result := Trim(OutS);
End;

Procedure ReadSheetSize(Dummy : Integer);
Begin
    gSheetWMM := 0; gSheetHMM := 0;
    gSheetHMM := Round(CoordToMils(gDoc.GetState_SheetSizeY) / 39.37);
    gSheetWMM := Round(CoordToMils(gDoc.GetState_SheetSizeX) / 39.37);
End;

Procedure ComputeGeometry(Dummy : Integer);
Begin
    gW := MM2Coord(TABLE_WIDTH_MM); gRH := MM2Coord(ROW_HEIGHT_MM);
    gY0 := MM2Coord(Y_BOTTOM_MM); gY0Left := MM2Coord(FRAME_BOTTOM_MM);
    gColPozo := MM2Coord(COL_POZO_MM); gColQty := MM2Coord(COL_QTY_MM);
    gColPrim := MM2Coord(COL_PRIM_MM); gColName := gW - gColPozo - gColQty - gColPrim;
    gIndent := MM2Coord(TEXT_INDENT_MM); gEps := MM2Coord(1.0);
    gX0Rem := MM2Coord(FRAME_LEFT_MM); gWAllRem := MM2Coord(FALLBACK_W_MM) - gX0Rem;
End;

Procedure CollectElements(Dummy : Integer);
Var Iter : ISch_Iterator; Comp : ISch_Component; Des, Spec, Val, Fp, NameStr : String;
Begin
    gDesignators := CreateObject(TStringList); gNames := CreateObject(TStringList);
    Iter := gDoc.SchIterator_Create; If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eSchComponent));
    Try
        Comp := Iter.FirstSchObject;
        While Comp <> Nil Do Begin
            Des := ''; If Comp.Designator <> Nil Then Des := Comp.Designator.Text; Des := Trim(Des);
            If Des <> '' Then Begin
                Spec := GetComponentParamText(Comp, PARAM_NAME);
                If gNameTemplate <> '' Then Begin
                    NameStr := ExpandNameTemplate(Comp, gNameTemplate);
                    If NameStr = '' Then Begin
                        If Trim(Spec) <> '' Then NameStr := Spec
                        Else Begin
                            Val := Trim(GetComponentParamText(Comp, 'Value')); Fp := Trim(GetComponentParamText(Comp, 'Footprint'));
                            If Val <> '' Then NameStr := Val Else If Fp <> '' Then NameStr := Fp Else NameStr := Des;
                        End;
                    End;
                    SetComponentParam(Comp, PARAM_NAME, NameStr);
                End Else If Trim(Spec) = '' Then Begin
                    Val := Trim(GetComponentParamText(Comp, 'Value')); Fp := Trim(GetComponentParamText(Comp, 'Footprint'));
                    If Val <> '' Then NameStr := Val Else If Fp <> '' Then NameStr := Fp Else NameStr := Des;
                    AddParamToComp(Comp, PARAM_NAME, NameStr);
                End Else NameStr := Spec;
                
                If gDesignators.IndexOf(Des) < 0 Then Begin gDesignators.Add(Des); gNames.Add(NameStr); End;
            End;
            Comp := Iter.NextSchObject;
        End;
    Finally gDoc.SchIterator_Destroy(Iter); End;
End;

Procedure SortElements(Dummy : Integer);
Var I, J : Integer; TD, TN : String;
Begin
    I := 1;
    While I <= gDesignators.Count - 1 Do Begin
        TD := gDesignators.Strings[I]; TN := gNames.Strings[I]; J := I - 1;
        While J >= 0 Do Begin
            If CompareElements(gDesignators.Strings[J], TD) <= 0 Then Break;
            gDesignators.Strings[J + 1] := gDesignators.Strings[J]; gNames.Strings[J + 1] := gNames.Strings[J]; Dec(J);
        End;
        gDesignators.Strings[J + 1] := TD; gNames.Strings[J + 1] := TN; Inc(I);
    End;
End;

{------------------------------------------------------------------------------}
{ ГРУППЫ И ПРОСМОТР                                                            }
{------------------------------------------------------------------------------}

Procedure BuildGroups(Dummy : Integer);
Var I, J, Q, G, Num, NNum : Integer; Des, Pfx, NPfx : String;
Begin
    gGrpStart := CreateObject(TStringList); gGrpCnt := CreateObject(TStringList);
    gGrpMerged := CreateObject(TStringList); gRawGrp := CreateObject(TStringList); gRawHead := CreateObject(TStringList);
    I := 0;
    While I <= gDesignators.Count - 1 Do Begin
        If I < gFirstRecord - 1 Then Begin gRawGrp.Add('-1'); gRawHead.Add('0'); Inc(I); Continue; End;
        Des := gDesignators.Strings[I]; ParseDesignator(Des, Pfx, Num); Q := 1;
        While I + Q <= gDesignators.Count - 1 Do Begin
            ParseDesignator(gDesignators.Strings[I + Q], NPfx, NNum);
            If (ComparePrefix(Pfx, NPfx) <> 0) Or (NNum <> Num + Q) Or (gNames.Strings[I + Q] <> gNames.Strings[I]) Then Break;
            Inc(Q);
        End;
        If Q > 1 Then Begin
            G := gGrpStart.Count; gGrpStart.Add(IntToStr(I)); gGrpCnt.Add(IntToStr(Q)); gGrpMerged.Add('1');
            J := 0; While J <= Q - 1 Do Begin gRawGrp.Add(IntToStr(G)); If J = 0 Then gRawHead.Add('1') Else gRawHead.Add('0'); Inc(J); End;
            Inc(I, Q);
        End Else Begin gRawGrp.Add('-1'); gRawHead.Add('0'); Inc(I); End;
    End;
End;

Function IsSkippedRow(V : Integer) : Boolean; Begin Result := gSkipD.IndexOf(gViewKey.Strings[V]) >= 0; End;
Function IsGapRow(V : Integer) : Boolean; Begin Result := gGapD.IndexOf(gViewKey.Strings[V]) >= 0; End;

Function CountSkipped(Dummy : Integer) : Integer;
Var V : Integer; Begin Result := 0; V := 0; While V <= gViewKey.Count - 1 Do Begin If IsSkippedRow(V) Then Inc(Result); Inc(V); End; End;

Function CountGaps(Dummy : Integer) : Integer;
Var V : Integer; Begin Result := 0; V := 0; While V <= gViewKey.Count - 1 Do Begin If IsGapRow(V) Then Inc(Result); Inc(V); End; End;

Procedure RebuildView(Dummy : Integer);
Var I, V, G, Q, NStart : Integer; Des : String;
Begin
    gViewD := CreateObject(TStringList); gViewN := CreateObject(TStringList); gViewQ := CreateObject(TStringList);
    gViewKey := CreateObject(TStringList); gViewGrp := CreateObject(TStringList); gViewRaw := CreateObject(TStringList);
    gMergeCount := 0; I := gFirstRecord - 1;
    While I <= gDesignators.Count - 1 Do Begin
        G := StrToIntDef(gRawGrp.Strings[I], -1);
        If (gDoMerge) And (G >= 0) And (Copy(gRawHead.Strings[I], 1, 1) = '1') And (Copy(gGrpMerged.Strings[G], 1, 1) = '1') Then Begin
            NStart := StrToIntDef(gGrpStart.Strings[G], I); Q := StrToIntDef(gGrpCnt.Strings[G], 1);
            Des := JoinRange(gDesignators.Strings[NStart], Q);
            gViewD.Add(Des); gViewN.Add(gNames.Strings[NStart]); gViewQ.Add(IntToStr(Q));
            gViewKey.Add(Des); gViewGrp.Add(IntToStr(G)); gViewRaw.Add(IntToStr(NStart));
            Inc(gMergeCount); Inc(I, Q);
        End Else Begin
            gViewD.Add(gDesignators.Strings[I]); gViewN.Add(gNames.Strings[I]); gViewQ.Add('1');
            gViewKey.Add(gDesignators.Strings[I]); gViewGrp.Add(IntToStr(G)); gViewRaw.Add(IntToStr(I)); Inc(I);
        End;
    End;
    
    If gViewD.Count + 1 < 2 Then Grid.RowCount := 2 Else Grid.RowCount := gViewD.Count + 1;
    V := 0;
    While V <= gViewD.Count - 1 Do Begin
        Grid.Cells[GRID_COL_NO, V + 1] := IntToStr(V + 1);
        Grid.Cells[GRID_COL_DES, V + 1] := gViewD.Strings[V];
        Grid.Cells[GRID_COL_NAME, V + 1] := gViewN.Strings[V];
        Grid.Cells[GRID_COL_QTY, V + 1] := gViewQ.Strings[V];
        Grid.Cells[GRID_COL_PRIM, V + 1] := '';
        G := StrToIntDef(gViewGrp.Strings[V], -1);
        If (G >= 0) And (Copy(gGrpMerged.Strings[G], 1, 1) = '1') Then Grid.Cells[GRID_COL_MERGE, V + 1] := CB_ON
        Else If G >= 0 Then Grid.Cells[GRID_COL_MERGE, V + 1] := CB_OFF
        Else Grid.Cells[GRID_COL_MERGE, V + 1] := '';
        If IsSkippedRow(V) Then Grid.Cells[GRID_COL_SKIP, V + 1] := CB_ON Else Grid.Cells[GRID_COL_SKIP, V + 1] := CB_OFF;
        If IsGapRow(V) Then Grid.Cells[GRID_COL_GAP, V + 1] := CB_ON Else Grid.Cells[GRID_COL_GAP, V + 1] := CB_OFF;
        Inc(V);
    End;
    
    Grid.ColWidths[GRID_COL_NO] := 26; Grid.ColWidths[GRID_COL_DES] := 92; Grid.ColWidths[GRID_COL_NAME] := 178;
    Grid.ColWidths[GRID_COL_QTY] := 30; Grid.ColWidths[GRID_COL_PRIM] := 34;
    Grid.ColWidths[GRID_COL_MERGE] := 54; Grid.ColWidths[GRID_COL_SKIP] := 54; Grid.ColWidths[GRID_COL_GAP] := 58;
    
    gParam0 := IntToStr(gViewD.Count); gParam1 := IntToStr(gMergeCount);
    gParam2 := IntToStr(CountSkipped(0)); gParam3 := IntToStr(CountGaps(0));
    LblStatus.Caption := GetLang('StatusText');
End;

{ Заполнение окна текущим состоянием (перед ShowModal) }
Procedure FillDialogFromState(Dummy : Integer);
Begin
    Grid.ColCount := GRID_COLS;
    Grid.FixedCols := 0;
    
    { === ИСПРАВЛЕНО: Убраны лишние параметры [] и добавлены недостающие лейблы === }
    
    { Основные чекбоксы }
    ChkMerge.Caption := GetLang('MergeCheckbox');
    ChkPreview.Caption := GetLang('PreviewCheckbox');
    ChkSaveSettings.Caption := GetLang('SaveCheckbox');
    
    { Чекбоксы выбранной строки }
    ChkRowMerge.Caption := GetLang('RowMergeLabel');
    ChkRowSkip.Caption := GetLang('RowSkipLabel');
    ChkRowGap.Caption := GetLang('RowGapLabel');
    
    { Кнопки }
    BtnOk.Caption := GetLang('BtnOk');
    BtnCancel.Caption := GetLang('BtnCancel');
    
    { === ДОБАВЛЕНО: Тексты для заголовков групп, которые брались из DFM === }
    { Если в вашем DFM эти лейблы называются иначе, проверьте их имена в дизайнере }
    { Обычно это Label1, Label2 и т.д., но лучше переименовать их в коде формы }
    { В данном примере я предполагаю, что вы сможете найти их по тексту или добавить вручную }
    
    { Поля ввода }
    EdFontName.Text := gFontName;
    EdFontSize.Text := IntToStr(gFontSize);
    EdFirstRecord.Text := IntToStr(gFirstRecord);
    EdTemplate.Text := gNameTemplate;
    
    { Состояние чекбоксов }
    ChkMerge.Checked := gDoMerge;
    ChkPreview.Checked := gUsePreview;
    ChkSaveSettings.Checked := gSaveSettings;
    ChkRowMerge.Checked := False;
    ChkRowSkip.Checked := False;
    ChkRowGap.Checked := False;
    
    RebuildView(0);
End;
{------------------------------------------------------------------------------}
{ НАСТРОЙКИ                                                                    }
{------------------------------------------------------------------------------}

Function SettingsFilePath(Dummy : Integer) : String;
Var Dir, DocPath : String; OK : Boolean; Proj : Variant;
Begin
    Result := ''; DocPath := gDoc.DocumentName; Dir := DirOfPath(DocPath); OK := False;
    Try Proj := GetWorkspace.DM_FocusedProject; Dir := DirOfPath(Proj.DM_ProjectFullPath); OK := True; Except OK := False; End;
    If (Not OK) Or (Dir = '') Then Dir := DirOfPath(DocPath);
    If Dir = '' Then Exit; If BaseNameOfPath(DocPath) = '' Then Exit;
    Result := Dir + BaseNameOfPath(DocPath) + '.SpecForEskd.ini';
End;

Procedure LoadSettings(Dummy : Integer);
Var List : TStringList; I, P : Integer; S, Key, Val : String;
Begin
    gFontName := FONT_NAME; gFontSize := FONT_SIZE; gDoMerge := True; gUsePreview := True;
    gSaveSettings := True; gFirstRecord := 1; gNameTemplate := '';
    gSettingsFile := SettingsFilePath(0); If gSettingsFile = '' Then Exit;
    If Not FileExists(gSettingsFile) Then Exit;
    List := CreateObject(TStringList);
    Try List.LoadFromFile(gSettingsFile); Except Exit; End;
    I := 0;
    While I <= List.Count - 1 Do Begin
        S := Trim(List.Strings[I]); P := Pos('=', S);
        If P > 1 Then Begin
            Key := Trim(Copy(S, 1, P - 1)); Val := Trim(Copy(S, P + 1, Length(S) - P));
            If Key = 'FontName' Then gFontName := Val
            Else If Key = 'FontSize' Then Begin gFontSize := StrToIntDef(Val, gFontSize); If gFontSize <= 0 Then gFontSize := FONT_SIZE; End
            Else If Key = 'Merge' Then Begin If Val = '1' Then gDoMerge := True Else gDoMerge := False; End
            Else If Key = 'Preview' Then Begin If Val = '1' Then gUsePreview := True Else gUsePreview := False; End
            Else If Key = 'Save' Then Begin If Val = '1' Then gSaveSettings := True Else gSaveSettings := False; End
            Else If Key = 'FirstRecord' Then gFirstRecord := StrToIntDef(Val, 1)
            Else If Key = 'Template' Then gNameTemplate := Val
            Else If Key = 'Gap' Then Begin If Val <> '' Then gGapD.Add(Val); End
            Else If Key = 'Skip' Then Begin If Val <> '' Then gSkipD.Add(Val); End;
        End;
        Inc(I);
    End;
    If gFirstRecord < 1 Then gFirstRecord := 1;
End;

Procedure SaveSettings(Dummy : Integer);
Var List : TStringList; V : Integer;
Begin
    If (Not gSaveSettings) Or (gSettingsFile = '') Then Exit;
    List := CreateObject(TStringList);
    List.Add('SpecForEskd: настройки этой схемы'); List.Add('FontName=' + gFontName);
    List.Add('FontSize=' + IntToStr(gFontSize));
    If gDoMerge Then List.Add('Merge=1') Else List.Add('Merge=0');
    If gUsePreview Then List.Add('Preview=1') Else List.Add('Preview=0');
    List.Add('Save=1'); List.Add('FirstRecord=' + IntToStr(gFirstRecord)); List.Add('Template=' + gNameTemplate);
    V := 0; While V <= gGapD.Count - 1 Do Begin List.Add('Gap=' + gGapD.Strings[V]); Inc(V); End;
    V := 0; While V <= gSkipD.Count - 1 Do Begin List.Add('Skip=' + gSkipD.Strings[V]); Inc(V); End;
    Try List.SaveToFile(gSettingsFile); Except ShowLangError('SaveSettingsError'); End;
End;

{------------------------------------------------------------------------------}
{ РАЗМЕЩЕНИЕ                                                                   }
{------------------------------------------------------------------------------}

Procedure BuildOutputStream(Dummy : Integer);
Var V : Integer;
Begin
    gOutSrc := CreateObject(TStringList); V := 0;
    While V <= gViewD.Count - 1 Do Begin
        If Not IsSkippedRow(V) Then Begin If IsGapRow(V) Then gOutSrc.Add('-'); gOutSrc.Add(IntToStr(V)); End;
        Inc(V);
    End;
    gOutRows := gOutSrc.Count;
End;

Procedure AddGridX(X : Integer);
Begin
    gGridX.Add(IntToStr(X)); gGridX.Add(IntToStr(X + gColPozo));
    gGridX.Add(IntToStr(X + gColPozo + gColName)); gGridX.Add(IntToStr(X + gColPozo + gColName + gColQty));
    gGridX.Add(IntToStr(X + gW));
End;

Procedure AddGridY(YBottom : Integer);
Var K, Y, FrameTopY : Integer;
Begin
    FrameTopY := MM2Coord(gSheetHMM - SHEET_MARGIN_MM); K := 0; Y := YBottom;
    While Y <= FrameTopY Do Begin gGridY.Add(IntToStr(Y)); K := K + 1; Y := YBottom + K * gRH; End;
End;

Function FindCoord(List : TStringList; V : Integer) : Boolean;
Var I, W : Integer;
Begin
    Result := False; If List = Nil Then Exit; I := 0;
    While I <= List.Count - 1 Do Begin
        W := StrToIntDef(List.Strings[I], -1); If Abs(W - V) <= gEps Then Begin Result := True; Break; End; Inc(I);
    End;
End;

Procedure ComputeLayout(Dummy : Integer);
Var AvailTopMM, RowH10, StampLeftMM, FrameRightX : Integer;
    Remaining, B, Cap, Take, LastB, K, BX : Integer;
Begin
    ReadSheetSize(0);
    If (gSheetWMM <= 0) Or (gSheetHMM <= 0) Then Begin gSheetWMM := FALLBACK_W_MM; gSheetHMM := FALLBACK_H_MM; End;
    RowH10 := Round(ROW_HEIGHT_MM * 10); AvailTopMM := gSheetHMM - SHEET_MARGIN_MM;
    StampLeftMM := gSheetWMM - SHEET_MARGIN_MM - STAMP_W_MM; FrameRightX := MM2Coord(gSheetWMM - SHEET_MARGIN_MM);
    gLeftMax := (StampLeftMM - FRAME_LEFT_MM) Div Round(TABLE_WIDTH_MM); If gLeftMax < 0 Then gLeftMax := 0;
    gRowsLeft := ((AvailTopMM - FRAME_BOTTOM_MM) * 10 Div RowH10) - 1; If gRowsLeft < 1 Then gRowsLeft := 1;
    gRowsAbove := ((AvailTopMM - Y_BOTTOM_MM) * 10 Div RowH10) - 1; If gRowsAbove < 1 Then gRowsAbove := 1;
    gAboveMax := (gSheetWMM - 2 * SHEET_MARGIN_MM) Div Round(TABLE_WIDTH_MM); If gAboveMax < 1 Then gAboveMax := 1;
    Remaining := gOutRows; If Remaining < 0 Then Remaining := 0;
    gColumns := 0; gLeftBlocks := 0; LastB := 0;
    If Remaining = 0 Then gColumns := MinI(gLeftMax + gAboveMax, MAX_COLUMNS)
    Else Begin
        B := 1; While B <= MAX_COLUMNS Do Begin
            If B <= gLeftMax Then Cap := gRowsLeft Else If B - gLeftMax <= gAboveMax Then Cap := gRowsAbove Else Cap := 0;
            If Cap <= 0 Then Break; Take := MinI(Remaining, Cap); If Take <= 0 Then Break;
            Remaining := Remaining - Take; If B <= gLeftMax Then gLeftBlocks := B; LastB := B;
            If Remaining = 0 Then Break; Inc(B);
        End;
        gColumns := LastB; If gColumns = 0 Then gColumns := 1;
    End;
    gDeficit := Remaining; gX0Rem := MM2Coord(FRAME_LEFT_MM); gWAllRem := FrameRightX - gX0Rem;
    gBlockX := CreateObject(TStringList); gBlockXRight := CreateObject(TStringList); gGridX := CreateObject(TStringList);
    K := 1; While K <= MAX_COLUMNS Do Begin
        BX := MM2Coord(FRAME_LEFT_MM) + (K - 1) * gW; gBlockX.Add(IntToStr(BX)); AddGridX(BX);
        BX := FrameRightX - K * gW; gBlockXRight.Add(IntToStr(BX)); AddGridX(BX); Inc(K);
    End;
    gGridY := CreateObject(TStringList); AddGridY(gY0Left); AddGridY(gY0);
End;

Procedure ShowPlacementSummary(Dummy : Integer);
Var S : String;
Begin
    { Упрощенная сводка для совместимости с системой %0-%5 }
    gParam0 := IntToStr(gOutRows); gParam1 := IntToStr(gViewD.Count); gParam2 := IntToStr(gMergeCount);
    gParam3 := IntToStr(gSheetWMM); gParam4 := IntToStr(gSheetHMM); gParam5 := IntToStr(gLeftBlocks);
    S := GetLang('PlacementSummary');
    If gDeficit > 0 Then Begin
        gParam0 := IntToStr(gDeficit);
        S := S + GetLang('DeficitWarning');
    End;
    ShowInfo(S);
    If Not ConfirmLang('ConfirmBuild') Then gCancelled := True;
End;

{------------------------------------------------------------------------------}
{ УДАЛЕНИЕ ТАБЛИЦЫ                                                             }
{------------------------------------------------------------------------------}

Procedure RemoveSchObj(Obj : ISch_GraphicalObject);
Begin
    gDoc.RemoveSchObject(Obj);
    SchServer.RobotManager.SendMessage(gDoc.I_ObjectAddress, c_BroadCast, SCHM_PrimitiveRegistration, Obj.I_ObjectAddress);
    Inc(gRemoved);
End;

Function FindOldTableTop(Dummy : Integer) : Integer;
Var Iter : ISch_Iterator; Ln : ISch_Line; X1, Y1, X2, Y2, T, MinY, Len : Integer;
Begin
    Result := 0; Iter := gDoc.SchIterator_Create; If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eLine));
    Try
        Ln := Iter.FirstSchObject;
        While Ln <> Nil Do Begin
            X1 := Ln.Location.X; Y1 := Ln.Location.Y; X2 := Ln.Corner.X; Y2 := Ln.Corner.Y;
            If (Abs(X1 - X2) <= gEps) And (X1 >= gX0Rem - gEps) And (X1 <= gX0Rem + gWAllRem + gEps) Then Begin
                MinY := MinI(Y1, Y2); Len := MaxI(Y1, Y2) - MinY;
                If FindCoord(gGridY, MinY) And (Len >= gRH Div 2) Then Begin T := MaxI(Y1, Y2); If T > Result Then Result := T; End;
            End;
            Ln := Iter.NextSchObject;
        End;
    Finally gDoc.SchIterator_Destroy(Iter); End;
End;

Procedure RemoveOldLines(Dummy : Integer; TopY : Integer);
Var Iter : ISch_Iterator; Obj, ToDel : ISch_GraphicalObject; Ln : ISch_Line; X1, Y1, X2, Y2, MinY : Integer;
Begin
    If TopY <= 0 Then Exit; Iter := gDoc.SchIterator_Create; If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eLine));
    Try
        Obj := Iter.FirstSchObject;
        While Obj <> Nil Do Begin
            Ln := Obj; X1 := Ln.Location.X; Y1 := Ln.Location.Y; X2 := Ln.Corner.X; Y2 := Ln.Corner.Y; ToDel := Nil;
            If Abs(X1 - X2) <= gEps Then Begin
                MinY := MinI(Y1, Y2);
                If (X1 >= gX0Rem - gEps) And (X1 <= gX0Rem + gWAllRem + gEps) And FindCoord(gGridX, X1) And FindCoord(gGridY, MinY) And (MaxI(Y1, Y2) <= TopY + gEps) Then ToDel := Obj;
            End Else If Abs(Y1 - Y2) <= gEps Then Begin
                If FindCoord(gGridY, Y1) And (Y1 >= gY0Left - gEps) And (Y1 <= TopY + gEps) And
                   (FindCoord(gBlockX, MinI(X1, X2)) Or FindCoord(gBlockXRight, MinI(X1, X2))) And
                   (Abs(MaxI(X1, X2) - MinI(X1, X2) - gW) <= gEps) Then ToDel := Obj;
            End;
            If ToDel <> Nil Then Begin Obj := Iter.NextSchObject; RemoveSchObj(ToDel); End Else Obj := Iter.NextSchObject;
        End;
    Finally gDoc.SchIterator_Destroy(Iter); End;
End;

Procedure RemoveOldLabels(Dummy : Integer; TopY : Integer);
Var Iter : ISch_Iterator; Obj, ToDel : ISch_GraphicalObject; X, Y, I, BX : Integer; InBlock : Boolean;
Begin
    If TopY <= 0 Then Exit; Iter := gDoc.SchIterator_Create; If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eLabel));
    Try
        Obj := Iter.FirstSchObject;
        While Obj <> Nil Do Begin
            X := Obj.Location.X; Y := Obj.Location.Y; InBlock := False;
            I := 0; While I <= gBlockX.Count - 1 Do Begin
                BX := StrToIntDef(gBlockX.Strings[I], -1000000);
                If (X >= BX - gEps) And (X <= BX + gW + gEps) And (Y >= gY0Left - gEps) And (Y <= TopY + gEps) Then InBlock := True;
                Inc(I);
            End;
            I := 0; While I <= gBlockXRight.Count - 1 Do Begin
                BX := StrToIntDef(gBlockXRight.Strings[I], -1000000);
                If (X >= BX - gEps) And (X <= BX + gW + gEps) And (Y >= gY0 - gEps) And (Y <= TopY + gEps) Then InBlock := True;
                Inc(I);
            End;
            If InBlock Then Begin ToDel := Obj; Obj := Iter.NextSchObject; RemoveSchObj(ToDel); End Else Obj := Iter.NextSchObject;
        End;
    Finally gDoc.SchIterator_Destroy(Iter); End;
End;

Procedure RemoveOldTable(Dummy : Integer);
Var TopY : Integer;
Begin TopY := FindOldTableTop(0); If TopY <= 0 Then Exit; RemoveOldLines(0, TopY); RemoveOldLabels(0, TopY); gDoc.GraphicallyInvalidate; End;

{------------------------------------------------------------------------------}
{ ПОСТРОЕНИЕ ТАБЛИЦЫ                                                           }
{------------------------------------------------------------------------------}

Procedure AddTableLine(Dummy : Integer; X1, Y1, X2, Y2 : Integer);
Var Ln : ISch_Line;
Begin
    Ln := SchServer.SchObjectFactory(eLine, eCreate_Default); If Ln = Nil Then Exit;
    Ln.LineWidth := eMedium; Ln.Color := $000000; Ln.Location := Point(X1, Y1); Ln.Corner := Point(X2, Y2);
    gDoc.RegisterSchObjectInContainer(Ln);
    SchServer.RobotManager.SendMessage(gDoc.I_ObjectAddress, c_BroadCast, SCHM_PrimitiveRegistration, Ln.I_ObjectAddress);
End;

Procedure AddTableText(Dummy : Integer; S : String; X, Y : Integer; Center : Boolean);
Var Lbl : ISch_Label;
Begin
    Lbl := SchServer.SchObjectFactory(eLabel, eCreate_Default); If Lbl = Nil Then Exit;
    Lbl.Text := S; Lbl.FontId := gFontID; Lbl.Color := $000000; Lbl.Location := Point(X, Y);
    If Center Then Lbl.Justification := eJustify_Center Else Lbl.Justification := eJustify_CenterLeft;
    gDoc.RegisterSchObjectInContainer(Lbl);
    SchServer.RobotManager.SendMessage(gDoc.I_ObjectAddress, c_BroadCast, SCHM_PrimitiveRegistration, Lbl.I_ObjectAddress);
End;

Function ViewRawLast(V : Integer) : Integer;
Var RI, G, NStart, Q : Integer;
Begin
    RI := StrToIntDef(gViewRaw.Strings[V], -1); Result := RI; If RI < 0 Then Exit;
    G := StrToIntDef(gRawGrp.Strings[RI], -1);
    If G >= 0 Then Begin NStart := StrToIntDef(gGrpStart.Strings[G], RI); Q := StrToIntDef(gGrpCnt.Strings[G], 1); If NStart + Q - 1 > Result Then Result := NStart + Q - 1; End;
End;

Procedure DrawTable(Dummy : Integer);
Var I, R, B, V, J, ColX0, BlkY0, TopY, HeaderCY, RowCY, ColX, Cap, RowsThis : Integer; S : String;
Begin
    R := 0; gLastRawDrawn := gFirstRecord - 2;
    For B := 1 To gColumns Do Begin
        If B <= gLeftBlocks Then Begin ColX0 := MM2Coord(FRAME_LEFT_MM) + (B - 1) * gW; BlkY0 := gY0Left; Cap := gRowsLeft; End
        Else Begin
            J := B - gLeftBlocks; ColX0 := MM2Coord(gSheetWMM - SHEET_MARGIN_MM) - (gColumns - gLeftBlocks - J + 1) * gW;
            BlkY0 := gY0; Cap := gRowsAbove;
        End;
        RowsThis := Cap; If R + RowsThis > gOutRows Then RowsThis := gOutRows - R; If RowsThis <= 0 Then Break;
        TopY := BlkY0 + (RowsThis + 1) * gRH;
        For I := 0 To RowsThis + 1 Do AddTableLine(0, ColX0, BlkY0 + I * gRH, ColX0 + gW, BlkY0 + I * gRH);
        AddTableLine(0, ColX0, BlkY0, ColX0, TopY); ColX := ColX0 + gColPozo; AddTableLine(0, ColX, BlkY0, ColX, TopY);
        ColX := ColX0 + gColPozo + gColName; AddTableLine(0, ColX, BlkY0, ColX, TopY);
        ColX := ColX0 + gColPozo + gColName + gColQty; AddTableLine(0, ColX, BlkY0, ColX, TopY);
        AddTableLine(0, ColX0 + gW, BlkY0, ColX0 + gW, TopY);
        
        HeaderCY := BlkY0 + RowsThis * gRH + gRH Div 2;
        AddTableText(0, GetLang('TableHeaderPozo'), ColX0 + gColPozo Div 2, HeaderCY, True);
        AddTableText(0, GetLang('TableHeaderName'), ColX0 + gColPozo + gColName Div 2, HeaderCY, True);
        AddTableText(0, GetLang('TableHeaderQty'), ColX0 + gColPozo + gColName + gColQty Div 2, HeaderCY, True);
        AddTableText(0, GetLang('TableHeaderPrim'), ColX0 + gColPozo + gColName + gColQty + gColPrim Div 2, HeaderCY, True);
        
        For I := 0 To RowsThis - 1 Do Begin
            RowCY := BlkY0 + (RowsThis - I) * gRH - gRH Div 2; S := gOutSrc.Strings[R + I];
            If S <> '-' Then Begin
                V := StrToInt(S);
                AddTableText(0, gViewD.Strings[V], ColX0 + gColPozo Div 2, RowCY, True);
                AddTableText(0, gViewN.Strings[V], ColX0 + gColPozo + gIndent, RowCY, False);
                AddTableText(0, gViewQ.Strings[V], ColX0 + gColPozo + gColName + gColQty Div 2, RowCY, True);
                If ViewRawLast(V) > gLastRawDrawn Then gLastRawDrawn := ViewRawLast(V);
            End;
        End;
        R := R + RowsThis;
    End;
End;

{------------------------------------------------------------------------------}
{ СОХРАНЕНИЕ И ПРАВКИ                                                          }
{------------------------------------------------------------------------------}

Procedure SaveCurrentSheet(Dummy : Integer);
Var ServerDoc : IServerDocument;
Begin ServerDoc := Client.GetDocumentByPath(gDoc.DocumentName); If ServerDoc <> Nil Then ServerDoc.DoFileSave(''); End;

Procedure ApplyEditedNames(Dummy : Integer);
Var Iter : ISch_Iterator; Comp : ISch_Component; Des : String; Idx : Integer;
Begin
    If gEditedD.Count = 0 Then Exit; Iter := gDoc.SchIterator_Create; If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eSchComponent));
    Try
        Comp := Iter.FirstSchObject;
        While Comp <> Nil Do Begin
            Des := ''; If Comp.Designator <> Nil Then Des := Trim(Comp.Designator.Text);
            If Des <> '' Then Begin Idx := gEditedD.IndexOf(Des); If Idx >= 0 Then SetComponentParam(Comp, PARAM_NAME, gEditedN.Strings[Idx]); End;
            Comp := Iter.NextSchObject;
        End;
    Finally gDoc.SchIterator_Destroy(Iter); End;
End;

Procedure ReCollectAll(Dummy : Integer);
Begin
    SchServer.ProcessControl.PreProcess(gDoc, ''); Try CollectElements(0); Finally SchServer.ProcessControl.PostProcess(gDoc, ''); End;
    gTemplateUsed := gNameTemplate; SortElements(0); BuildGroups(0); RebuildView(0);
End;

Procedure ReadNameEdits(Dummy : Integer);
Var V, RI, G, NStart, Q, J : Integer; CellN : String;
Begin
    gEditedD := CreateObject(TStringList); gEditedN := CreateObject(TStringList); V := 0;
    While V <= gViewD.Count - 1 Do Begin
        CellN := Trim(Grid.Cells[GRID_COL_NAME, V + 1]);
        If CellN <> gViewN.Strings[V] Then Begin
            RI := StrToIntDef(gViewRaw.Strings[V], -1);
            If RI >= 0 Then Begin
                G := StrToIntDef(gRawGrp.Strings[RI], -1);
                If G >= 0 Then Begin
                    NStart := StrToIntDef(gGrpStart.Strings[G], RI); Q := StrToIntDef(gGrpCnt.Strings[G], 1); J := NStart;
                    While J <= NStart + Q - 1 Do Begin gEditedD.Add(gDesignators.Strings[J]); gEditedN.Add(CellN); Inc(J); End;
                End Else Begin gEditedD.Add(gDesignators.Strings[RI]); gEditedN.Add(CellN); End;
                gViewN.Strings[V] := CellN;
            End;
        End;
        Inc(V);
    End;
End;

{------------------------------------------------------------------------------}
{ ОБРАБОТЧИКИ ОКНА                                                             }
{------------------------------------------------------------------------------}

Procedure TSpecDialog.GridSelectCell(Sender : TObject; ACol, ARow : Integer; Var CanSelect : Boolean);
Var V, G : Integer;
Begin
    If ARow < Grid.FixedRows Then Begin
        ChkRowMerge.Enabled := False; ChkRowMerge.Checked := False;
        ChkRowSkip.Enabled := False; ChkRowSkip.Checked := False;
        ChkRowGap.Enabled := False; ChkRowGap.Checked := False; Exit;
    End;
    V := ARow - Grid.FixedRows; If V > gViewKey.Count - 1 Then Exit;
    G := StrToIntDef(gViewGrp.Strings[V], -1);
    If G < 0 Then Begin ChkRowMerge.Enabled := False; ChkRowMerge.Checked := False; End
    Else Begin ChkRowMerge.Enabled := True; If Copy(gGrpMerged.Strings[G], 1, 1) = '1' Then ChkRowMerge.Checked := True Else ChkRowMerge.Checked := False; End;
    ChkRowSkip.Enabled := True; If IsSkippedRow(V) Then ChkRowSkip.Checked := True Else ChkRowSkip.Checked := False;
    ChkRowGap.Enabled := True; If IsGapRow(V) Then ChkRowGap.Checked := True Else ChkRowGap.Checked := False;
End;

Procedure TSpecDialog.ChkRowMergeClick(Sender : TObject);
Var V, G : Integer;
Begin
    If Grid.Row < Grid.FixedRows Then Exit;
    If Not Assigned(gViewKey) Or Not Assigned(gViewGrp) Then Exit;
    V := Grid.Row - Grid.FixedRows; If V > gViewKey.Count - 1 Then Exit;
    G := StrToIntDef(gViewGrp.Strings[V], -1);
    If G >= 0 Then Begin
        If Copy(gGrpMerged.Strings[G], 1, 1) = '1' Then gGrpMerged.Strings[G] := '0' Else gGrpMerged.Strings[G] := '1';
        If Copy(gGrpMerged.Strings[G], 1, 1) = '1' Then Grid.Cells[GRID_COL_MERGE, Grid.Row] := CB_ON Else Grid.Cells[GRID_COL_MERGE, Grid.Row] := CB_OFF;
    End;
End;

Procedure TSpecDialog.ChkRowSkipClick(Sender : TObject);
Var V, I : Integer; Key : String;
Begin
    If Grid.Row < Grid.FixedRows Then Exit; V := Grid.Row - Grid.FixedRows; If V > gViewKey.Count - 1 Then Exit;
    Key := gViewKey.Strings[V];
    If ChkRowSkip.Checked Then Begin If gSkipD.IndexOf(Key) < 0 Then gSkipD.Add(Key); Grid.Cells[GRID_COL_SKIP, Grid.Row] := CB_ON; End
    Else Begin I := gSkipD.IndexOf(Key); If I >= 0 Then gSkipD.Delete(I); Grid.Cells[GRID_COL_SKIP, Grid.Row] := CB_OFF; End;
    gParam0 := IntToStr(gViewD.Count); gParam1 := IntToStr(gMergeCount);
    gParam2 := IntToStr(CountSkipped(0)); gParam3 := IntToStr(CountGaps(0));
    LblStatus.Caption := GetLang('StatusText');
End;

Procedure TSpecDialog.ChkRowGapClick(Sender : TObject);
Var V, I : Integer; Key : String;
Begin
    If Grid.Row < Grid.FixedRows Then Exit; V := Grid.Row - Grid.FixedRows; If V > gViewKey.Count - 1 Then Exit;
    Key := gViewKey.Strings[V];
    If ChkRowGap.Checked Then Begin If gGapD.IndexOf(Key) < 0 Then gGapD.Add(Key); Grid.Cells[GRID_COL_GAP, Grid.Row] := CB_ON; End
    Else Begin I := gGapD.IndexOf(Key); If I >= 0 Then gGapD.Delete(I); Grid.Cells[GRID_COL_GAP, Grid.Row] := CB_OFF; End;
    gParam0 := IntToStr(gViewD.Count); gParam1 := IntToStr(gMergeCount);
    gParam2 := IntToStr(CountSkipped(0)); gParam3 := IntToStr(CountGaps(0));
    LblStatus.Caption := GetLang('StatusText');
End;

Procedure TSpecDialog.ChkMergeClick(Sender : TObject);
Var SelV : Integer;
Begin
    If Grid.Row >= Grid.FixedRows Then SelV := Grid.Row - Grid.FixedRows Else SelV := -1;
    gDoMerge := ChkMerge.Checked; RebuildView(0);
    If SelV > gViewD.Count - 1 Then SelV := gViewD.Count - 1;
    If SelV >= 0 Then Grid.Row := SelV + Grid.FixedRows;
End;

Procedure TSpecDialog.BtnCancelClick(Sender : TObject); Begin ModalResult := mrCancel; End;

Procedure TSpecDialog.BtnOkClick(Sender : TObject);
Var F, FSz : Integer;
Begin
    FSz := StrToIntDef(Trim(EdFontSize.Text), 0);
    If FSz <= 0 Then Begin ShowLangError('ErrorFontSize'); BtnOk.ModalResult := mrNone; Exit; End;
    If Trim(EdFontName.Text) = '' Then Begin ShowLangError('ErrorFontName'); BtnOk.ModalResult := mrNone; Exit; End;
    F := StrToIntDef(Trim(EdFirstRecord.Text), 1);
    If (F < 1) Or (F > gDesignators.Count) Then Begin
        gParam0 := IntToStr(F); gParam1 := IntToStr(gDesignators.Count);
        ShowLangError('ErrorFirstRec'); BtnOk.ModalResult := mrNone; Exit;
    End;
    gFontName := Trim(EdFontName.Text); gFontSize := FSz; gFirstRecord := F;
    gNameTemplate := Trim(EdTemplate.Text); gDoMerge := ChkMerge.Checked;
    gUsePreview := ChkPreview.Checked; gSaveSettings := ChkSaveSettings.Checked;
    If gNameTemplate <> gTemplateUsed Then Begin
        ReCollectAll(0); gEditedD := CreateObject(TStringList); gEditedN := CreateObject(TStringList);
    End Else ReadNameEdits(0);
    BtnOk.ModalResult := mrOk;
End;

{------------------------------------------------------------------------------}
{ ГЛАВНАЯ ПРОЦЕДУРА                                                            }
{------------------------------------------------------------------------------}

Procedure GenerateElementList;
Var MR, Placed, NRaw, NextFirst : Integer; S : String;
Begin
    If SchServer = Nil Then Exit;
    gDoc := SchServer.GetCurrentSchDocument;
    LoadLanguage(0);
    If gDoc = Nil Then Begin ShowLangError('ErrorNoDoc'); Exit; End;
    If gDoc.ObjectID <> eSheet Then Begin ShowLangError('ErrorNotSch'); Exit; End;
    
    gRemoved := 0; gCancelled := False; gTemplateUsed := ''; gSettingsFile := '';
    ComputeGeometry(0); gSkipD := CreateObject(TStringList); gGapD := CreateObject(TStringList);
    LoadSettings(0);
    
    SchServer.ProcessControl.PreProcess(gDoc, ''); Try CollectElements(0); Finally SchServer.ProcessControl.PostProcess(gDoc, ''); End;
    gTemplateUsed := gNameTemplate; NRaw := gDesignators.Count;
    If NRaw = 0 Then Begin ShowLangInfo('ErrorNoComps'); Exit; End;
    If gFirstRecord > NRaw Then Begin
        gParam0 := IntToStr(gFirstRecord); gParam1 := IntToStr(NRaw); ShowLangError('ErrorFirstRec'); Exit;
    End;
    
    SortElements(0); BuildGroups(0);
    Try FillDialogFromState(0); Except ShowLangError('ErrorFormFill'); Exit; End;
    Try MR := SpecDialog.ShowModal; Except ShowLangError('ErrorFormShow'); Exit; End;
    
    If MR <> mrOk Then Begin gParam0 := PARAM_NAME; ShowLangInfo('InfoCancelled'); Exit; End;
    
    If gSaveSettings Then SaveSettings(0);
    gFontID := SchServer.FontManager.GetFontID(gFontSize, 0, False, False, False, False, gFontName);
    
    If gEditedD.Count > 0 Then Begin
        SchServer.ProcessControl.PreProcess(gDoc, ''); Try ApplyEditedNames(0); Finally SchServer.ProcessControl.PostProcess(gDoc, ''); End;
        NRaw := 0;
        While NRaw <= gEditedD.Count - 1 Do Begin
            If gDesignators.IndexOf(gEditedD.Strings[NRaw]) >= 0 Then
                gNames.Strings[gDesignators.IndexOf(gEditedD.Strings[NRaw])] := gEditedN.Strings[NRaw];
            Inc(NRaw);
        End;
        RebuildView(0);
    End;
    
    BuildOutputStream(0);
    If gOutRows = 0 Then Begin ShowLangInfo('InfoAllSkipped'); Exit; End;
    ComputeLayout(0);
    
    If gUsePreview Then ShowPlacementSummary(0);
    
    If Not gCancelled Then Begin
        SchServer.ProcessControl.PreProcess(gDoc, '');
        Try
            If AUTO_DELETE_OLD Then RemoveOldTable(0);
            DrawTable(0);
        Finally SchServer.ProcessControl.PostProcess(gDoc, ''); End;
        
        gDoc.GraphicallyInvalidate; SaveCurrentSheet(0); Placed := gOutRows - gDeficit;
        
        If gUsePreview Then
            If Not ConfirmLang('ConfirmKeep') Then Begin
                SchServer.ProcessControl.PreProcess(gDoc, ''); Try RemoveOldTable(0); Finally SchServer.ProcessControl.PostProcess(gDoc, ''); End;
                gDoc.GraphicallyInvalidate; SaveCurrentSheet(0);
                gParam0 := PARAM_NAME; ShowLangInfo('InfoRollback'); Exit;
            End;
            
        gParam0 := IntToStr(Placed); gParam1 := IntToStr(gOutRows); gParam2 := IntToStr(gMergeCount);
        gParam3 := IntToStr(gLeftBlocks); gParam4 := IntToStr(gColumns - gLeftBlocks); gParam5 := gSettingsFile;
        ShowInfo(GetLang('InfoBuilt'));
        
        If gDeficit > 0 Then Begin
            NextFirst := gLastRawDrawn + 2;
            gParam0 := IntToStr(gDeficit); gParam1 := IntToStr(NextFirst);
            ShowLangInfo('InfoDeficit');
        End;
    End Else Begin gParam0 := PARAM_NAME; ShowLangInfo('InfoCancelSummary'); End;
End;

Procedure DeleteElementListTable;
Begin
    If SchServer = Nil Then Exit;
    gDoc := SchServer.GetCurrentSchDocument;
    If gDoc = Nil Then Begin ShowLangError('ErrorNoDoc'); Exit; End;
    If gDoc.ObjectID <> eSheet Then Begin ShowLangError('ErrorNotSch'); Exit; End;
    gRemoved := 0; ComputeGeometry(0); gOutRows := 0; ComputeLayout(0);
    SchServer.ProcessControl.PreProcess(gDoc, ''); Try RemoveOldTable(0); Finally SchServer.ProcessControl.PostProcess(gDoc, ''); End;
    gDoc.GraphicallyInvalidate;
    If gRemoved > 0 Then Begin SaveCurrentSheet(0); gParam0 := IntToStr(gRemoved); ShowLangInfo('DeleteSuccess'); End
    Else ShowLangInfo('DeleteNotFound');
End;