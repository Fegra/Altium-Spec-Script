object SpecDialog: TSpecDialog
  Left = 200
  Top = 100
  Caption = #1055#1077#1088#1077#1095#1077#1085#1100' '#1101#1083#1077#1084#1077#1085#1090#1086#1074' ('#1045#1057#1050#1044') - '#1089#1087#1080#1089#1086#1082' '#1080' '#1085#1072#1089#1090#1088#1086#1081#1082#1080
  ClientHeight = 562
  ClientWidth = 804
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  PixelsPerInch = 96
  TextHeight = 13
  object LblStatus: TLabel
    Left = 8
    Top = 524
    Width = 548
    Height = 26
    AutoSize = False
    WordWrap = True
  end
  object Grid: TStringGrid
    Left = 8
    Top = 8
    Width = 548
    Height = 508
    ColCount = 8
    DefaultColWidth = 68
    DefaultRowHeight = 20
    FixedCols = 0
    RowCount = 2
    Options = [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goColSizing, goEditing]
    TabOrder = 0
    OnSelectCell = GridSelectCell
    ColWidths = (
      68
      68
      68
      68
      68
      68
      68
      68)
    RowHeights = (
      20
      20)
  end
  object GrpFont: TGroupBox
    Left = 564
    Top = 8
    Width = 232
    Height = 86
    Caption = ' '#1064#1088#1080#1092#1090' '#1090#1072#1073#1083#1080#1094#1099' '
    TabOrder = 1
    object LblFontName: TLabel
      Left = 12
      Top = 24
      Width = 36
      Height = 13
      Caption = #1064#1088#1080#1092#1090
    end
    object LblFontSize: TLabel
      Left = 12
      Top = 54
      Width = 49
      Height = 13
      Caption = #1050#1077#1075#1083#1100', '#1087#1090
    end
    object EdFontName: TEdit
      Left = 76
      Top = 20
      Width = 144
      Height = 21
      TabOrder = 0
      Text = 'GOST type A'
    end
    object EdFontSize: TEdit
      Left = 76
      Top = 50
      Width = 60
      Height = 21
      TabOrder = 1
      Text = '7'
    end
  end
  object GrpTasks: TGroupBox
    Left = 564
    Top = 100
    Width = 232
    Height = 96
    Caption = ' '#1047#1072#1076#1072#1095#1080' '
    TabOrder = 2
    object ChkMerge: TCheckBox
      Left = 12
      Top = 20
      Width = 208
      Height = 17
      Caption = #1054#1073#1098#1077#1076#1080#1085#1103#1090#1100' '#1086#1076#1080#1085#1072#1082#1086#1074#1099#1077' '#1086#1073#1086#1079#1085#1072#1095#1077#1085#1080#1103
      Checked = True
      State = cbChecked
      TabOrder = 0
      OnClick = ChkMergeClick
    end
    object ChkPreview: TCheckBox
      Left = 12
      Top = 44
      Width = 208
      Height = 17
      Caption = #1057#1074#1086#1076#1082#1072' '#1088#1072#1079#1084#1077#1097#1077#1085#1080#1103' '#1087#1077#1088#1077#1076' '#1086#1090#1088#1080#1089#1086#1074#1082#1086#1081
      Checked = True
      State = cbChecked
      TabOrder = 1
    end
    object ChkSaveSettings: TCheckBox
      Left = 12
      Top = 68
      Width = 208
      Height = 17
      Caption = #1057#1086#1093#1088#1072#1085#1103#1090#1100' '#1085#1072#1089#1090#1088#1086#1081#1082#1080' '#1076#1083#1103' '#1101#1090#1086#1081' '#1089#1093#1077#1084#1099
      Checked = True
      State = cbChecked
      TabOrder = 2
    end
  end
  object GrpRow: TGroupBox
    Left = 564
    Top = 204
    Width = 232
    Height = 96
    Caption = ' '#1042#1099#1073#1088#1072#1085#1085#1072#1103' '#1089#1090#1088#1086#1082#1072' ('#1089#1083#1077#1074#1072') '
    TabOrder = 3
    object ChkRowMerge: TCheckBox
      Left = 12
      Top = 20
      Width = 208
      Height = 17
      Caption = #1054#1073#1098#1077#1076#1080#1085#1080#1090#1100' '#1101#1090#1091' '#1075#1088#1091#1087#1087#1091
      Checked = True
      State = cbChecked
      TabOrder = 0
      OnClick = ChkRowMergeClick
    end
    object ChkRowSkip: TCheckBox
      Left = 12
      Top = 44
      Width = 208
      Height = 17
      Caption = #1055#1088#1086#1087#1091#1089#1090#1080#1090#1100' '#1087#1086#1079#1080#1094#1080#1102
      TabOrder = 1
      OnClick = ChkRowSkipClick
    end
    object ChkRowGap: TCheckBox
      Left = 12
      Top = 68
      Width = 208
      Height = 17
      Caption = #1055#1091#1089#1090#1072#1103' '#1089#1090#1088#1086#1082#1072' '#1087#1077#1088#1077#1076' '#1079#1072#1087#1080#1089#1100#1102
      TabOrder = 2
      OnClick = ChkRowGapClick
    end
  end
  object GrpCont: TGroupBox
    Left = 564
    Top = 308
    Width = 232
    Height = 110
    Caption = ' '#1055#1088#1086#1076#1086#1083#1078#1077#1085#1080#1077' '#1080' '#1092#1086#1088#1084#1091#1083#1072' '
    TabOrder = 4
    object LblFirst: TLabel
      Left = 12
      Top = 24
      Width = 106
      Height = 13
      Caption = #1055#1077#1088#1074#1072#1103' '#1079#1072#1087#1080#1089#1100' '#1083#1080#1089#1090#1072
    end
    object LblTemplate: TLabel
      Left = 12
      Top = 52
      Width = 195
      Height = 13
      Caption = #1060#1086#1088#1084#1091#1083#1072' '#1085#1072#1080#1084#1077#1085#1086#1074#1072#1085#1080#1081' (#'#1055#1072#1088#1072#1084#1077#1090#1088'#)'
    end
    object EdFirstRecord: TEdit
      Left = 140
      Top = 20
      Width = 72
      Height = 21
      TabOrder = 0
      Text = '1'
    end
    object EdTemplate: TEdit
      Left = 12
      Top = 68
      Width = 208
      Height = 21
      TabOrder = 1
    end
  end
  object BtnOk: TButton
    Left = 564
    Top = 524
    Width = 112
    Height = 30
    Caption = #1055#1086#1089#1090#1088#1086#1080#1090#1100
    TabOrder = 5
    OnClick = BtnOkClick
  end
  object BtnCancel: TButton
    Left = 684
    Top = 524
    Width = 112
    Height = 30
    Caption = #1054#1090#1084#1077#1085#1072
    TabOrder = 6
    OnClick = BtnCancelClick
  end
end
