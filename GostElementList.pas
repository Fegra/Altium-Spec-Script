{==============================================================================
  �������� ��������� �� ���� (���� 2.701) - ������ ��� Altium Designer 21.x
  ����: DelphiScript. ����� �����: ��������� GenerateElementList.

  ����� (���������):
  ���� ���� �������� � ��������� Windows-1251 (ANSI), ��� ���� �������
  �������� �������� Altium. �� �������������� ��� � UTF-8 - ����� �������
  ����� ��������� � ���������� ����������� � ����������.

  ��� ������ ������:
   1. �������� ��� ���������� �������� ����� �����.
   2. ������������ ������� �������� ���� �� ��������� SpecForEskd.
   3. ���� ��������� ��� (��� �� ����) - �� ������ ������������ ������������
      ������ �� �������: �������� Value -> �������� Footprint ->
      ����������� �����������.
   4. ���������� ����������� ����������� (������� �������: "R 1" -> "R1").
   5. ���������� �������� ������������ ������� � �������� SpecForEskd
      ������� ���������� (������� ��������) � ��������� ��������.
   6. ������ �� ����� ������� "�������� ���������" ������� � ���������:
      - ������ ������ 185 �� (���������� ������ ����� �4 �������������),
      - ������ ������ 7.5 ��,
      - �����: ���. ����������� / ������������ / ���. / ����������,
      - ������� ����� ����� �����,
      - ������� �������� ��� �������� �������� (�������).
   7. ���������� �������� ���������� � ���� �������: "R1, R2" ���
      "R3-R6", � ����� "���." ����������� ����������. ������� ������
      ����������� ����������� �� ��������� ������ �������.
   8. ���������� ����������� ������� ������������ � ������� ����������
      ����� (ESKD_TBL...ESKD_TBT), ������� ��� ��������� ������� ������
      ����� ������� ������� ������� � ��������� �����.

  ��������� � ������:
   - DXP -> Scripting System -> Run Script (��� DXP -> Run Script),
     ������� ����, ����� ��������� GenerateElementList -> OK.
   - ���� ����� ������ ���� ������ � �������.

  ��� ������� � ������ ������������� � ������ ��������� ����.
==============================================================================}

Const
    PARAM_NAME = 'SpecForEskd';     { �������� ���������� � ������������� }
    SRC1_NAME  = 'Value';           { ��������� �������� 1 }
    SRC2_NAME  = 'Footprint';       { ��������� �������� 2 }

    TABLE_WIDTH_MM = 185.0;         { ������ ������ �������, �� }
    ROW_HEIGHT_MM  = 7.5;           { ������ ������, �� }
    COL_POS_MM     = 15.0;          { ����� "���. �����������", �� }
    COL_NAME_MM    = 140.0;         { ����� "������������", �� }
    COL_QTY_MM     = 10.0;          { ����� "���.", �� }
    COL_NOTE_MM    = 20.0;          { ����� "����������", �� }
    { ������� ������� ���� �� ���� 2.701: 15 / 65 / 10 / 20 ��;
      ����� "������������" ��������� �� ������ ������ ����� (185 ��) }

    LEFT_MM   = 20.0;               { ������ �� ������ ���� ����� �� �������, �� }
    BOTTOM_MM = 60.0;               { ��� ������� �� ���� �����, ��
                                      (5 �� ����� + 55 �� ������ ������) }

    DOC_DESIGNATION = '';           { ����������� ��������� ��� ������ ������,
                                      �������� '����.685621.001 �3';
                                      ����� - ������ �� ��������� }

    FONT_NAME = 'Times New Roman';  { ����� ������� }
    FONT_SIZE = 10;                 { ������ ������ ��� � ��������� ������ AD;
                                      10 ������������� ������ ����� ����� 2.5 �� }

    POS_CHUNK = 12;                 { ����. �������� ����������� � ����� ������
                                      ����� "���. �����������" (������� �����) }

    HDR_POS  = '���.';
    HDR_POS2 = '�����������';
    HDR_NAME = '������������';
    HDR_QTY  = '���.';
    HDR_NOTE = '����������';

    P_L = 'ESKD_TBL';               { ��������� ��������� �����: ���������� }
    P_B = 'ESKD_TBB';               { ������� ������ � �������� ������� }
    P_R = 'ESKD_TBR';               { ����� ����������� ������� - }
    P_T = 'ESKD_TBT';               { ������������ ��� ��������� ������� }

