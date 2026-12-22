object SpecDialog: TSpecDialog
  Left = 200
  Top = 100
  Caption = 'Перечень элементов (ЕСКД) - список и настройки'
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
    OnClick = GridClickProc
  end
  object LblStatus: TLabel
    Left = 8
    Top = 524
    Width = 548
    Height = 26
    AutoSize = False
    Caption = ''
    WordWrap = True
  end
  object GrpFont: TGroupBox
    Left = 564
    Top = 8
    Width = 232
    Height = 86
    Caption = ' Шрифт таблицы '
    TabOrder = 1
    object LblFontName: TLabel
      Left = 12
      Top = 24
      Width = 34
      Height = 13
      Caption = 'Шрифт'
    end
    object EdFontName: TEdit
      Left = 76
      Top = 20
      Width = 144
      Height = 21
      TabOrder = 0
      Text = 'GOST type A'
    end
    object LblFontSize: TLabel
      Left = 12
      Top = 54
      Width = 55
      Height = 13
      Caption = 'Кегль, пт'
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
    Caption = ' Задачи '
    TabOrder = 2
    object ChkMerge: TCheckBox
      Left = 12
      Top = 20
      Width = 208
      Height = 17
      Caption = 'Объединять одинаковые обозначения'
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
      Caption = 'Сводка размещения перед отрисовкой'
      Checked = True
      State = cbChecked
      TabOrder = 1
    end
    object ChkSaveSettings: TCheckBox
      Left = 12
      Top = 68
      Width = 208
      Height = 17
      Caption = 'Сохранять настройки для этой схемы'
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
    Caption = ' Выбранная строка (слева) '
    TabOrder = 3
    object ChkRowMerge: TCheckBox
      Left = 12
      Top = 20
      Width = 208
      Height = 17
      Caption = 'Объединить эту группу'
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
      Caption = 'Пропустить позицию'
      TabOrder = 1
      OnClick = ChkRowSkipClick
    end
    object ChkRowGap: TCheckBox
      Left = 12
      Top = 68
      Width = 208
      Height = 17
      Caption = 'Пустая строка перед записью'
      TabOrder = 2
      OnClick = ChkRowGapClick
    end
  end
  object GrpCont: TGroupBox
    Left = 564
    Top = 308
    Width = 232
    Height = 110
    Caption = ' Продолжение и формула '
    TabOrder = 4
    object LblFirst: TLabel
      Left = 12
      Top = 24
      Width = 105
      Height = 13
      Caption = 'Первая запись листа'
    end
    object EdFirstRecord: TEdit
      Left = 140
      Top = 20
      Width = 72
      Height = 21
      TabOrder = 0
      Text = '1'
    end
    object LblTemplate: TLabel
      Left = 12
      Top = 52
      Width = 190
      Height = 13
      Caption = 'Формула наименований (#Параметр#)'
    end
    object EdTemplate: TEdit
      Left = 12
      Top = 68
      Width = 208
      Height = 21
      TabOrder = 1
      Text = ''
    end
  end
  object BtnOk: TButton
    Left = 564
    Top = 524
    Width = 112
    Height = 30
    Caption = 'Построить'
    TabOrder = 5
    OnClick = BtnOkClick
  end
  object BtnCancel: TButton
    Left = 684
    Top = 524
    Width = 112
    Height = 30
    Caption = 'Отмена'
    TabOrder = 6
    OnClick = BtnCancelClick
  end
end