Var
    Sheet          : ISch_Document;
    SchFontMgr     ;
    CustomFontID   : Integer;
    HasCustomFont  : Boolean;
    GridW, OuterW  : Integer;
    RL, RB, RR, RT : Integer;

    CDesRaw, CDes, CKey, CName, CPend : TStringList;
    CSpec, CVal, CFoot                : TStringList;

{==============================================================================}
{=== ��������������� ������� ==================================================}
{==============================================================================}

Function ParseNum(S : String) : Integer;
Var i : Integer;
Begin
    Result := 0;
    For i := 1 To Length(S) Do Begin
        If (Ord(S[i]) >= Ord('0')) And (Ord(S[i]) <= Ord('9')) Then
            Result := Result * 10 + (Ord(S[i]) - Ord('0'))
        Else Begin
            Result := 0;
            Exit;
        End;
    End;
End;

Function PadNum(N : Integer) : String;
Var s : String;
Begin
    s := IntToStr(N);
    While Length(s) < 6 Do s := '0' + s;
    Result := s;
End;

Function RemoveBlanks(S : String) : String;
Var i : Integer;
Begin
    Result := '';
    For i := 1 To Length(S) Do
        If (Ord(S[i]) <> Ord(' ')) And (Ord(S[i]) <> 160) Then
            Result := Result + S[i];
End;

Function MMToC(MM : Double) : Integer;
Begin
    Result := MilsToCoord(Round(MM * 1000.0 / 25.4));
End;

Function StrLess(A : String; B : String) : Boolean;
Var i, n : Integer;
Begin
    Result := False;
    n := Length(A);
    If Length(B) < n Then n := Length(B);
    For i := 1 To n Do Begin
        If Ord(A[i]) < Ord(B[i]) Then Begin
            Result := True;
            Exit;
        End;
        If Ord(A[i]) > Ord(B[i]) Then Exit;
    End;
    Result := Length(A) < Length(B);
End;

{ ������ �����������: 'R12' -> ������� 'R', ����� 12; 'DD1.1' -> 'DD1.', 1 }
Procedure SplitDes(S : String; Var Pfx : String; Var Num : Integer);
Var i : Integer;
Begin
    i := Length(S);
    While (i > 0) And (Ord(S[i]) >= Ord('0')) And (Ord(S[i]) <= Ord('9')) Do
        i := i - 1;
    Pfx := Copy(S, 1, i);
    If i >= Length(S) Then Num := 0
    Else Num := ParseNum(Copy(S, i + 1, Length(S) - i));
End;

{==============================================================================}
{=== ������ � ������ ���������� ===============================================}
{==============================================================================}

Function GetCompParam(Comp : ISch_Component; PName : String) : String;
Var It : ISch_Iterator;
    P  : ISch_Parameter;
Begin
    Result := '';
    It := Comp.SchIterator_Create;
    If It = Nil Then Exit;
    Try
        It.AddFilter_ObjectSet(MkSet(eParameter));
        P := It.FirstSchObject;
        While P <> Nil Do Begin
            If UpperCase(P.Name) = UpperCase(PName) Then Begin
                Result := P.Text;
                Break;
            End;
            P := It.NextSchObject;
        End;
    Finally
        Comp.SchIterator_Destroy(It);
    End;
End;

Procedure SetCompParam(Comp : ISch_Component; PName : String; PValue : String);
Var It : ISch_Iterator;
    P, NP : ISch_Parameter;
Begin
    P := Nil;
    It := Comp.SchIterator_Create;
    If It <> Nil Then Begin
        Try
            It.AddFilter_ObjectSet(MkSet(eParameter));
            P := It.FirstSchObject;
            While P <> Nil Do Begin
                If UpperCase(P.Name) = UpperCase(PName) Then Break;
                P := It.NextSchObject;
            End;
        Finally
            Comp.SchIterator_Destroy(It);
        End;
    End;
    If P <> Nil Then Begin
        P.Text := PValue;
        Exit;
    End;
    NP := SchServer.SchObjectFactory(eParameter, eCreate_Default);
    If NP = Nil Then Exit;
    NP.Name := PName;
    NP.Text := PValue;
    NP.ShowName := False;
    NP.IsHidden := True;
    Comp.AddSchObject(NP);
    SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast, SCHM_PrimitiveRegistration, NP.I_ObjectAddress);
End;

Function GetSheetParam(PName : String; Var Found : Boolean) : String;
Var It : ISch_Iterator;
    P  : ISch_Parameter;
Begin
    Result := '';
    Found := False;
    It := Sheet.SchIterator_Create;
    If It = Nil Then Exit;
    Try
        It.SetState_IterationDepth(eIterateFirstLevel);
        It.AddFilter_ObjectSet(MkSet(eParameter));
        P := It.FirstSchObject;
        While P <> Nil Do Begin
            If P.Name = PName Then Begin
                Result := P.Text;
                Found := True;
                Break;
            End;
            P := It.NextSchObject;
        End;
    Finally
        Sheet.SchIterator_Destroy(It);
    End;
End;

Procedure AddSheetParam(PName : String; PValue : String);
Var It : ISch_Iterator;
    P, NP : ISch_Parameter;
Begin
    P := Nil;
    It := Sheet.SchIterator_Create;
    If It <> Nil Then Begin
        Try
            It.SetState_IterationDepth(eIterateFirstLevel);
            It.AddFilter_ObjectSet(MkSet(eParameter));
            P := It.FirstSchObject;
            While P <> Nil Do Begin
                If P.Name = PName Then Break;
                P := It.NextSchObject;
            End;
        Finally
            Sheet.SchIterator_Destroy(It);
        End;
    End;
    If P <> Nil Then Begin
        P.Text := PValue;
        Exit;
    End;
    NP := SchServer.SchObjectFactory(eParameter, eCreate_Default);
    If NP = Nil Then Exit;
    NP.Name := PName;
    NP.Text := PValue;
    NP.ShowName := False;
    NP.IsHidden := True;
    Sheet.AddSchObject(NP);
End;

{ ������ ����������� ��������� ������� ������� }
Procedure ReadRegion(Var L : Integer; Var B : Integer; Var R : Integer; Var T : Integer; Var Ok : Boolean);
Var s : String;
    F : Boolean;
Begin
    Ok := False;
    s := GetSheetParam(P_L, F);
    If Not F Then Exit;
    L := ParseNum(s);
    s := GetSheetParam(P_B, F);
    If Not F Then Exit;
    B := ParseNum(s);
    s := GetSheetParam(P_R, F);
    If Not F Then Exit;
    R := ParseNum(s);
    s := GetSheetParam(P_T, F);
    If Not F Then Exit;
    T := ParseNum(s);
    Ok := True;
End;

Function InRect(X : Integer; Y : Integer) : Boolean;
Begin
    Result := (X >= RL) And (X <= RR) And (Y >= RB) And (Y <= RT);
End;

{ �������� �����, �������� � ��������������� ������ ������� ������� ������� }
Procedure DeleteRegionObjects(L : Integer; B : Integer; R : Integer; T : Integer; Var Deleted : Integer);
Var Tol : Integer;
    It : ISch_Iterator;
    Ln, NxtLn : ISch_Line;
    Lb, NxtLb : ISch_Label;
    Rc, NxtRc : ISch_Rectangle;
Begin
    Tol := MMToC(1.0);
    RL := L - Tol;
    RB := B - Tol;
    RR := R + Tol;
    RT := T + Tol;
    Deleted := 0;

    It := Sheet.SchIterator_Create;
    If It <> Nil Then Begin
        Try
            It.SetState_IterationDepth(eIterateFirstLevel);
            It.AddFilter_ObjectSet(MkSet(eLine));
            Ln := It.FirstSchObject;
            While Ln <> Nil Do Begin
                NxtLn := It.NextSchObject;
                If InRect(Ln.Location.X, Ln.Location.Y) And InRect(Ln.Corner.X, Ln.Corner.Y) Then Begin
                    Sheet.RemoveSchObject(Ln);
                    Deleted := Deleted + 1;
                End;
                Ln := NxtLn;
            End;
        Finally
            Sheet.SchIterator_Destroy(It);
        End;
    End;

    It := Sheet.SchIterator_Create;
    If It <> Nil Then Begin
        Try
            It.SetState_IterationDepth(eIterateFirstLevel);
            It.AddFilter_ObjectSet(MkSet(eLabel));
            Lb := It.FirstSchObject;
            While Lb <> Nil Do Begin
                NxtLb := It.NextSchObject;
                If InRect(Lb.Location.X, Lb.Location.Y) Then Begin
                    Sheet.RemoveSchObject(Lb);
                    Deleted := Deleted + 1;
                End;
                Lb := NxtLb;
            End;
        Finally
            Sheet.SchIterator_Destroy(It);
        End;
    End;

    It := Sheet.SchIterator_Create;
    If It <> Nil Then Begin
        Try
            It.SetState_IterationDepth(eIterateFirstLevel);
            It.AddFilter_ObjectSet(MkSet(eRectangle));
            Rc := It.FirstSchObject;
            While Rc <> Nil Do Begin
                NxtRc := It.NextSchObject;
                If InRect(Rc.Location.X, Rc.Location.Y) And InRect(Rc.Corner.X, Rc.Corner.Y) Then Begin
                    Sheet.RemoveSchObject(Rc);
                    Deleted := Deleted + 1;
                End;
                Rc := NxtRc;
            End;
        Finally
            Sheet.SchIterator_Destroy(It);
        End;
    End;
End;

{==============================================================================}
{=== ��������� ================================================================}
{==============================================================================}

Procedure HLine(XA : Integer; XB : Integer; Y : Integer; W : Integer);
Var Ln : ISch_Line;
Begin
    Ln := SchServer.SchObjectFactory(eLine, eCreate_Default);
    If Ln = Nil Then Exit;
    Ln.LineStyle := eLineStyleSolid;
    Ln.LineWidth := W;
    Ln.Color := 0;
    Ln.Location := Point(XA, Y);
    Ln.Corner := Point(XB, Y);
    Sheet.AddSchObject(Ln);
End;

Procedure VLine(X : Integer; YA : Integer; YBv : Integer; W : Integer);
Var Ln : ISch_Line;
Begin
    Ln := SchServer.SchObjectFactory(eLine, eCreate_Default);
    If Ln = Nil Then Exit;
    Ln.LineStyle := eLineStyleSolid;
    Ln.LineWidth := W;
    Ln.Color := 0;
    Ln.Location := Point(X, YA);
    Ln.Corner := Point(X, YBv);
    Sheet.AddSchObject(Ln);
End;

Procedure CellText(S : String; X : Integer; Y : Integer);
Var Lb : ISch_Label;
Begin
    If S = '' Then Exit;
    Lb := SchServer.SchObjectFactory(eLabel, eCreate_Default);
    If Lb = Nil Then Exit;
    Lb.Text := S;
    Lb.Color := 0;
    If HasCustomFont Then Lb.FontId := CustomFontID;
    Lb.Justification := eJustify_Center;
    Lb.Location := Point(X, Y);
    Sheet.AddSchObject(Lb);
End;

{==============================================================================}
{=== ���������� � ����������� =================================================}
{==============================================================================}

Procedure SwapStr(Lst : TStringList; i : Integer; j : Integer);
Var t : String;
Begin
    t := Lst.Strings[i];
    Lst.Strings[i] := Lst.Strings[j];
    Lst.Strings[j] := t;
End;

Procedure SortComps;
Var i, j, n : Integer;
Begin
    n := CKey.Count;
    For i := 0 To n - 2 Do
        For j := 0 To n - 2 - i Do
            If StrLess(CKey.Strings[j + 1], CKey.Strings[j]) Then Begin
                SwapStr(CKey, j, j + 1);
                SwapStr(CDesRaw, j, j + 1);
                SwapStr(CDes, j, j + 1);
                SwapStr(CName, j, j + 1);
                SwapStr(CPend, j, j + 1);
            End;
End;

Function FindCompIdx(Des : String) : Integer;
Var i : Integer;
Begin
    Result := -1;
    For i := 0 To CDesRaw.Count - 1 Do
        If CDesRaw.Strings[i] = Des Then Begin
            Result := i;
            Break;
        End;
End;

Procedure AddSortedKey(Lst : TStringList; S : String);
Var i : Integer;
Begin
    i := 0;
    While (i < Lst.Count) And StrLess(Lst.Strings[i], S) Do i := i + 1;
    Lst.Insert(i, S);
End;

Procedure FlushRun(Var OutS : String; PfxO : String; N1 : Integer; N2 : Integer; Len : Integer);
Var t : String;
Begin
    If Len <= 0 Then Exit;
    If Len = 1 Then t := PfxO + IntToStr(N1)
    Else If Len = 2 Then t := PfxO + IntToStr(N1) + ', ' + PfxO + IntToStr(N2)
    Else t := PfxO + IntToStr(N1) + '-' + PfxO + IntToStr(N2);
    If OutS = '' Then OutS := t
    Else OutS := OutS + ', ' + t;
End;

Function CountParts(Raw : String) : Integer;
Var s : String;
Begin
    Result := 0;
    s := Raw;
    If s = '' Then Exit;
    Result := 1;
    While Pos('|', s) > 0 Do Begin
        Result := Result + 1;
        s := Copy(s, Pos('|', s) + 1, Length(s));
    End;
End;

{ ����������� ����������� ������: 'R1|R2|R3|R5' -> 'R1-R3, R5' }
Function CompressDes(Raw : String) : String;
Var Keys : TStringList;
    s, item, key, orig, u, curU, curO, pfxO, outS : String;
    i, d, h, n, dummy, runStart, runEnd, runLen : Integer;
Begin
    outS := '';
    Keys := TStringList.Create;
    s := Raw;
    Repeat
        h := Pos('|', s);
        If h > 0 Then Begin
            item := Copy(s, 1, h - 1);
            s := Copy(s, h + 1, Length(s));
        End Else Begin
            item := s;
            s := '';
        End;
        If item <> '' Then Begin
            SplitDes(item, pfxO, dummy);
            AddSortedKey(Keys, UpperCase(pfxO) + PadNum(dummy) + '#' + item);
        End;
    Until h = 0;

    curU := '';
    curO := '';
    runStart := 0;
    runEnd := -1;
    runLen := 0;
    For i := 0 To Keys.Count - 1 Do Begin
        key := Keys.Strings[i];
        h := Pos('#', key);
        d := 1;
        While (d < h) And ((Ord(key[d]) < Ord('0')) Or (Ord(key[d]) > Ord('9'))) Do
            d := d + 1;
        u := Copy(key, 1, d - 1);
        n := ParseNum(Copy(key, d, h - d));
        orig := Copy(key, h + 1, Length(key) - h);
        SplitDes(orig, pfxO, dummy);
        If (u = curU) And (runLen > 0) And (n = runEnd + 1) Then Begin
            runEnd := n;
            runLen := runLen + 1;
        End Else Begin
            FlushRun(outS, curO, runStart, runEnd, runLen);
            curU := u;
            curO := pfxO;
            runStart := n;
            runEnd := n;
            runLen := 1;
        End;
    End;
    FlushRun(outS, curO, runStart, runEnd, runLen);
    Keys.Free;
    Result := outS;
End;

{ ��������� �������� ������ ����������� �� ������ �� POS_CHUNK �������� }
Function ChunkPos(Merged : String) : TStringList;
Var Items, ResL : TStringList;
    s, item, cand : String;
    i : Integer;
Begin
    ResL := TStringList.Create;
    Items := TStringList.Create;
    s := Merged;
    While s <> '' Do Begin
        If Pos(', ', s) > 0 Then Begin
            item := Copy(s, 1, Pos(', ', s) - 1);
            s := Copy(s, Pos(', ', s) + 2, Length(s));
        End Else Begin
            item := s;
            s := '';
        End;
        If item <> '' Then Items.Add(item);
    End;
    cand := '';
    For i := 0 To Items.Count - 1 Do Begin
        If cand = '' Then
            cand := Items.Strings[i]
        Else Begin
            If Length(cand + ', ' + Items.Strings[i]) > POS_CHUNK Then Begin
                ResL.Add(cand);
                cand := Items.Strings[i];
            End Else
                cand := cand + ', ' + Items.Strings[i];
        End;
    End;
    If cand <> '' Then ResL.Add(cand);
    Items.Free;
    Result := ResL;
End;

{==============================================================================}
{=== ������� ��������� ========================================================}
{==============================================================================}

Procedure GenerateElementList;
Var
    It        : ISch_Iterator;
    Comp      : ISch_Component;
    ServerDoc : IServerDocument;
    DPos, DNm, DQty, DNote : TStringList;
    GN, GRaw, GKey : TStringList;
    ChL : TStringList;
    i, j, g, d, bIdx : Integer;
    Res, Missing, Skipped, FillMode, NComp : Integer;
    DesChanged, Written, TotRows, Deleted, GrpCount, EmptyNames : Integer;
    h, X0, X1, X2, X3, X4, YB, YT, Yc, SheetHMil : Integer;
    PrevL, PrevB, PrevR, PrevT : Integer;
    Des, DesN, Spec, V1, V2, Nm, V, Pfx, Msg : String;
    Num : Integer;
    PrevOk, WriteBack, Saved : Boolean;
Begin
    If SchServer = Nil Then Begin
        ShowError('������ ������ ����������� ������ Altium Designer.');
        Exit;
    End;
    Sheet := SchServer.GetCurrentSchDocument;
    If Sheet = Nil Then Begin
        ShowError('�������� ���� ������������� ����� � ��������� ������ �����.');
        Exit;
    End;

    GridW := eSmall;
    OuterW := eMedium;
    HasCustomFont := False;
    SchFontMgr := SchServer.FontManager;
    If SchFontMgr <> Nil Then Begin
        CustomFontID := SchFontMgr.GetFontID(FONT_SIZE, 0, False, False, False, False, FONT_NAME);
        HasCustomFont := True;
    End;

    { ---- 1. ���� ����������� ------------------------------------------------ }
    Missing := 0;
    Skipped := 0;
    DesChanged := 0;
    CDesRaw := TStringList.Create;
    CDes := TStringList.Create;
    CKey := TStringList.Create;
    CName := TStringList.Create;
    CSpec := TStringList.Create;
    CVal := TStringList.Create;
    CFoot := TStringList.Create;
    CPend := TStringList.Create;

    It := Sheet.SchIterator_Create;
    If It = Nil Then Begin
        ShowError('�� ������� ������� �������� �� ���������.');
        Exit;
    End;
    Try
        It.AddFilter_ObjectSet(MkSet(eComponent));
        It.SetState_IterationDepth(eIterateFirstLevel);
        Comp := It.FirstSchObject;
        While Comp <> Nil Do Begin
            If Comp.Designator <> Nil Then Begin
                Des := Trim(Comp.Designator.Text);
                If (Des <> '') And (Des <> '*') And (Pos('?', Des) = 0) Then Begin
                    DesN := RemoveBlanks(Des);
                    If DesN <> Des Then DesChanged := DesChanged + 1;
                    SplitDes(DesN, Pfx, Num);
                    CDesRaw.Add(Des);
                    CDes.Add(DesN);
                    CKey.Add(UpperCase(Pfx) + PadNum(Num));
                    Spec := Trim(GetCompParam(Comp, PARAM_NAME));
                    V1 := Trim(GetCompParam(Comp, SRC1_NAME));
                    V2 := Trim(GetCompParam(Comp, SRC2_NAME));
                    CSpec.Add(Spec);
                    CVal.Add(V1);
                    CFoot.Add(V2);
                    CName.Add('');
                    CPend.Add('');
                    If Spec = '' Then Missing := Missing + 1;
                End Else
                    Skipped := Skipped + 1;
            End;
            Comp := It.NextSchObject;
        End;
    Finally
        Sheet.SchIterator_Destroy(It);
    End;

    NComp := CDesRaw.Count;
    If NComp = 0 Then Begin
        ShowError('���������� � ������������ ������������� �� ����� �� �������.');
        Exit;
    End;

    { ---- 2. ������ � ��������� ���������� ������������ ---------------------- }
    FillMode := 0;
    If Missing > 0 Then Begin
        Res := ConfirmNoYesCancel('� ' + IntToStr(Missing) + ' �� ' + IntToStr(NComp) + ' ��������� �������� ' + PARAM_NAME + ' ����������� ��� ����.' + #13#10 + #13#10 + '�� - ����� ������������ �� ���������� ' + SRC1_NAME + ' / ' + SRC2_NAME + ' / �����������;' + #13#10 + '��� - �������� ����� "������������" ������;' + #13#10 + '������ - �������� ������ �������.');
        If Res = mrCancel Then Exit;
        If Res = mrYes Then FillMode := 1;
    End;

    { ---- 3. ����� ��������� � ���������� ������ ----------------------------- }
    WriteBack := False;
    For i := 0 To NComp - 1 Do Begin
        If CSpec.Strings[i] <> '' Then
            CName.Strings[i] := CSpec.Strings[i]
        Else Begin
            If FillMode = 1 Then Begin
                V := CVal.Strings[i];
                If V = '' Then V := CFoot.Strings[i];
                If V = '' Then V := CDes.Strings[i];
                CName.Strings[i] := V;
                If V <> '' Then Begin
                    CPend.Strings[i] := V;
                    WriteBack := True;
                End;
            End;
        End;
    End;

    SortComps;

    { ---- 4. ����������� ���������� ������������ ----------------------------- }
    GN := TStringList.Create;
    GRaw := TStringList.Create;
    GKey := TStringList.Create;
    For i := 0 To NComp - 1 Do Begin
        Nm := CName.Strings[i];
        g := -1;
        If Nm <> '' Then Begin
            For j := 0 To GN.Count - 1 Do
                If UpperCase(GN.Strings[j]) = UpperCase(Nm) Then Begin
                    g := j;
                    Break;
                End;
        End;
        If g < 0 Then Begin
            GN.Add(Nm);
            GRaw.Add(CDes.Strings[i]);
            GKey.Add(CKey.Strings[i]);
        End Else
            GRaw.Strings[g] := GRaw.Strings[g] + '|' + CDes.Strings[i];
    End;

    { ---- 5. ������������ ����� ������� -------------------------------------- }
    DPos := TStringList.Create;
    DNm := TStringList.Create;
    DQty := TStringList.Create;
    DNote := TStringList.Create;
    If DOC_DESIGNATION <> '' Then Begin
        DPos.Add('');
        DNm.Add(DOC_DESIGNATION);
        DQty.Add('');
        DNote.Add('');
    End;
    GrpCount := 0;
    For g := 0 To GN.Count - 1 Do Begin
        GrpCount := GrpCount + 1;
        ChL := ChunkPos(CompressDes(GRaw.Strings[g]));
        For i := 0 To ChL.Count - 1 Do Begin
            DPos.Add(ChL.Strings[i]);
            If i = 0 Then Begin
                DNm.Add(GN.Strings[g]);
                DQty.Add(IntToStr(CountParts(GRaw.Strings[g])));
            End Else Begin
                DNm.Add('');
                DQty.Add('');
            End;
            DNote.Add('');
        End;
        ChL.Free;
    End;
    TotRows := DPos.Count + 1;

    { ---- 6. ��������, ��� ������� ���������� ��� ������� -------------------- }
    SheetHMil := MMToC(297.0);
    Try
        SheetHMil := CoordToMils(Sheet.SheetYSize);
    Except
        SheetHMil := MMToC(297.0);
    End;
    If TotRows * ROW_HEIGHT_MM > ((SheetHMil * 25.4 / 1000.0) - BOTTOM_MM - 5.0) Then
        ShowWarning('������� �� ' + IntToStr(TotRows) + ' ����� ����� �� ����������� ��� �������� ��������. ����� ����� ���� �� ���� �����.');

    { ---- 7. ������� �������: �������? --------------------------------------- }
    Deleted := 0;
    ReadRegion(PrevL, PrevB, PrevR, PrevT, PrevOk);
    If PrevOk Then Begin
        Res := ConfirmNoYesCancel('������� �������, ����������� ���� �������� �����.' + #13#10 + '�� - ������� � ����� � ������� � ��������� ������;' + #13#10 + '��� - ��������� ����� �������, �� ������ ������;' + #13#10 + '������ - ����� ��� ���������.');
        If Res = mrCancel Then Exit;
        If Res = mrYes Then
            DeleteRegionObjects(PrevL, PrevB, PrevR, PrevT, Deleted);
    End;

    { ---- 8. ������ SpecForEskd � ������������ ����������� ------------------- }
    Written := 0;
    If WriteBack Or (DesChanged > 0) Then Begin
        SchServer.ProcessControl.PreProcess(Sheet, '');
        Try
            It := Sheet.SchIterator_Create;
            If It <> Nil Then Begin
                Try
                    It.AddFilter_ObjectSet(MkSet(eComponent));
                    It.SetState_IterationDepth(eIterateFirstLevel);
                    Comp := It.FirstSchObject;
                    While Comp <> Nil Do Begin
                        If Comp.Designator <> Nil Then Begin
                            Des := Trim(Comp.Designator.Text);
                            i := FindCompIdx(Des);
                            If i >= 0 Then Begin
                                If CPend.Strings[i] <> '' Then Begin
                                    SetCompParam(Comp, PARAM_NAME, CPend.Strings[i]);
                                    Written := Written + 1;
                                End;
                                If CDes.Strings[i] <> CDesRaw.Strings[i] Then Begin
                                    SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast, SCHM_BeginModify, c_NoEventData);
                                    Comp.Designator.Text := CDes.Strings[i];
                                    SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast, SCHM_EndModify, c_NoEventData);
                                End;
                            End;
                        End;
                        Comp := It.NextSchObject;
                    End;
                Finally
                    Sheet.SchIterator_Destroy(It);
                End;
            End;
        Finally
            SchServer.ProcessControl.PostProcess(Sheet, '');
        End;
        Sheet.GraphicallyInvalidate;
    End;

    { ---- 9. ��������� ������� ------------------------------------------------ }
    X0 := MMToC(LEFT_MM);
    h := MMToC(ROW_HEIGHT_MM);
    X1 := X0 + MMToC(COL_POS_MM);
    X2 := X1 + MMToC(COL_NAME_MM);
    X3 := X2 + MMToC(COL_QTY_MM);
    X4 := X0 + MMToC(TABLE_WIDTH_MM);
    YB := MMToC(BOTTOM_MM);
    YT := YB + h * TotRows;

    For i := 0 To TotRows Do Begin
        If (i = 0) Or (i = TotRows) Then
            HLine(X0, X4, YB + h * i, OuterW)
        Else
            HLine(X0, X4, YB + h * i, GridW);
    End;
    VLine(X0, YB, YT, OuterW);
    VLine(X4, YB, YT, OuterW);
    VLine(X1, YB, YT, GridW);
    VLine(X2, YB, YT, GridW);
    VLine(X3, YB, YT, GridW);

    { �����: ������� ������ }
    Yc := YB + h * (TotRows - 1) + (h div 2);
    CellText(HDR_POS, (X0 + X1) div 2, Yc + (h div 4));
    CellText(HDR_POS2, (X0 + X1) div 2, Yc - (h div 4));
    CellText(HDR_NAME, (X1 + X2) div 2, Yc);
    CellText(HDR_QTY, (X2 + X3) div 2, Yc);
    CellText(HDR_NOTE, (X3 + X4) div 2, Yc);

    { ������ ������: ������ ���� }
    For d := 0 To DPos.Count - 1 Do Begin
        bIdx := TotRows - 2 - d;
        Yc := YB + h * bIdx + (h div 2);
        CellText(DPos.Strings[d], (X0 + X1) div 2, Yc);
        CellText(DNm.Strings[d], (X1 + X2) div 2, Yc);
        CellText(DQty.Strings[d], (X2 + X3) div 2, Yc);
        CellText(DNote.Strings[d], (X3 + X4) div 2, Yc);
    End;

    Sheet.GraphicallyInvalidate;

    { ---- 10. ���������� ���������� ������� ----------------------------------- }
    AddSheetParam(P_L, IntToStr(CoordToMils(X0)));
    AddSheetParam(P_B, IntToStr(CoordToMils(YB)));
    AddSheetParam(P_R, IntToStr(CoordToMils(X4)));
    AddSheetParam(P_T, IntToStr(CoordToMils(YT)));

    { ---- 11. ���������� ��������� -------------------------------------------- }
    Saved := False;
    ServerDoc := Client.GetDocumentByPath(Sheet.DocumentName);
    If ServerDoc <> Nil Then Begin
        ServerDoc.SetModified(True);
        ServerDoc.DoFileSave('');
        Saved := True;
    End;

    { ---- 12. ����� ------------------------------------------------------------ }
    EmptyNames := 0;
    For i := 0 To NComp - 1 Do
        If CName.Strings[i] = '' Then EmptyNames := EmptyNames + 1;

    Msg := '�������� ��������� ��������: ����� ' + IntToStr(TotRows) + ', ������� ' + IntToStr(GrpCount) + ', ��������� ' + IntToStr(NComp) + '.' + #13#10 +
           '������ �������: ' + IntToStr(Round(TABLE_WIDTH_MM)) + ' x ' + IntToStr(Round(TotRows * ROW_HEIGHT_MM)) + ' ��; ����� ���� ' + IntToStr(Round(LEFT_MM)) + ' ��, ��� ' + IntToStr(Round(BOTTOM_MM)) + ' �� �� ���� �����.' + #13#10;
    If Written > 0 Then
        Msg := Msg + '�������� ' + PARAM_NAME + ' ������� ��� ' + IntToStr(Written) + ' ���������.' + #13#10;
    If DesChanged > 0 Then
        Msg := Msg + '���������� ����������� ����������� (������ �������): ' + IntToStr(DesChanged) + '.' + #13#10;
    If EmptyNames > 0 Then
        Msg := Msg + '��� ������������ ��������: ' + IntToStr(EmptyNames) + ' ���������.' + #13#10;
    If Skipped > 0 Then
        Msg := Msg + '��������� ����������� ��� �����������: ' + IntToStr(Skipped) + '.' + #13#10;
    If Deleted > 0 Then
        Msg := Msg + '������� �������� ������� �������: ' + IntToStr(Deleted) + '.' + #13#10;
    If Saved Then
        Msg := Msg + '�������� ��������.'
    Else
        Msg := Msg + '�������������� ���������� �� ������� - ��������� �������� ������� (Ctrl+S).';
    ShowInfo(Msg);
End;
