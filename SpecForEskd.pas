{==============================================================================}
{  ПЕРЕЧЕНЬ ЭЛЕМЕНТОВ ПО ЕСКД ДЛЯ ALTIUM DESIGNER (v3.2 - Localized)           }
{                                                                              }
{  Формирует на текущем листе принципиальной схемы таблицу "Перечень           }
{  элементов" по ЕСКД (ГОСТ 2.702) - именно перечень элементов, а НЕ           }
{  "Спецификацию".                                                             }
{                                                                              }
{  Проверялось на Altium Designer 21.8.1. Язык - DelphiScript (.pas).          }
{                                                                              }
{  Ревизия 3.4 (2026-12-23): прогон 6.                                        }
{   1) Колесо мыши больше не переключает флажки сетки: переключение перенесено }
{      с OnClick на OnMouseUp (у прокрутки колеса нет нажатия кнопки).         }
{   2) DrawTable: восстановлены потерянные RowsThis/TopY - таблица рисовалась  }
{      без строк данных (одна полоска заголовка у нижней кромки листа).        }
{   3) НОВЫЙ ПОРЯДОК БЛОКОВ (ГОСТ): первый - СРАЗУ НАД ШТАМПОМ (низ блока -    }
{      верх основной надписи), продолжение - слева от штампа, от нижней рамки  }
{      листа вверх, вплотную справа налево. Высота штампа - ini StampHMM= (мм).}
{  Ревизия 3.3.1 (2026-12-23): прогон 5 - 'Undeclared identifier: Count'.      }
{   Обращение к списку до его создания (nil): DFM ChkRowMerge Checked=True ->   }
{   программный False -> OnClick -> UpdateStatusLine -> gViewD.Count по nil.    }
{   Обход как у пользователя (b9df082), но системно: InitLists в каждом         }
{   обработчике, гвардии Assigned, блок Checked под гвардией gSyncRowChecks,    }
{   DFM без Checked=True, зажим I<0 в RebuildView.                              }
{  Ревизия 3.3 (2026-12-22):                                                   }
{   - ЛОКАЛИЗАЦИЯ: весь русский текст интерфейса ВСТРОЕН в скрипт - строки      }
{     собираются из кодов символов (Chr, запасной вариант #-литералы), поэтому  }
{     подписи формы больше НЕ зависят от того, как Altium перекодировал .pas    }
{     и .dfm (кракозябры исключены). Lang.ini (ANSI) рядом с проектом/схемой    }
{     необязателен: подхватывается, если найден, и только переопределяет        }
{     встроенные строки; битые перекодировкой значения отбрасываются;           }
{   - ФЛАЖКИ СТРОК: состояние хранится в gSkipD/gGapD/gGrpMerged, программная   }
{     установка Checked защищена флагом gSyncRowChecks, строка запоминается     }
{     в gSelRow - галочки больше не слетают при клике в другое поле; флажки     }
{     переключаются и кликом прямо по ячейке-флажку в сетке; разобранные        }
{     группы сохраняются в ini настроек (NoMerge=);                             }
{   - ГЕОМЕТРИЯ: левые блоки - ВПЛОТНУЮ СЛЕВА от штампа (начало заполнения -    }
{     у нижнего ЛЕВОГО угла штампа: 185 мм от правой рамки, 5 мм от низа),      }
{     каждый следующий блок - левее; ПОСЛЕДНИЙ перенос - РОВНО НАД штампом      }
{     (левый край блока = левый край штампа) во всю высоту страницы;            }
{   - УДАЛЕНИЕ прежней таблицы: тексты узнаются по точным позициям граф и       }
{     центрам строк, линии - по кратности высоте строки 7,5 мм; рамка, штамп    }
{     и надписи чертежа не затрагиваются (исправлена пропажа текстов после      }
{     отказа в режиме просмотра).                                               }
{  ФАЙЛЫ: SpecForEskd.pas + SpecForEskd.dfm; Lang.ini (ANSI) - необязателен.  }
{  ЗАПУСК:                                                                     }
{    1. Файлы в репозитории хранятся в UTF-8. Перед запуском в Altium          }
{       преобразуйте ОБА файла в ANSI (Windows-1251): Notepad++ ->             }
{       Кодировки -> Преобразовать в ANSI-кодировку, либо возьмите             }
{       готовые копии из папки cp1251.                                         }
{    2. В Altium: File -> Open -> SpecForEskd.pas, затем DXP -> Run Script     }
{       -> GenerateElementList.                                                }
{  ЗАПАСНОЙ ВАРИАНТ: если окно не открывается (ошибка формы), используйте      }
{  SpecForEskd_v2_backup.pas - прежняя версия без окна (всё через              }
{  ThemedInputQuery), она не требует .dfm.                                     }
{                                                                              }
{  ЧТО ДЕЛАЕТ:                                                                 }
{    - Читает у каждого компонента листа параметр SpecForEskd; если его нет,   }
{      берёт наименование по цепочке Value -> Footprint -> позиционное         }
{      обозначение (Designator) и ЗАПИСЫВАЕТ результат в скрытый параметр      }
{      SpecForEskd. При повторном запуске используется уже записанный          }
{      SpecForEskd.                                                            }
{    - Строит таблицу шириной 185 мм, высота строки 7,5 мм, графы:             }
{      "Поз. обозначение" (20 мм), "Наименование" (130 мм), "Кол." (10 мм),     }
{      "Примечание" (25 мм).                                                   }
{    - Записи сортируются по позиционным обозначениям: сначала буквенная       }
{      часть, затем номер (C1, C2, ..., C10, DA1, ...). Одинаковые             }
{      обозначения частей многотранзисторных компонентов (U1A, U1B) дают       }
{      одну строку.                                                            }
{    - Строка заголовков печатается вверху КАЖДОГО блока (продолжение          }
{      таблицы).                                                               }
{    - Удаляет таблицу, построенную предыдущим запуском (если её не            }
{      перемещали вручную), и сохраняет документ.                              }
{                                                                              }
{  НАСТРОЙКА - константы ниже (рамка, штамп, шрифт, поведение).                }
{==============================================================================}

Const
    { --- размеры таблицы, мм --- }
    TABLE_WIDTH_MM  = 185;    { ширина одной колонки-блока таблицы }
    ROW_HEIGHT_MM   = 7.5;    { высота строки и строки заголовков }
    COL_POZO_MM     = 20;     { графа "Поз. обозначение" }
    COL_QTY_MM      = 10;     { графа "Кол." }
    COL_PRIM_MM     = 25;     { графа "Примечание"; "Наименование" - остаток = 130 мм }

    { --- рамка и штамп по ГОСТ 2.104, мм (от левого нижнего угла листа) --- }
    FRAME_LEFT_MM   = 20;     { левая линия рамки (поле для подшивки) }
    FRAME_BOTTOM_MM = 5;      { нижняя линия рамки листа }
    SHEET_MARGIN_MM = 5;      { рамка от края листа (верх/право/низ) }
    STAMP_W_MM      = 185;    { ширина основной надписи, форма 1 }
    STAMP_H_MM      = 55;     { высота основной надписи, форма 1 }
    Y_BOTTOM_MM     = 62;     { низ блока НАД штампом: 5 (рамка) + 55 (штамп) + 2 зазор; }
    STAMP_GAP_MM     = 2;      { зазор между штампом и таблицей над ним }
                              { зазор 2 мм больше допуска поиска линий (1 мм), чтобы    }
                              { при удалении не задеть верхнюю линию самого штампа      }
    Y_BOTTOM_OLD_MM = 72;     { низ блока над штампом в ПРЕЖНИХ версиях (для удаления) }

    TEXT_INDENT_MM  = 1.5;    { отступ текста "Наименование" от левой границы графы }

    { --- шрифт текста таблицы --- }
    FONT_NAME       = 'GOST type A';  { чертёжный шрифт; если не установлен - укажите свой }
    FONT_SIZE       = 7;              { размер в пунктах: 7 пт ~ 2,5 мм по ГОСТ 2.304 }

    { --- поведение --- }
    AUTO_DELETE_OLD = True;   { True: удалять прежнюю таблицу перед построением }
    PARAM_NAME      = 'SpecForEskd';

    MAX_COLUMNS     = 7;      { максимум блоков перечня на одном листе }
    FALLBACK_W_MM   = 210;    { размеры по умолчанию (A4 вертикальный),      }
    FALLBACK_H_MM   = 297;    { если размер листа прочитать не удалось       }

    { --- маркеры флажков в сетке окна --- }
    CB_ON           = '[v]';
    CB_OFF          = '[  ]';

    { --- столбцы сетки окна --- }
    GRID_COL_NO     = 0;      { номер строки }
    GRID_COL_DES    = 1;      { поз. обозначение }
    GRID_COL_NAME   = 2;      { наименование (редактируется) }
    GRID_COL_QTY    = 3;      { кол. }
    GRID_COL_PRIM   = 4;      { примечание (на листе пустое) }
    GRID_COL_MERGE  = 5;      { флажок объединения группы }
    GRID_COL_SKIP   = 6;      { флажок пропуска позиции }
    GRID_COL_GAP    = 7;      { флажок пустой строки перед записью }
    GRID_COLS       = 8;

Var
    gDoc         : ISch_Document;
    gDesignators : TStringList;   { позиционные обозначения (исходные записи) }
    gNames       : TStringList;   { наименования (исходные записи) }
    gW, gRH      : Integer;       { ширина блока, высота строки }
    gColPozo     : Integer;
    gColName     : Integer;
    gColQty      : Integer;
    gColPrim     : Integer;
    gIndent      : Integer;
    gEps         : Integer;       { допуск при поиске прежней таблицы }
    gMaxBlockH   : Integer;       { максимальная длина линии блока (отсекает рамку и штамп) }
    gFontID      : Integer;
    gRemoved     : Integer;       { сколько объектов удалено при очистке }

    { --- состояние v3.0 --- }
    gFontName    : String;        { имя шрифта }
    gFontSize    : Integer;       { кегль }
    gSheetWMM    : Integer;       { ширина листа, мм }
    gSheetHMM    : Integer;       { высота листа, мм }
    gStampHMM    : Integer;       { фактическая высота штампа, мм (ini: StampHMM=) }
    gY0          : Integer;       { низ блока над штампом (коорд. Altium) }
    gY0Left      : Integer;       { низ левого блока - нижняя линия рамки }
    gRowsLeft    : Integer;       { строк записей в левом блоке }
    gRowsAbove   : Integer;       { строк записей в блоке над штампом }
    gLeftMax     : Integer;       { сколько блоков умещается слева от штампа }
    gAboveMax    : Integer;       { сколько блоков умещается в ряду над штампом }
    gLeftBlocks  : Integer;       { левых блоков в текущем построении }
    gColumns     : Integer;       { всего блоков на этом листе }
    gOutRows     : Integer;       { строк к выводу (без пропущенных, с пустыми) }
    gX0Rem       : Integer;       { левый край зоны удаления прежней таблицы }
    gWAllRem     : Integer;       { ширина зоны удаления }
    gNameTemplate : String;       { шаблон наименования #Параметр# ('' - старая цепочка) }
    gTemplateUsed : String;       { шаблон, по которому собран текущий список }
    gFirstRecord : Integer;       { номер первой записи (продолжение на новом листе) }
    gMergeCount  : Integer;       { сколько объединённых групп выведено }
    gDeficit     : Integer;       { сколько строк не помещается на листе }
    gLastRawDrawn : Integer;      { последняя выведенная исходная запись (0-базная) }
    gCancelled   : Boolean;       { отмена после предпросмотра }
    gUsePreview  : Boolean;       { сводка размещения перед отрисовкой }
    gDoMerge     : Boolean;       { объединять последовательные обозначения }
    gSaveSettings : Boolean;      { сохранять настройки для этой схемы }
    gSettingsFile : String;       { полный путь файла настроек }
    gEditedD     : TStringList;   { отредактированные обозначения }
    gEditedN     : TStringList;   { отредактированные наименования }
    gNoMergeD    : TStringList;   { разобранные группы (ключи R1-R3) - для ini настроек }
    gBuiltin     : TStringList;   { встроенная локализация (значения из кодов символов) }
    gLangOK      : Boolean;       { True - Chr() даёт юникод, ini можно проверять }
    gSyncRowChecks : Boolean;     { True - флажки строки обновляются программно }
    gSelRow      : Integer;       { последняя выделенная строка списка (-1 - нет) }

    { --- группы объединения (индексы исходных записей) --- }
    gGrpStart    : TStringList;   { IntToStr(индекс начала группы) }
    gGrpCnt      : TStringList;   { IntToStr(размер группы) }
    gGrpMerged   : TStringList;   { '1'/'0' - объединять группу }
    gRawGrp      : TStringList;   { номер группы для каждой исходной записи или '-1' }
    gRawHead     : TStringList;   { '1' - запись начинает группу из нескольких }

    { --- строки просмотра (то, что видно в сетке окна) --- }
    gViewD       : TStringList;   { обозначение (или диапазон R1-R3) }
    gViewN       : TStringList;   { наименование }
    gViewQ       : TStringList;   { количество }
    gViewKey     : TStringList;   { ключ строки для настроек (= обозначение) }
    gViewGrp     : TStringList;   { IntToStr(номер группы) или '-1' }
    gViewRaw     : TStringList;   { IntToStr(индекс первой исходной записи) }
    gOutSrc      : TStringList;   { поток вывода: индексы строк просмотра или '-' (пустая строка) }

    { --- настройки схемы: пропуски позиций и пустые строки (ключи-обозначения) --- }
    gSkipD       : TStringList;
    gGapD        : TStringList;

    { --- координатные списки для безопасного удаления прежней таблицы --- }
    gBlockX      : TStringList;   { левые края блоков (левая упаковка) }
    gBlockXRight : TStringList;   { левые края блоков (над штампом, от правого края) }
    gGridX       : TStringList;   { все вертикальные линии сетки таблицы }
    gGridY       : TStringList;   { все горизонтальные линии сетки таблицы }

    { --- Локализация --- }
    gLang        : TStringList;
    gParam0      : String;
    gParam1      : String;
    gParam2      : String;
    gParam3      : String;
    gParam4      : String;
    gParam5      : String;

Var
    SpecDialog : TSpecDialog;    { окно описано в SpecForEskd.dfm }

{------------------------------------------------------------------------------}
{ СИСТЕМА ЛОКАЛИЗАЦИИ                                                          }
{ Позволяет хранить весь русский текст во внешнем файле Lang.ini (ANSI),       }
{ избегая проблем с кодировкой ресурсов формы (.dfm) в Altium Designer.        }
{------------------------------------------------------------------------------}

{ Каталог пути С завершающим обратным слэшем; '' если слэша нет }
Function DirOfPath(P : String) : String;
Var I : Integer;
Begin
    Result := '';
    For I := Length(P) DownTo 1 Do
        If Copy(P, I, 1) = '\' Then
        Begin
            Result := Copy(P, 1, I);
            Break;
        End;
End;

{ Валидатор текста из Lang.ini: бракует символы, характерные для битых
{ перекодировок: Latin-1, U+FFFD и расширенную кириллицу U+0400-U+045F
{ (след чтения UTF-8 как ANSI). Разрешены: ASCII, кириллица А-я, Ё, №,
{ кавычки «», тире, многоточие. }
Function LooksLikeText(S : String) : Boolean;
Var I, C : Integer;
    Ch, Bad : String;
Begin
    Result := True;
    Bad := '';
    C := 128;
    While C <= 255 Do
    Begin
        If (C <> 171) And (C <> 187) And (C <> 160) Then Bad := Bad + Chr(C);
        Inc(C);
    End;
    C := 1024;
    While C <= 1119 Do
    Begin
        Bad := Bad + Chr(C);
        Inc(C);
    End;
    Bad := Bad + Chr(65533);
    I := 1;
    While I <= Length(S) Do
    Begin
        Ch := Copy(S, I, 1);
        If (Ch <> '') And (Pos(Ch, Bad) > 0) Then
        Begin
            Result := False;
            Exit;
        End;
        Inc(I);
    End;
End;

{ Встроенная локализация: значения собираются из кодов символов, поэтому
{ НЕ зависят от того, как Altium перекодировал исходник (.pas читается как
{ ASCII - кракозябры в подписях формы исключены в принципе). }
Procedure AddBuiltinChr(Dummy : Integer);
Begin
    gBuiltin.Add('Title=' + Chr(1055) + Chr(1077) + Chr(1088) + Chr(1077) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1100) + ' ' + Chr(1101) + Chr(1083) + Chr(1077) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1090) + Chr(1086) + Chr(1074) + ' (' + Chr(1045) + Chr(1057) + Chr(1050) + Chr(1044) + ') - ' + Chr(1089) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1086) + Chr(1082) + ' ' + Chr(1080) + ' ' + Chr(1085) + Chr(1072) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1081) + Chr(1082) + Chr(1080));
    gBuiltin.Add('FontLabel=' + Chr(1064) + Chr(1088) + Chr(1080) + Chr(1092) + Chr(1090) + ' ' + Chr(1090) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1099));
    gBuiltin.Add('SizeLabel=' + Chr(1050) + Chr(1077) + Chr(1075) + Chr(1083) + Chr(1100) + ', ' + Chr(1087) + Chr(1090));
    gBuiltin.Add('TasksLabel=' + Chr(1047) + Chr(1072) + Chr(1076) + Chr(1072) + Chr(1095) + Chr(1080));
    gBuiltin.Add('RowLabel=' + Chr(1042) + Chr(1099) + Chr(1073) + Chr(1088) + Chr(1072) + Chr(1085) + Chr(1085) + Chr(1072) + Chr(1103) + ' ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + Chr(1072));
    gBuiltin.Add('ContLabel=' + Chr(1055) + Chr(1088) + Chr(1086) + Chr(1076) + Chr(1086) + Chr(1083) + Chr(1078) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1077) + ' ' + Chr(1080) + ' ' + Chr(1092) + Chr(1086) + Chr(1088) + Chr(1084) + Chr(1091) + Chr(1083) + Chr(1072));
    gBuiltin.Add('MergeCheckbox=' + Chr(1054) + Chr(1073) + Chr(1098) + Chr(1077) + Chr(1076) + Chr(1080) + Chr(1085) + Chr(1103) + Chr(1090) + Chr(1100) + ' ' + Chr(1087) + Chr(1086) + Chr(1089) + Chr(1083) + Chr(1077) + Chr(1076) + Chr(1086) + Chr(1074) + Chr(1072) + Chr(1090) + Chr(1077) + Chr(1083) + Chr(1100) + Chr(1085) + Chr(1099) + Chr(1077) + ' ' + Chr(1086) + Chr(1073) + Chr(1086) + Chr(1079) + Chr(1085) + Chr(1072) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1103));
    gBuiltin.Add('PreviewCheckbox=' + Chr(1055) + Chr(1086) + Chr(1082) + Chr(1072) + Chr(1079) + Chr(1099) + Chr(1074) + Chr(1072) + Chr(1090) + Chr(1100) + ' ' + Chr(1089) + Chr(1074) + Chr(1086) + Chr(1076) + Chr(1082) + Chr(1091) + ' ' + Chr(1087) + Chr(1077) + Chr(1088) + Chr(1077) + Chr(1076) + ' ' + Chr(1087) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1077) + Chr(1084));
    gBuiltin.Add('SaveCheckbox=' + Chr(1057) + Chr(1086) + Chr(1093) + Chr(1088) + Chr(1072) + Chr(1085) + Chr(1103) + Chr(1090) + Chr(1100) + ' ' + Chr(1085) + Chr(1072) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1081) + Chr(1082) + Chr(1080) + ' ' + Chr(1076) + Chr(1083) + Chr(1103) + ' ' + Chr(1101) + Chr(1090) + Chr(1086) + Chr(1081) + ' ' + Chr(1089) + Chr(1093) + Chr(1077) + Chr(1084) + Chr(1099));
    gBuiltin.Add('FirstRecLabel=' + Chr(1055) + Chr(1077) + Chr(1088) + Chr(1074) + Chr(1072) + Chr(1103) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1100) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1072));
    gBuiltin.Add('TemplateLabel=' + Chr(1060) + Chr(1086) + Chr(1088) + Chr(1084) + Chr(1091) + Chr(1083) + Chr(1072) + ' ' + Chr(1085) + Chr(1072) + Chr(1080) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1086) + Chr(1074) + Chr(1072) + Chr(1085) + Chr(1080) + Chr(1081) + ' (#' + Chr(1055) + Chr(1072) + Chr(1088) + Chr(1072) + Chr(1084) + Chr(1077) + Chr(1090) + Chr(1088) + '#)');
    gBuiltin.Add('RowMergeLabel=' + Chr(1054) + Chr(1073) + Chr(1098) + Chr(1077) + Chr(1076) + Chr(1080) + Chr(1085) + Chr(1080) + Chr(1090) + Chr(1100) + ' ' + Chr(1101) + Chr(1090) + Chr(1091) + ' ' + Chr(1075) + Chr(1088) + Chr(1091) + Chr(1087) + Chr(1087) + Chr(1091));
    gBuiltin.Add('RowSkipLabel=' + Chr(1055) + Chr(1088) + Chr(1086) + Chr(1087) + Chr(1091) + Chr(1089) + Chr(1090) + Chr(1080) + Chr(1090) + Chr(1100) + ' ' + Chr(1087) + Chr(1086) + Chr(1079) + Chr(1080) + Chr(1094) + Chr(1080) + Chr(1102));
    gBuiltin.Add('RowGapLabel=' + Chr(1055) + Chr(1091) + Chr(1089) + Chr(1090) + Chr(1072) + Chr(1103) + ' ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + Chr(1072) + ' ' + Chr(1087) + Chr(1077) + Chr(1088) + Chr(1077) + Chr(1076) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1100) + Chr(1102));
    gBuiltin.Add('BtnOk=' + Chr(1055) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1080) + Chr(1090) + Chr(1100));
    gBuiltin.Add('BtnCancel=' + Chr(1054) + Chr(1090) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1072));
    gBuiltin.Add('StatusText=' + Chr(1057) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + ': %0; ' + Chr(1086) + Chr(1073) + Chr(1098) + Chr(1077) + Chr(1076) + Chr(1080) + Chr(1085) + Chr(1105) + Chr(1085) + Chr(1085) + Chr(1099) + Chr(1093) + ' ' + Chr(1075) + Chr(1088) + Chr(1091) + Chr(1087) + Chr(1087) + ': %1; ' + Chr(1087) + Chr(1088) + Chr(1086) + Chr(1087) + Chr(1091) + Chr(1097) + Chr(1077) + Chr(1085) + Chr(1086) + ' ' + Chr(1087) + Chr(1086) + Chr(1079) + Chr(1080) + Chr(1094) + Chr(1080) + Chr(1081) + ': %2; ' + Chr(1087) + Chr(1091) + Chr(1089) + Chr(1090) + Chr(1099) + Chr(1093) + ' ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + ': %3. ' + Chr(1042) + Chr(1099) + Chr(1076) + Chr(1077) + Chr(1083) + Chr(1080) + Chr(1090) + Chr(1077) + ' ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + Chr(1091) + ' - ' + Chr(1092) + Chr(1083) + Chr(1072) + Chr(1078) + Chr(1082) + Chr(1080) + ' ' + Chr(1089) + Chr(1087) + Chr(1088) + Chr(1072) + Chr(1074) + Chr(1072) + ' ' + Chr(1087) + Chr(1088) + Chr(1080) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1103) + Chr(1102) + Chr(1090) + Chr(1089) + Chr(1103) + ' ' + Chr(1082) + ' ' + Chr(1085) + Chr(1077) + Chr(1081) + '.');
    gBuiltin.Add('GridColNo=' + Chr(8470));
    gBuiltin.Add('GridColDes=' + Chr(1054) + Chr(1073) + Chr(1086) + Chr(1079) + Chr(1085) + Chr(1072) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1077));
    gBuiltin.Add('GridColName=' + Chr(1053) + Chr(1072) + Chr(1080) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1086) + Chr(1074) + Chr(1072) + Chr(1085) + Chr(1080) + Chr(1077));
    gBuiltin.Add('GridColQty=' + Chr(1050) + Chr(1086) + Chr(1083) + '.');
    gBuiltin.Add('GridColPrim=' + Chr(1055) + Chr(1088) + Chr(1080) + Chr(1084) + '.');
    gBuiltin.Add('GridColMerge=' + Chr(1054) + Chr(1073) + Chr(1098) + Chr(1077) + Chr(1076) + '.');
    gBuiltin.Add('GridColSkip=' + Chr(1055) + Chr(1088) + Chr(1086) + Chr(1087) + '.');
    gBuiltin.Add('GridColGap=' + Chr(1055) + Chr(1091) + Chr(1089) + Chr(1090) + Chr(1086));
    gBuiltin.Add('SumRows=' + Chr(1057) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + ' ' + Chr(1082) + ' ' + Chr(1074) + Chr(1099) + Chr(1074) + Chr(1086) + Chr(1076) + Chr(1091) + ': %0 (' + Chr(1074) + ' ' + Chr(1089) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1082) + Chr(1077) + ': %1, ' + Chr(1086) + Chr(1073) + Chr(1098) + Chr(1077) + Chr(1076) + Chr(1080) + Chr(1085) + Chr(1105) + Chr(1085) + Chr(1085) + Chr(1099) + Chr(1093) + ' ' + Chr(1075) + Chr(1088) + Chr(1091) + Chr(1087) + Chr(1087) + ': %2)');
    gBuiltin.Add('SumSheet=' + Chr(1051) + Chr(1080) + Chr(1089) + Chr(1090) + ': %0 x %1 ' + Chr(1084) + Chr(1084));
    gBuiltin.Add('SumLeft=' + Chr(1041) + Chr(1083) + Chr(1086) + Chr(1082) + Chr(1086) + Chr(1074) + ' ' + Chr(1089) + Chr(1083) + Chr(1077) + Chr(1074) + Chr(1072) + ' ' + Chr(1086) + Chr(1090) + ' ' + Chr(1096) + Chr(1090) + Chr(1072) + Chr(1084) + Chr(1087) + Chr(1072) + ': %0 ' + Chr(1087) + Chr(1086) + ' %1 ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + ' (' + Chr(1087) + Chr(1088) + Chr(1086) + Chr(1076) + Chr(1086) + Chr(1083) + Chr(1078) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1077) + ' - ' + Chr(1089) + Chr(1085) + Chr(1080) + Chr(1079) + Chr(1091) + ' ' + Chr(1074) + Chr(1074) + Chr(1077) + Chr(1088) + Chr(1093) + ', ' + Chr(1086) + Chr(1090) + ' ' + Chr(1085) + Chr(1080) + Chr(1078) + Chr(1085) + Chr(1077) + Chr(1081) + ' ' + Chr(1088) + Chr(1072) + Chr(1084) + Chr(1082) + Chr(1080) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1072) + ')');
    gBuiltin.Add('SumAbove=' + Chr(1041) + Chr(1083) + Chr(1086) + Chr(1082) + Chr(1086) + Chr(1074) + ' ' + Chr(1085) + Chr(1072) + Chr(1076) + ' ' + Chr(1096) + Chr(1090) + Chr(1072) + Chr(1084) + Chr(1087) + Chr(1086) + Chr(1084) + ': %0 ' + Chr(1087) + Chr(1086) + ' %1 ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + ' (' + Chr(1087) + Chr(1077) + Chr(1088) + Chr(1074) + Chr(1099) + Chr(1081) + ' ' + Chr(1073) + Chr(1083) + Chr(1086) + Chr(1082) + ' - ' + Chr(1089) + Chr(1088) + Chr(1072) + Chr(1079) + Chr(1091) + ' ' + Chr(1085) + Chr(1072) + Chr(1076) + ' ' + Chr(1096) + Chr(1090) + Chr(1072) + Chr(1084) + Chr(1087) + Chr(1086) + Chr(1084) + ', ' + Chr(1085) + Chr(1080) + Chr(1079) + ' - ' + Chr(1074) + Chr(1077) + Chr(1088) + Chr(1093) + ' ' + Chr(1086) + Chr(1089) + Chr(1085) + Chr(1086) + Chr(1074) + Chr(1085) + Chr(1086) + Chr(1081) + ' ' + Chr(1085) + Chr(1072) + Chr(1076) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1080) + ')');
    gBuiltin.Add('SumFit=' + Chr(1042) + Chr(1084) + Chr(1077) + Chr(1089) + Chr(1090) + Chr(1080) + Chr(1090) + Chr(1089) + Chr(1103) + ' ' + Chr(1085) + Chr(1072) + ' ' + Chr(1101) + Chr(1090) + Chr(1086) + Chr(1084) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1077) + ': %0');
    gBuiltin.Add('SumFont=' + Chr(1064) + Chr(1088) + Chr(1080) + Chr(1092) + Chr(1090) + ': %0 %1 ' + Chr(1087) + Chr(1090));
    gBuiltin.Add('SumSaved=' + Chr(1053) + Chr(1072) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1081) + Chr(1082) + Chr(1080) + ' ' + Chr(1089) + Chr(1093) + Chr(1077) + Chr(1084) + Chr(1099) + ': %0');
    gBuiltin.Add('DeficitWarning=' + Chr(1053) + Chr(1045) + ' ' + Chr(1087) + Chr(1086) + Chr(1084) + Chr(1077) + Chr(1097) + Chr(1072) + Chr(1077) + Chr(1090) + Chr(1089) + Chr(1103) + ' ' + Chr(1085) + Chr(1072) + ' ' + Chr(1101) + Chr(1090) + Chr(1086) + Chr(1084) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1077) + ': %0 ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + '. ' + Chr(1057) + Chr(1086) + Chr(1079) + Chr(1076) + Chr(1072) + Chr(1081) + Chr(1090) + Chr(1077) + ' ' + Chr(1085) + Chr(1086) + Chr(1074) + Chr(1099) + Chr(1081) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + ' ' + Chr(1085) + Chr(1091) + Chr(1078) + Chr(1085) + Chr(1086) + Chr(1075) + Chr(1086) + ' ' + Chr(1092) + Chr(1086) + Chr(1088) + Chr(1084) + Chr(1072) + Chr(1090) + Chr(1072) + ', ' + Chr(1076) + Chr(1086) + Chr(1073) + Chr(1072) + Chr(1074) + Chr(1100) + Chr(1090) + Chr(1077) + ' ' + Chr(1077) + Chr(1075) + Chr(1086) + ' ' + Chr(1074) + ' ' + Chr(1087) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1082) + Chr(1090) + ' ' + Chr(1080) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1091) + Chr(1089) + Chr(1090) + Chr(1080) + Chr(1090) + Chr(1077) + ' ' + Chr(1089) + Chr(1082) + Chr(1088) + Chr(1080) + Chr(1087) + Chr(1090) + ' ' + Chr(1085) + Chr(1072) + ' ' + Chr(1085) + Chr(1105) + Chr(1084) + ', ' + Chr(1091) + Chr(1082) + Chr(1072) + Chr(1079) + Chr(1072) + Chr(1074) + ' ' + Chr(1085) + Chr(1086) + Chr(1084) + Chr(1077) + Chr(1088) + ' ' + Chr(1087) + Chr(1077) + Chr(1088) + Chr(1074) + Chr(1086) + Chr(1081) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1080) + ' ' + Chr(1087) + Chr(1088) + Chr(1086) + Chr(1076) + Chr(1086) + Chr(1083) + Chr(1078) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1103) + '.');
    gBuiltin.Add('ConfirmBuild=' + Chr(1057) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1080) + Chr(1090) + Chr(1100) + ' ' + Chr(1087) + Chr(1077) + Chr(1088) + Chr(1077) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1100) + ' ' + Chr(1101) + Chr(1083) + Chr(1077) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1090) + Chr(1086) + Chr(1074) + ' ' + Chr(1085) + Chr(1072) + ' ' + Chr(1101) + Chr(1090) + Chr(1086) + Chr(1084) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1077) + '?');
    gBuiltin.Add('ConfirmKeep=' + Chr(1055) + Chr(1077) + Chr(1088) + Chr(1077) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1100) + ' ' + Chr(1087) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1085) + ' ' + Chr(1080) + ' ' + Chr(1089) + Chr(1086) + Chr(1093) + Chr(1088) + Chr(1072) + Chr(1085) + Chr(1105) + Chr(1085) + '. ' + Chr(1054) + Chr(1089) + Chr(1090) + Chr(1072) + Chr(1074) + Chr(1080) + Chr(1090) + Chr(1100) + ' ' + Chr(1077) + Chr(1075) + Chr(1086) + ' ' + Chr(1085) + Chr(1072) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1077) + '?\n("' + Chr(1053) + Chr(1077) + Chr(1090) + '" - ' + Chr(1090) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1072) + ' ' + Chr(1073) + Chr(1091) + Chr(1076) + Chr(1077) + Chr(1090) + ' ' + Chr(1091) + Chr(1076) + Chr(1072) + Chr(1083) + Chr(1077) + Chr(1085) + Chr(1072) + ', ' + Chr(1086) + Chr(1090) + Chr(1082) + Chr(1072) + Chr(1090) + ')');
    gBuiltin.Add('ErrorNoDoc=' + Chr(1053) + Chr(1077) + Chr(1090) + ' ' + Chr(1072) + Chr(1082) + Chr(1090) + Chr(1080) + Chr(1074) + Chr(1085) + Chr(1086) + Chr(1075) + Chr(1086) + ' ' + Chr(1076) + Chr(1086) + Chr(1082) + Chr(1091) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1090) + Chr(1072) + '. ' + Chr(1054) + Chr(1090) + Chr(1082) + Chr(1088) + Chr(1086) + Chr(1081) + Chr(1090) + Chr(1077) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + ' ' + Chr(1087) + Chr(1088) + Chr(1080) + Chr(1085) + Chr(1094) + Chr(1080) + Chr(1087) + Chr(1080) + Chr(1072) + Chr(1083) + Chr(1100) + Chr(1085) + Chr(1086) + Chr(1081) + ' ' + Chr(1089) + Chr(1093) + Chr(1077) + Chr(1084) + Chr(1099) + '.');
    gBuiltin.Add('ErrorNotSch=' + Chr(1058) + Chr(1077) + Chr(1082) + Chr(1091) + Chr(1097) + Chr(1080) + Chr(1081) + ' ' + Chr(1076) + Chr(1086) + Chr(1082) + Chr(1091) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1090) + ' - ' + Chr(1085) + Chr(1077) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + ' ' + Chr(1089) + Chr(1093) + Chr(1077) + Chr(1084) + Chr(1099) + '. ' + Chr(1054) + Chr(1090) + Chr(1082) + Chr(1088) + Chr(1086) + Chr(1081) + Chr(1090) + Chr(1077) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + ' .SchDoc.');
    gBuiltin.Add('ErrorNoComps=' + Chr(1053) + Chr(1072) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1077) + ' ' + Chr(1085) + Chr(1077) + ' ' + Chr(1085) + Chr(1072) + Chr(1081) + Chr(1076) + Chr(1077) + Chr(1085) + Chr(1086) + ' ' + Chr(1082) + Chr(1086) + Chr(1084) + Chr(1087) + Chr(1086) + Chr(1085) + Chr(1077) + Chr(1085) + Chr(1090) + Chr(1086) + Chr(1074) + ' ' + Chr(1089) + ' ' + Chr(1087) + Chr(1086) + Chr(1079) + Chr(1080) + Chr(1094) + Chr(1080) + Chr(1086) + Chr(1085) + Chr(1085) + Chr(1099) + Chr(1084) + ' ' + Chr(1086) + Chr(1073) + Chr(1086) + Chr(1079) + Chr(1085) + Chr(1072) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1077) + Chr(1084) + '. ' + Chr(1058) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1072) + ' ' + Chr(1085) + Chr(1077) + ' ' + Chr(1087) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1085) + Chr(1072) + '.');
    gBuiltin.Add('ErrorFirstRec=' + Chr(1053) + Chr(1086) + Chr(1084) + Chr(1077) + Chr(1088) + ' ' + Chr(1087) + Chr(1077) + Chr(1088) + Chr(1074) + Chr(1086) + Chr(1081) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1080) + ' (%0) ' + Chr(1073) + Chr(1086) + Chr(1083) + Chr(1100) + Chr(1096) + Chr(1077) + ' ' + Chr(1095) + Chr(1080) + Chr(1089) + Chr(1083) + Chr(1072) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1077) + Chr(1081) + ' (%1).');
    gBuiltin.Add('ErrorFontSize=' + Chr(1050) + Chr(1077) + Chr(1075) + Chr(1083) + Chr(1100) + ' ' + Chr(1096) + Chr(1088) + Chr(1080) + Chr(1092) + Chr(1090) + Chr(1072) + ' - ' + Chr(1087) + Chr(1086) + Chr(1083) + Chr(1086) + Chr(1078) + Chr(1080) + Chr(1090) + Chr(1077) + Chr(1083) + Chr(1100) + Chr(1085) + Chr(1086) + Chr(1077) + ' ' + Chr(1095) + Chr(1080) + Chr(1089) + Chr(1083) + Chr(1086) + ' ' + Chr(1087) + Chr(1091) + Chr(1085) + Chr(1082) + Chr(1090) + Chr(1086) + Chr(1074) + '.');
    gBuiltin.Add('ErrorFontName=' + Chr(1059) + Chr(1082) + Chr(1072) + Chr(1078) + Chr(1080) + Chr(1090) + Chr(1077) + ' ' + Chr(1080) + Chr(1084) + Chr(1103) + ' ' + Chr(1096) + Chr(1088) + Chr(1080) + Chr(1092) + Chr(1090) + Chr(1072) + '.');
    gBuiltin.Add('ErrorFormFill=' + Chr(1053) + Chr(1077) + ' ' + Chr(1091) + Chr(1076) + Chr(1072) + Chr(1083) + Chr(1086) + Chr(1089) + Chr(1100) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1086) + Chr(1083) + Chr(1085) + Chr(1080) + Chr(1090) + Chr(1100) + ' ' + Chr(1086) + Chr(1082) + Chr(1085) + Chr(1086) + ' ' + Chr(1085) + Chr(1072) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1082) + '. ' + Chr(1048) + Chr(1089) + Chr(1087) + Chr(1086) + Chr(1083) + Chr(1100) + Chr(1079) + Chr(1091) + Chr(1081) + Chr(1090) + Chr(1077) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1072) + Chr(1089) + Chr(1085) + Chr(1086) + Chr(1081) + ' ' + Chr(1074) + Chr(1072) + Chr(1088) + Chr(1080) + Chr(1072) + Chr(1085) + Chr(1090) + ' SpecForEskd_v2_backup.pas.');
    gBuiltin.Add('ErrorFormShow=' + Chr(1053) + Chr(1077) + ' ' + Chr(1091) + Chr(1076) + Chr(1072) + Chr(1083) + Chr(1086) + Chr(1089) + Chr(1100) + ' ' + Chr(1086) + Chr(1090) + Chr(1082) + Chr(1088) + Chr(1099) + Chr(1090) + Chr(1100) + ' ' + Chr(1086) + Chr(1082) + Chr(1085) + Chr(1086) + ' ' + Chr(1085) + Chr(1072) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1082) + '. ' + Chr(1055) + Chr(1088) + Chr(1086) + Chr(1074) + Chr(1077) + Chr(1088) + Chr(1100) + Chr(1090) + Chr(1077) + ', ' + Chr(1095) + Chr(1090) + Chr(1086) + ' SpecForEskd.dfm ' + Chr(1083) + Chr(1077) + Chr(1078) + Chr(1080) + Chr(1090) + ' ' + Chr(1088) + Chr(1103) + Chr(1076) + Chr(1086) + Chr(1084) + ' ' + Chr(1089) + Chr(1086) + ' ' + Chr(1089) + Chr(1082) + Chr(1088) + Chr(1080) + Chr(1087) + Chr(1090) + Chr(1086) + Chr(1084) + '. ' + Chr(1047) + Chr(1072) + Chr(1087) + Chr(1072) + Chr(1089) + Chr(1085) + Chr(1086) + Chr(1081) + ' ' + Chr(1074) + Chr(1072) + Chr(1088) + Chr(1080) + Chr(1072) + Chr(1085) + Chr(1090) + ' - SpecForEskd_v2_backup.pas (' + Chr(1073) + Chr(1077) + Chr(1079) + ' ' + Chr(1086) + Chr(1082) + Chr(1085) + Chr(1072) + ').');
    gBuiltin.Add('InfoCancelled=' + Chr(1054) + Chr(1090) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1077) + Chr(1085) + Chr(1086) + '. ' + Chr(1055) + Chr(1072) + Chr(1088) + Chr(1072) + Chr(1084) + Chr(1077) + Chr(1090) + Chr(1088) + ' %0 ' + Chr(1091) + ' ' + Chr(1082) + Chr(1086) + Chr(1084) + Chr(1087) + Chr(1086) + Chr(1085) + Chr(1077) + Chr(1085) + Chr(1090) + Chr(1086) + Chr(1074) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1072) + Chr(1085) + '.');
    gBuiltin.Add('InfoAllSkipped=' + Chr(1042) + Chr(1089) + Chr(1077) + ' ' + Chr(1087) + Chr(1086) + Chr(1079) + Chr(1080) + Chr(1094) + Chr(1080) + Chr(1080) + ' ' + Chr(1087) + Chr(1086) + Chr(1084) + Chr(1077) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1099) + ' ' + Chr(1082) + Chr(1072) + Chr(1082) + ' ' + Chr(1087) + Chr(1088) + Chr(1086) + Chr(1087) + Chr(1091) + Chr(1097) + Chr(1077) + Chr(1085) + Chr(1085) + Chr(1099) + Chr(1077) + '. ' + Chr(1058) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1072) + ' ' + Chr(1085) + Chr(1077) + ' ' + Chr(1087) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1085) + Chr(1072) + '.');
    gBuiltin.Add('InfoBuilt=' + Chr(1055) + Chr(1077) + Chr(1088) + Chr(1077) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1100) + ' ' + Chr(1087) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1085) + ': ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + ' ' + Chr(1085) + Chr(1072) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1077) + ' - %0 (' + Chr(1074) + ' ' + Chr(1089) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1082) + Chr(1077) + ' - %1, ' + Chr(1086) + Chr(1073) + Chr(1098) + Chr(1077) + Chr(1076) + Chr(1080) + Chr(1085) + Chr(1105) + Chr(1085) + Chr(1085) + Chr(1099) + Chr(1093) + ' ' + Chr(1075) + Chr(1088) + Chr(1091) + Chr(1087) + Chr(1087) + ' - %2).\n' + Chr(1041) + Chr(1083) + Chr(1086) + Chr(1082) + Chr(1086) + Chr(1074) + ' ' + Chr(1089) + Chr(1083) + Chr(1077) + Chr(1074) + Chr(1072) + ' ' + Chr(1086) + Chr(1090) + ' ' + Chr(1096) + Chr(1090) + Chr(1072) + Chr(1084) + Chr(1087) + Chr(1072) + ': %3, ' + Chr(1085) + Chr(1072) + Chr(1076) + ' ' + Chr(1096) + Chr(1090) + Chr(1072) + Chr(1084) + Chr(1087) + Chr(1086) + Chr(1084) + ': %4.\n' + Chr(1053) + Chr(1072) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1081) + Chr(1082) + Chr(1080) + ' ' + Chr(1089) + Chr(1093) + Chr(1077) + Chr(1084) + Chr(1099) + ': %5');
    gBuiltin.Add('InfoDeficit=' + Chr(1053) + Chr(1072) + ' ' + Chr(1101) + Chr(1090) + Chr(1086) + Chr(1084) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1077) + ' ' + Chr(1085) + Chr(1077) + ' ' + Chr(1093) + Chr(1074) + Chr(1072) + Chr(1090) + Chr(1072) + Chr(1077) + Chr(1090) + ' ' + Chr(1084) + Chr(1077) + Chr(1089) + Chr(1090) + Chr(1072) + ' ' + Chr(1076) + Chr(1083) + Chr(1103) + ' %0 ' + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1082) + '.\n' + Chr(1057) + Chr(1086) + Chr(1079) + Chr(1076) + Chr(1072) + Chr(1081) + Chr(1090) + Chr(1077) + ' ' + Chr(1085) + Chr(1086) + Chr(1074) + Chr(1099) + Chr(1081) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + ' (File -> New -> Schematic, ' + Chr(1085) + Chr(1091) + Chr(1078) + Chr(1085) + Chr(1099) + Chr(1081) + ' ' + Chr(1092) + Chr(1086) + Chr(1088) + Chr(1084) + Chr(1072) + Chr(1090) + '),\n' + Chr(1076) + Chr(1086) + Chr(1073) + Chr(1072) + Chr(1074) + Chr(1100) + Chr(1090) + Chr(1077) + ' ' + Chr(1077) + Chr(1075) + Chr(1086) + ' ' + Chr(1074) + ' ' + Chr(1087) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1082) + Chr(1090) + ' ' + Chr(1080) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1091) + Chr(1089) + Chr(1090) + Chr(1080) + Chr(1090) + Chr(1077) + ' ' + Chr(1089) + Chr(1082) + Chr(1088) + Chr(1080) + Chr(1087) + Chr(1090) + ' ' + Chr(1085) + Chr(1072) + ' ' + Chr(1085) + Chr(1105) + Chr(1084) + ',\n' + Chr(1091) + Chr(1082) + Chr(1072) + Chr(1079) + Chr(1072) + Chr(1074) + ' ' + Chr(1074) + ' ' + Chr(1087) + Chr(1086) + Chr(1083) + Chr(1077) + ' "' + Chr(1055) + Chr(1077) + Chr(1088) + Chr(1074) + Chr(1072) + Chr(1103) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1100) + ' ' + Chr(1083) + Chr(1080) + Chr(1089) + Chr(1090) + Chr(1072) + '": %1.');
    gBuiltin.Add('InfoRollback=' + Chr(1058) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1072) + ' ' + Chr(1091) + Chr(1076) + Chr(1072) + Chr(1083) + Chr(1077) + Chr(1085) + Chr(1072) + ' (' + Chr(1086) + Chr(1090) + Chr(1082) + Chr(1072) + Chr(1090) + '). ' + Chr(1055) + Chr(1072) + Chr(1088) + Chr(1072) + Chr(1084) + Chr(1077) + Chr(1090) + Chr(1088) + Chr(1099) + ' %0 ' + Chr(1091) + ' ' + Chr(1082) + Chr(1086) + Chr(1084) + Chr(1087) + Chr(1086) + Chr(1085) + Chr(1077) + Chr(1085) + Chr(1090) + Chr(1086) + Chr(1074) + ' ' + Chr(1089) + Chr(1086) + Chr(1093) + Chr(1088) + Chr(1072) + Chr(1085) + Chr(1077) + Chr(1085) + Chr(1099) + '.');
    gBuiltin.Add('InfoCancelSummary=' + Chr(1055) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1077) + ' ' + Chr(1086) + Chr(1090) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1077) + Chr(1085) + Chr(1086) + ' (' + Chr(1089) + Chr(1074) + Chr(1086) + Chr(1076) + Chr(1082) + Chr(1072) + '). ' + Chr(1055) + Chr(1088) + Chr(1077) + Chr(1078) + Chr(1085) + Chr(1103) + Chr(1103) + ' ' + Chr(1090) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1072) + ' ' + Chr(1085) + Chr(1077) + ' ' + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1085) + Chr(1091) + Chr(1090) + Chr(1072) + '; ' + Chr(1087) + Chr(1072) + Chr(1088) + Chr(1072) + Chr(1084) + Chr(1077) + Chr(1090) + Chr(1088) + ' %0 ' + Chr(1091) + ' ' + Chr(1082) + Chr(1086) + Chr(1084) + Chr(1087) + Chr(1086) + Chr(1085) + Chr(1077) + Chr(1085) + Chr(1090) + Chr(1086) + Chr(1074) + ' ' + Chr(1079) + Chr(1072) + Chr(1087) + Chr(1080) + Chr(1089) + Chr(1072) + Chr(1085) + '.');
    gBuiltin.Add('TableHeaderPozo=' + Chr(1055) + Chr(1086) + Chr(1079) + '. ' + Chr(1086) + Chr(1073) + Chr(1086) + Chr(1079) + Chr(1085) + Chr(1072) + Chr(1095) + Chr(1077) + Chr(1085) + Chr(1080) + Chr(1077));
    gBuiltin.Add('TableHeaderName=' + Chr(1053) + Chr(1072) + Chr(1080) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1086) + Chr(1074) + Chr(1072) + Chr(1085) + Chr(1080) + Chr(1077));
    gBuiltin.Add('TableHeaderQty=' + Chr(1050) + Chr(1086) + Chr(1083) + '.');
    gBuiltin.Add('TableHeaderPrim=' + Chr(1055) + Chr(1088) + Chr(1080) + Chr(1084) + Chr(1077) + Chr(1095) + Chr(1072) + Chr(1085) + Chr(1080) + Chr(1077));
    gBuiltin.Add('DeleteSuccess=' + Chr(1059) + Chr(1076) + Chr(1072) + Chr(1083) + Chr(1077) + Chr(1085) + Chr(1086) + ' ' + Chr(1086) + Chr(1073) + Chr(1098) + Chr(1077) + Chr(1082) + Chr(1090) + Chr(1086) + Chr(1074) + ' ' + Chr(1090) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1099) + ': %0. ' + Chr(1044) + Chr(1086) + Chr(1082) + Chr(1091) + Chr(1084) + Chr(1077) + Chr(1085) + Chr(1090) + ' ' + Chr(1089) + Chr(1086) + Chr(1093) + Chr(1088) + Chr(1072) + Chr(1085) + Chr(1105) + Chr(1085) + '.');
    gBuiltin.Add('DeleteNotFound=' + Chr(1056) + Chr(1072) + Chr(1085) + Chr(1077) + Chr(1077) + ' ' + Chr(1087) + Chr(1086) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1085) + Chr(1085) + Chr(1072) + Chr(1103) + ' ' + Chr(1090) + Chr(1072) + Chr(1073) + Chr(1083) + Chr(1080) + Chr(1094) + Chr(1072) + ' ' + Chr(1085) + Chr(1077) + ' ' + Chr(1085) + Chr(1072) + Chr(1081) + Chr(1076) + Chr(1077) + Chr(1085) + Chr(1072) + ' (' + Chr(1074) + Chr(1086) + Chr(1079) + Chr(1084) + Chr(1086) + Chr(1078) + Chr(1085) + Chr(1086) + ', ' + Chr(1086) + Chr(1085) + Chr(1072) + ' ' + Chr(1073) + Chr(1099) + Chr(1083) + Chr(1072) + ' ' + Chr(1087) + Chr(1077) + Chr(1088) + Chr(1077) + Chr(1084) + Chr(1077) + Chr(1097) + Chr(1077) + Chr(1085) + Chr(1072) + ' ' + Chr(1074) + Chr(1088) + Chr(1091) + Chr(1095) + Chr(1085) + Chr(1091) + Chr(1102) + ').');
    gBuiltin.Add('SaveSettingsError=' + Chr(1053) + Chr(1077) + ' ' + Chr(1091) + Chr(1076) + Chr(1072) + Chr(1083) + Chr(1086) + Chr(1089) + Chr(1100) + ' ' + Chr(1089) + Chr(1086) + Chr(1093) + Chr(1088) + Chr(1072) + Chr(1085) + Chr(1080) + Chr(1090) + Chr(1100) + ' ' + Chr(1092) + Chr(1072) + Chr(1081) + Chr(1083) + ' ' + Chr(1085) + Chr(1072) + Chr(1089) + Chr(1090) + Chr(1088) + Chr(1086) + Chr(1077) + Chr(1082) + ': %0');
End;

{ Запасной вариант: если Chr() для кодов больше 255 не работает в этой
{ версии DelphiScript, строки собираются #-литералами (тот же механизм,
{ что и проверенный #13#10). }
Procedure AddBuiltinLit(Dummy : Integer);
Begin
    gBuiltin.Add('Title=' + #1055#1077#1088#1077#1095#1077#1085#1100 + ' ' + #1101#1083#1077#1084#1077#1085#1090#1086#1074 + ' (' + #1045#1057#1050#1044 + ') - ' + #1089#1087#1080#1089#1086#1082 + ' ' + #1080 + ' ' + #1085#1072#1089#1090#1088#1086#1081#1082#1080);
    gBuiltin.Add('FontLabel=' + #1064#1088#1080#1092#1090 + ' ' + #1090#1072#1073#1083#1080#1094#1099);
    gBuiltin.Add('SizeLabel=' + #1050#1077#1075#1083#1100 + ', ' + #1087#1090);
    gBuiltin.Add('TasksLabel=' + #1047#1072#1076#1072#1095#1080);
    gBuiltin.Add('RowLabel=' + #1042#1099#1073#1088#1072#1085#1085#1072#1103 + ' ' + #1089#1090#1088#1086#1082#1072);
    gBuiltin.Add('ContLabel=' + #1055#1088#1086#1076#1086#1083#1078#1077#1085#1080#1077 + ' ' + #1080 + ' ' + #1092#1086#1088#1084#1091#1083#1072);
    gBuiltin.Add('MergeCheckbox=' + #1054#1073#1098#1077#1076#1080#1085#1103#1090#1100 + ' ' + #1087#1086#1089#1083#1077#1076#1086#1074#1072#1090#1077#1083#1100#1085#1099#1077 + ' ' + #1086#1073#1086#1079#1085#1072#1095#1077#1085#1080#1103);
    gBuiltin.Add('PreviewCheckbox=' + #1055#1086#1082#1072#1079#1099#1074#1072#1090#1100 + ' ' + #1089#1074#1086#1076#1082#1091 + ' ' + #1087#1077#1088#1077#1076 + ' ' + #1087#1086#1089#1090#1088#1086#1077#1085#1080#1077#1084);
    gBuiltin.Add('SaveCheckbox=' + #1057#1086#1093#1088#1072#1085#1103#1090#1100 + ' ' + #1085#1072#1089#1090#1088#1086#1081#1082#1080 + ' ' + #1076#1083#1103 + ' ' + #1101#1090#1086#1081 + ' ' + #1089#1093#1077#1084#1099);
    gBuiltin.Add('FirstRecLabel=' + #1055#1077#1088#1074#1072#1103 + ' ' + #1079#1072#1087#1080#1089#1100 + ' ' + #1083#1080#1089#1090#1072);
    gBuiltin.Add('TemplateLabel=' + #1060#1086#1088#1084#1091#1083#1072 + ' ' + #1085#1072#1080#1084#1077#1085#1086#1074#1072#1085#1080#1081 + ' (#' + #1055#1072#1088#1072#1084#1077#1090#1088 + '#)');
    gBuiltin.Add('RowMergeLabel=' + #1054#1073#1098#1077#1076#1080#1085#1080#1090#1100 + ' ' + #1101#1090#1091 + ' ' + #1075#1088#1091#1087#1087#1091);
    gBuiltin.Add('RowSkipLabel=' + #1055#1088#1086#1087#1091#1089#1090#1080#1090#1100 + ' ' + #1087#1086#1079#1080#1094#1080#1102);
    gBuiltin.Add('RowGapLabel=' + #1055#1091#1089#1090#1072#1103 + ' ' + #1089#1090#1088#1086#1082#1072 + ' ' + #1087#1077#1088#1077#1076 + ' ' + #1079#1072#1087#1080#1089#1100#1102);
    gBuiltin.Add('BtnOk=' + #1055#1086#1089#1090#1088#1086#1080#1090#1100);
    gBuiltin.Add('BtnCancel=' + #1054#1090#1084#1077#1085#1072);
    gBuiltin.Add('StatusText=' + #1057#1090#1088#1086#1082 + ': %0; ' + #1086#1073#1098#1077#1076#1080#1085#1105#1085#1085#1099#1093 + ' ' + #1075#1088#1091#1087#1087 + ': %1; ' + #1087#1088#1086#1087#1091#1097#1077#1085#1086 + ' ' + #1087#1086#1079#1080#1094#1080#1081 + ': %2; ' + #1087#1091#1089#1090#1099#1093 + ' ' + #1089#1090#1088#1086#1082 + ': %3. ' + #1042#1099#1076#1077#1083#1080#1090#1077 + ' ' + #1089#1090#1088#1086#1082#1091 + ' - ' + #1092#1083#1072#1078#1082#1080 + ' ' + #1089#1087#1088#1072#1074#1072 + ' ' + #1087#1088#1080#1084#1077#1085#1103#1102#1090#1089#1103 + ' ' + #1082 + ' ' + #1085#1077#1081 + '.');
    gBuiltin.Add('GridColNo=' + #8470);
    gBuiltin.Add('GridColDes=' + #1054#1073#1086#1079#1085#1072#1095#1077#1085#1080#1077);
    gBuiltin.Add('GridColName=' + #1053#1072#1080#1084#1077#1085#1086#1074#1072#1085#1080#1077);
    gBuiltin.Add('GridColQty=' + #1050#1086#1083 + '.');
    gBuiltin.Add('GridColPrim=' + #1055#1088#1080#1084 + '.');
    gBuiltin.Add('GridColMerge=' + #1054#1073#1098#1077#1076 + '.');
    gBuiltin.Add('GridColSkip=' + #1055#1088#1086#1087 + '.');
    gBuiltin.Add('GridColGap=' + #1055#1091#1089#1090#1086);
    gBuiltin.Add('SumRows=' + #1057#1090#1088#1086#1082 + ' ' + #1082 + ' ' + #1074#1099#1074#1086#1076#1091 + ': %0 (' + #1074 + ' ' + #1089#1087#1080#1089#1082#1077 + ': %1, ' + #1086#1073#1098#1077#1076#1080#1085#1105#1085#1085#1099#1093 + ' ' + #1075#1088#1091#1087#1087 + ': %2)');
    gBuiltin.Add('SumSheet=' + #1051#1080#1089#1090 + ': %0 x %1 ' + #1084#1084);
    gBuiltin.Add('SumLeft=' + #1041#1083#1086#1082#1086#1074 + ' ' + #1089#1083#1077#1074#1072 + ' ' + #1086#1090 + ' ' + #1096#1090#1072#1084#1087#1072 + ': %0 ' + #1087#1086 + ' %1 ' + #1089#1090#1088#1086#1082 + ' (' + #1087#1088#1086#1076#1086#1083#1078#1077#1085#1080#1077 + ' - ' + #1089#1085#1080#1079#1091 + ' ' + #1074#1074#1077#1088#1093 + ', ' + #1086#1090 + ' ' + #1085#1080#1078#1085#1077#1081 + ' ' + #1088#1072#1084#1082#1080 + ' ' + #1083#1080#1089#1090#1072 + ')');
    gBuiltin.Add('SumAbove=' + #1041#1083#1086#1082#1086#1074 + ' ' + #1085#1072#1076 + ' ' + #1096#1090#1072#1084#1087#1086#1084 + ': %0 ' + #1087#1086 + ' %1 ' + #1089#1090#1088#1086#1082 + ' (' + #1087#1077#1088#1074#1099#1081 + ' ' + #1073#1083#1086#1082 + ' - ' + #1089#1088#1072#1079#1091 + ' ' + #1085#1072#1076 + ' ' + #1096#1090#1072#1084#1087#1086#1084 + ', ' + #1085#1080#1079 + ' - ' + #1074#1077#1088#1093 + ' ' + #1086#1089#1085#1086#1074#1085#1086#1081 + ' ' + #1085#1072#1076#1087#1080#1089#1080 + ')');
    gBuiltin.Add('SumFit=' + #1042#1084#1077#1089#1090#1080#1090#1089#1103 + ' ' + #1085#1072 + ' ' + #1101#1090#1086#1084 + ' ' + #1083#1080#1089#1090#1077 + ': %0');
    gBuiltin.Add('SumFont=' + #1064#1088#1080#1092#1090 + ': %0 %1 ' + #1087#1090);
    gBuiltin.Add('SumSaved=' + #1053#1072#1089#1090#1088#1086#1081#1082#1080 + ' ' + #1089#1093#1077#1084#1099 + ': %0');
    gBuiltin.Add('DeficitWarning=' + #1053#1045 + ' ' + #1087#1086#1084#1077#1097#1072#1077#1090#1089#1103 + ' ' + #1085#1072 + ' ' + #1101#1090#1086#1084 + ' ' + #1083#1080#1089#1090#1077 + ': %0 ' + #1089#1090#1088#1086#1082 + '. ' + #1057#1086#1079#1076#1072#1081#1090#1077 + ' ' + #1085#1086#1074#1099#1081 + ' ' + #1083#1080#1089#1090 + ' ' + #1085#1091#1078#1085#1086#1075#1086 + ' ' + #1092#1086#1088#1084#1072#1090#1072 + ', ' + #1076#1086#1073#1072#1074#1100#1090#1077 + ' ' + #1077#1075#1086 + ' ' + #1074 + ' ' + #1087#1088#1086#1077#1082#1090 + ' ' + #1080 + ' ' + #1079#1072#1087#1091#1089#1090#1080#1090#1077 + ' ' + #1089#1082#1088#1080#1087#1090 + ' ' + #1085#1072 + ' ' + #1085#1105#1084 + ', ' + #1091#1082#1072#1079#1072#1074 + ' ' + #1085#1086#1084#1077#1088 + ' ' + #1087#1077#1088#1074#1086#1081 + ' ' + #1079#1072#1087#1080#1089#1080 + ' ' + #1087#1088#1086#1076#1086#1083#1078#1077#1085#1080#1103 + '.');
    gBuiltin.Add('ConfirmBuild=' + #1057#1090#1088#1086#1080#1090#1100 + ' ' + #1087#1077#1088#1077#1095#1077#1085#1100 + ' ' + #1101#1083#1077#1084#1077#1085#1090#1086#1074 + ' ' + #1085#1072 + ' ' + #1101#1090#1086#1084 + ' ' + #1083#1080#1089#1090#1077 + '?');
    gBuiltin.Add('ConfirmKeep=' + #1055#1077#1088#1077#1095#1077#1085#1100 + ' ' + #1087#1086#1089#1090#1088#1086#1077#1085 + ' ' + #1080 + ' ' + #1089#1086#1093#1088#1072#1085#1105#1085 + '. ' + #1054#1089#1090#1072#1074#1080#1090#1100 + ' ' + #1077#1075#1086 + ' ' + #1085#1072 + ' ' + #1083#1080#1089#1090#1077 + '?\n("' + #1053#1077#1090 + '" - ' + #1090#1072#1073#1083#1080#1094#1072 + ' ' + #1073#1091#1076#1077#1090 + ' ' + #1091#1076#1072#1083#1077#1085#1072 + ', ' + #1086#1090#1082#1072#1090 + ')');
    gBuiltin.Add('ErrorNoDoc=' + #1053#1077#1090 + ' ' + #1072#1082#1090#1080#1074#1085#1086#1075#1086 + ' ' + #1076#1086#1082#1091#1084#1077#1085#1090#1072 + '. ' + #1054#1090#1082#1088#1086#1081#1090#1077 + ' ' + #1083#1080#1089#1090 + ' ' + #1087#1088#1080#1085#1094#1080#1087#1080#1072#1083#1100#1085#1086#1081 + ' ' + #1089#1093#1077#1084#1099 + '.');
    gBuiltin.Add('ErrorNotSch=' + #1058#1077#1082#1091#1097#1080#1081 + ' ' + #1076#1086#1082#1091#1084#1077#1085#1090 + ' - ' + #1085#1077 + ' ' + #1083#1080#1089#1090 + ' ' + #1089#1093#1077#1084#1099 + '. ' + #1054#1090#1082#1088#1086#1081#1090#1077 + ' ' + #1083#1080#1089#1090 + ' .SchDoc.');
    gBuiltin.Add('ErrorNoComps=' + #1053#1072 + ' ' + #1083#1080#1089#1090#1077 + ' ' + #1085#1077 + ' ' + #1085#1072#1081#1076#1077#1085#1086 + ' ' + #1082#1086#1084#1087#1086#1085#1077#1085#1090#1086#1074 + ' ' + #1089 + ' ' + #1087#1086#1079#1080#1094#1080#1086#1085#1085#1099#1084 + ' ' + #1086#1073#1086#1079#1085#1072#1095#1077#1085#1080#1077#1084 + '. ' + #1058#1072#1073#1083#1080#1094#1072 + ' ' + #1085#1077 + ' ' + #1087#1086#1089#1090#1088#1086#1077#1085#1072 + '.');
    gBuiltin.Add('ErrorFirstRec=' + #1053#1086#1084#1077#1088 + ' ' + #1087#1077#1088#1074#1086#1081 + ' ' + #1079#1072#1087#1080#1089#1080 + ' (%0) ' + #1073#1086#1083#1100#1096#1077 + ' ' + #1095#1080#1089#1083#1072 + ' ' + #1079#1072#1087#1080#1089#1077#1081 + ' (%1).');
    gBuiltin.Add('ErrorFontSize=' + #1050#1077#1075#1083#1100 + ' ' + #1096#1088#1080#1092#1090#1072 + ' - ' + #1087#1086#1083#1086#1078#1080#1090#1077#1083#1100#1085#1086#1077 + ' ' + #1095#1080#1089#1083#1086 + ' ' + #1087#1091#1085#1082#1090#1086#1074 + '.');
    gBuiltin.Add('ErrorFontName=' + #1059#1082#1072#1078#1080#1090#1077 + ' ' + #1080#1084#1103 + ' ' + #1096#1088#1080#1092#1090#1072 + '.');
    gBuiltin.Add('ErrorFormFill=' + #1053#1077 + ' ' + #1091#1076#1072#1083#1086#1089#1100 + ' ' + #1079#1072#1087#1086#1083#1085#1080#1090#1100 + ' ' + #1086#1082#1085#1086 + ' ' + #1085#1072#1089#1090#1088#1086#1077#1082 + '. ' + #1048#1089#1087#1086#1083#1100#1079#1091#1081#1090#1077 + ' ' + #1079#1072#1087#1072#1089#1085#1086#1081 + ' ' + #1074#1072#1088#1080#1072#1085#1090 + ' SpecForEskd_v2_backup.pas.');
    gBuiltin.Add('ErrorFormShow=' + #1053#1077 + ' ' + #1091#1076#1072#1083#1086#1089#1100 + ' ' + #1086#1090#1082#1088#1099#1090#1100 + ' ' + #1086#1082#1085#1086 + ' ' + #1085#1072#1089#1090#1088#1086#1077#1082 + '. ' + #1055#1088#1086#1074#1077#1088#1100#1090#1077 + ', ' + #1095#1090#1086 + ' SpecForEskd.dfm ' + #1083#1077#1078#1080#1090 + ' ' + #1088#1103#1076#1086#1084 + ' ' + #1089#1086 + ' ' + #1089#1082#1088#1080#1087#1090#1086#1084 + '. ' + #1047#1072#1087#1072#1089#1085#1086#1081 + ' ' + #1074#1072#1088#1080#1072#1085#1090 + ' - SpecForEskd_v2_backup.pas (' + #1073#1077#1079 + ' ' + #1086#1082#1085#1072 + ').');
    gBuiltin.Add('InfoCancelled=' + #1054#1090#1084#1077#1085#1077#1085#1086 + '. ' + #1055#1072#1088#1072#1084#1077#1090#1088 + ' %0 ' + #1091 + ' ' + #1082#1086#1084#1087#1086#1085#1077#1085#1090#1086#1074 + ' ' + #1079#1072#1087#1080#1089#1072#1085 + '.');
    gBuiltin.Add('InfoAllSkipped=' + #1042#1089#1077 + ' ' + #1087#1086#1079#1080#1094#1080#1080 + ' ' + #1087#1086#1084#1077#1095#1077#1085#1099 + ' ' + #1082#1072#1082 + ' ' + #1087#1088#1086#1087#1091#1097#1077#1085#1085#1099#1077 + '. ' + #1058#1072#1073#1083#1080#1094#1072 + ' ' + #1085#1077 + ' ' + #1087#1086#1089#1090#1088#1086#1077#1085#1072 + '.');
    gBuiltin.Add('InfoBuilt=' + #1055#1077#1088#1077#1095#1077#1085#1100 + ' ' + #1087#1086#1089#1090#1088#1086#1077#1085 + ': ' + #1089#1090#1088#1086#1082 + ' ' + #1085#1072 + ' ' + #1083#1080#1089#1090#1077 + ' - %0 (' + #1074 + ' ' + #1089#1087#1080#1089#1082#1077 + ' - %1, ' + #1086#1073#1098#1077#1076#1080#1085#1105#1085#1085#1099#1093 + ' ' + #1075#1088#1091#1087#1087 + ' - %2).\n' + #1041#1083#1086#1082#1086#1074 + ' ' + #1089#1083#1077#1074#1072 + ' ' + #1086#1090 + ' ' + #1096#1090#1072#1084#1087#1072 + ': %3, ' + #1085#1072#1076 + ' ' + #1096#1090#1072#1084#1087#1086#1084 + ': %4.\n' + #1053#1072#1089#1090#1088#1086#1081#1082#1080 + ' ' + #1089#1093#1077#1084#1099 + ': %5');
    gBuiltin.Add('InfoDeficit=' + #1053#1072 + ' ' + #1101#1090#1086#1084 + ' ' + #1083#1080#1089#1090#1077 + ' ' + #1085#1077 + ' ' + #1093#1074#1072#1090#1072#1077#1090 + ' ' + #1084#1077#1089#1090#1072 + ' ' + #1076#1083#1103 + ' %0 ' + #1089#1090#1088#1086#1082 + '.\n' + #1057#1086#1079#1076#1072#1081#1090#1077 + ' ' + #1085#1086#1074#1099#1081 + ' ' + #1083#1080#1089#1090 + ' (File -> New -> Schematic, ' + #1085#1091#1078#1085#1099#1081 + ' ' + #1092#1086#1088#1084#1072#1090 + '),\n' + #1076#1086#1073#1072#1074#1100#1090#1077 + ' ' + #1077#1075#1086 + ' ' + #1074 + ' ' + #1087#1088#1086#1077#1082#1090 + ' ' + #1080 + ' ' + #1079#1072#1087#1091#1089#1090#1080#1090#1077 + ' ' + #1089#1082#1088#1080#1087#1090 + ' ' + #1085#1072 + ' ' + #1085#1105#1084 + ',\n' + #1091#1082#1072#1079#1072#1074 + ' ' + #1074 + ' ' + #1087#1086#1083#1077 + ' "' + #1055#1077#1088#1074#1072#1103 + ' ' + #1079#1072#1087#1080#1089#1100 + ' ' + #1083#1080#1089#1090#1072 + '": %1.');
    gBuiltin.Add('InfoRollback=' + #1058#1072#1073#1083#1080#1094#1072 + ' ' + #1091#1076#1072#1083#1077#1085#1072 + ' (' + #1086#1090#1082#1072#1090 + '). ' + #1055#1072#1088#1072#1084#1077#1090#1088#1099 + ' %0 ' + #1091 + ' ' + #1082#1086#1084#1087#1086#1085#1077#1085#1090#1086#1074 + ' ' + #1089#1086#1093#1088#1072#1085#1077#1085#1099 + '.');
    gBuiltin.Add('InfoCancelSummary=' + #1055#1086#1089#1090#1088#1086#1077#1085#1080#1077 + ' ' + #1086#1090#1084#1077#1085#1077#1085#1086 + ' (' + #1089#1074#1086#1076#1082#1072 + '). ' + #1055#1088#1077#1078#1085#1103#1103 + ' ' + #1090#1072#1073#1083#1080#1094#1072 + ' ' + #1085#1077 + ' ' + #1090#1088#1086#1085#1091#1090#1072 + '; ' + #1087#1072#1088#1072#1084#1077#1090#1088 + ' %0 ' + #1091 + ' ' + #1082#1086#1084#1087#1086#1085#1077#1085#1090#1086#1074 + ' ' + #1079#1072#1087#1080#1089#1072#1085 + '.');
    gBuiltin.Add('TableHeaderPozo=' + #1055#1086#1079 + '. ' + #1086#1073#1086#1079#1085#1072#1095#1077#1085#1080#1077);
    gBuiltin.Add('TableHeaderName=' + #1053#1072#1080#1084#1077#1085#1086#1074#1072#1085#1080#1077);
    gBuiltin.Add('TableHeaderQty=' + #1050#1086#1083 + '.');
    gBuiltin.Add('TableHeaderPrim=' + #1055#1088#1080#1084#1077#1095#1072#1085#1080#1077);
    gBuiltin.Add('DeleteSuccess=' + #1059#1076#1072#1083#1077#1085#1086 + ' ' + #1086#1073#1098#1077#1082#1090#1086#1074 + ' ' + #1090#1072#1073#1083#1080#1094#1099 + ': %0. ' + #1044#1086#1082#1091#1084#1077#1085#1090 + ' ' + #1089#1086#1093#1088#1072#1085#1105#1085 + '.');
    gBuiltin.Add('DeleteNotFound=' + #1056#1072#1085#1077#1077 + ' ' + #1087#1086#1089#1090#1088#1086#1077#1085#1085#1072#1103 + ' ' + #1090#1072#1073#1083#1080#1094#1072 + ' ' + #1085#1077 + ' ' + #1085#1072#1081#1076#1077#1085#1072 + ' (' + #1074#1086#1079#1084#1086#1078#1085#1086 + ', ' + #1086#1085#1072 + ' ' + #1073#1099#1083#1072 + ' ' + #1087#1077#1088#1077#1084#1077#1097#1077#1085#1072 + ' ' + #1074#1088#1091#1095#1085#1091#1102 + ').');
    gBuiltin.Add('SaveSettingsError=' + #1053#1077 + ' ' + #1091#1076#1072#1083#1086#1089#1100 + ' ' + #1089#1086#1093#1088#1072#1085#1080#1090#1100 + ' ' + #1092#1072#1081#1083 + ' ' + #1085#1072#1089#1090#1088#1086#1077#1082 + ': %0');
End;

{ Выбор варианта встроенной таблицы: проба Chr(1055) = кириллическая П. }
Procedure InitBuiltinLang(Dummy : Integer);
Var OK : Boolean;
Begin
    If Assigned(gBuiltin) Then Exit;
    gBuiltin := CreateObject(TStringList);
    OK := False;
    Try
        If Ord(Chr(1055)) = 1055 Then OK := True;
    Except
        OK := False;
    End;
    If OK Then AddBuiltinChr(0) Else AddBuiltinLit(0);
    gLangOK := OK;
End;

{ Загрузка языкового файла Lang.ini (НЕобязательного). Ищем в каталоге проекта }
{ (рядом с .PrjPcb) и в каталоге схемы. Значения проверяются на битые           }
{ перекодировки - при сомнении используются встроенные строки.                  }
Procedure LoadLanguage(Dummy : Integer);
Var Dirs, L2 : TStringList;
    I : Integer;
    IniPath : String;
Begin
    If Not Assigned(gLang) Then gLang := CreateObject(TStringList);
    If Not gLangOK Then Exit;    { Chr не работает - проверять ini нечем }
    Dirs := CreateObject(TStringList);
    IniPath := SettingsFilePath(0);
    If IniPath <> '' Then Dirs.Add(DirOfPath(IniPath));
    If gDoc <> Nil Then
        If DirOfPath(gDoc.DocumentName) <> '' Then
            Dirs.Add(DirOfPath(gDoc.DocumentName));
    I := 0;
    While I <= Dirs.Count - 1 Do
    Begin
        IniPath := Dirs.Strings[I] + 'Lang.ini';
        If FileExists(IniPath) Then
        Begin
            L2 := CreateObject(TStringList);
            Try
                L2.LoadFromFile(IniPath);
                If L2.Count > 0 Then
                Begin
                    gLang := L2;
                    Exit;
                End;
            Except
                { файл не читается - остаётся встроенная локализация }
            End;
        End;
        Inc(I);
    End;
End;

{ Вспомогательная функция замены плейсхолдеров %0..%5 }
Function ApplyParams(S : String) : String;
Begin
    Result := S;
    { последовательность \n в значении из ini превращаем в настоящие #13#10 }
    While Pos('\n', Result) > 0 Do
        Result := Copy(Result, 1, Pos('\n', Result) - 1) + #13#10 +
                  Copy(Result, Pos('\n', Result) + 2, Length(Result));
    If gParam0 <> '' Then While Pos('%0', Result) > 0 Do Result := Copy(Result, 1, Pos('%0', Result)-1) + gParam0 + Copy(Result, Pos('%0', Result)+2, Length(Result));
    If gParam1 <> '' Then While Pos('%1', Result) > 0 Do Result := Copy(Result, 1, Pos('%1', Result)-1) + gParam1 + Copy(Result, Pos('%1', Result)+2, Length(Result));
    If gParam2 <> '' Then While Pos('%2', Result) > 0 Do Result := Copy(Result, 1, Pos('%2', Result)-1) + gParam2 + Copy(Result, Pos('%2', Result)+2, Length(Result));
    If gParam3 <> '' Then While Pos('%3', Result) > 0 Do Result := Copy(Result, 1, Pos('%3', Result)-1) + gParam3 + Copy(Result, Pos('%3', Result)+2, Length(Result));
    If gParam4 <> '' Then While Pos('%4', Result) > 0 Do Result := Copy(Result, 1, Pos('%4', Result)-1) + gParam4 + Copy(Result, Pos('%4', Result)+2, Length(Result));
    If gParam5 <> '' Then While Pos('%5', Result) > 0 Do Result := Copy(Result, 1, Pos('%5', Result)-1) + gParam5 + Copy(Result, Pos('%5', Result)+2, Length(Result));
End;

{ Получение строки по ключу. Перед вызовом нужно заполнить gParam0..gParam5 }
Function GetLang(Key : String) : String;
Var S : String;
Begin
    S := '';
    If gLangOK And Assigned(gLang) Then S := Trim(gLang.Values[Key]);
    If (S = '') Or (Not LooksLikeText(S)) Then
    Begin
        If Assigned(gBuiltin) Then S := Trim(gBuiltin.Values[Key])
        Else S := '';
    End;
    If S = '' Then S := Key;    { нет ни ini, ни встроенной строки - ключ }
    Result := ApplyParams(S);
    { Сброс параметров после использования }
    gParam0 := ''; gParam1 := ''; gParam2 := ''; gParam3 := ''; gParam4 := ''; gParam5 := '';
End;

{ Обертки для диалогов }
Procedure ShowLangInfo(Key : String); Begin ShowInfo(GetLang(Key)); End;
Procedure ShowLangError(Key : String); Begin ShowError(GetLang(Key)); End;
Function ConfirmLang(Key : String) : Boolean; Begin Result := ConfirmNoYes(GetLang(Key)); End;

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

{ Имя файла без каталога и без расширения. ВАЖНО: имя берётся от ПОСЛЕДНЕГО
  обратного слэша - от первого даёт задвоение каталога в пути (прогон 4). }
Function BaseNameOfPath(P : String) : String;
Var I, Dot, LastSlash : Integer;
Begin
    Result := '';
    Dot := 0;
    LastSlash := 0;
    For I := Length(P) DownTo 1 Do
    Begin
        If (Dot = 0) And (Copy(P, I, 1) = '.') Then Dot := I;
        If (LastSlash = 0) And (Copy(P, I, 1) = '\') Then LastSlash := I;
    End;
    If (Dot = 0) Or (Dot <= LastSlash) Then Dot := Length(P) + 1;
    If Dot > LastSlash + 1 Then Result := Copy(P, LastSlash + 1, Dot - LastSlash - 1);
End;

{ Диапазон обозначений группы: R1, 3 -> 'R1-R3' }
Function JoinRange(Des : String; Q : Integer) : String;
Var Pfx : String;
    Num : Integer;
Begin
    ParseDesignator(Des, Pfx, Num);
    Result := Pfx + IntToStr(Num) + '-' + Pfx + IntToStr(Num + Q - 1);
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

{ Базовая геометрия таблицы в координатах Altium }
Procedure ComputeGeometry(Dummy : Integer);
Begin
    gW       := MM2Coord(TABLE_WIDTH_MM);
    gRH      := MM2Coord(ROW_HEIGHT_MM);
    gY0      := MM2Coord(Y_BOTTOM_MM);
    gY0Left  := MM2Coord(FRAME_BOTTOM_MM);
    gColPozo := MM2Coord(COL_POZO_MM);
    gColQty  := MM2Coord(COL_QTY_MM);
    gColPrim := MM2Coord(COL_PRIM_MM);
    gColName := gW - gColPozo - gColQty - gColPrim;
    gIndent  := MM2Coord(TEXT_INDENT_MM);
    gEps     := MM2Coord(1.0);
    gX0Rem   := MM2Coord(FRAME_LEFT_MM);
    gWAllRem := MM2Coord(FALLBACK_W_MM) - gX0Rem;   { уточняется в ComputeLayout }
End;

{ Сбор компонентов листа: чтение SpecForEskd / Value / Footprint, запись обратно }
Procedure CollectElements(Dummy : Integer);
Var Iter     : ISch_Iterator;
    Comp     : ISch_Component;
    Des, Spec, Val, Fp, NameStr : String;
Begin
    { Списки создаём заново при каждом запуске. В DelphiScript скриптовые
      классы создаются ТОЛЬКО через CreateObject: TStringList.Create даёт
      объект, чьи методы движок не находит ("Undeclared identifier: Clear"). }
    gDesignators := CreateObject(TStringList);
    gNames       := CreateObject(TStringList);

    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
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
    If Not Assigned(gDesignators) Then Exit;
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
{ Группы объединения и строки просмотра                                        }
{------------------------------------------------------------------------------}

{ Поиск групп одинаковых последовательных обозначений (одна буквенная часть,
  номера подряд, одно наименование) среди записей текущего листа.
  Диалогов не показывает - решение по каждой группе за флажком в окне. }
Procedure BuildGroups(Dummy : Integer);
Var I, J, Q, G, Num, NNum : Integer;
    Des, Pfx, NPfx : String;
Begin
    If Not Assigned(gDesignators) Then Exit;
    gGrpStart  := CreateObject(TStringList);
    gGrpCnt    := CreateObject(TStringList);
    gGrpMerged := CreateObject(TStringList);
    gRawGrp    := CreateObject(TStringList);
    gRawHead   := CreateObject(TStringList);
    I := 0;
    While I <= gDesignators.Count - 1 Do
    Begin
        If I < gFirstRecord - 1 Then
        Begin
            { записи предыдущих листов продолжения - вне групп }
            gRawGrp.Add('-1');
            gRawHead.Add('0');
            Inc(I);
            Continue;
        End;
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
        If Q > 1 Then
        Begin
            G := gGrpStart.Count;
            gGrpStart.Add(IntToStr(I));
            gGrpCnt.Add(IntToStr(Q));
            gGrpMerged.Add('1');   { по умолчанию группы объединяются }
            J := 0;
            While J <= Q - 1 Do
            Begin
                gRawGrp.Add(IntToStr(G));
                If J = 0 Then gRawHead.Add('1') Else gRawHead.Add('0');
                Inc(J);
            End;
            Inc(I, Q);
        End
        Else
        Begin
            gRawGrp.Add('-1');
            gRawHead.Add('0');
            Inc(I);
        End;
    End;
End;

{ Применить сохранённые разобранные группы (NoMerge=) к свежим группам }
Procedure ApplyNoMerge(Dummy : Integer);
Var G, S : Integer;
Begin
    If Not Assigned(gNoMergeD) Then Exit;
    If gNoMergeD.Count = 0 Then Exit;
    If Not Assigned(gGrpStart) Then Exit;
    G := 0;
    While G <= gGrpStart.Count - 1 Do
    Begin
        S := StrToIntDef(gGrpStart.Strings[G], -1);
        If (S >= 0) And (S <= gDesignators.Count - 1) Then
            If gNoMergeD.IndexOf(JoinRange(gDesignators.Strings[S],
                    StrToIntDef(gGrpCnt.Strings[G], 1))) >= 0 Then
                gGrpMerged.Strings[G] := '0';
        Inc(G);
    End;
End;

{ Строка просмотра пропущена (исключена из вывода) }
{ Однократное создание ВСЕХ глобальных списков (идемпотентно).
  Прогон 5: обращение к .Count у ещё не созданного объекта даёт в Altium
  'Undeclared identifier: Count' - поэтому каждый обработчик формы
  вызывает InitLists первым делом (обход пользователя из rev.b9df082:
  'If Not Assigned(...) Then Exit', теперь системно). }
Procedure InitLists(Dummy : Integer);
Begin
    If Not Assigned(gBuiltin) Then gBuiltin := CreateObject(TStringList);
    If Not Assigned(gLang) Then gLang := CreateObject(TStringList);
    If Not Assigned(gDesignators) Then gDesignators := CreateObject(TStringList);
    If Not Assigned(gNames) Then gNames := CreateObject(TStringList);
    If Not Assigned(gGrpStart) Then gGrpStart := CreateObject(TStringList);
    If Not Assigned(gGrpCnt) Then gGrpCnt := CreateObject(TStringList);
    If Not Assigned(gGrpMerged) Then gGrpMerged := CreateObject(TStringList);
    If Not Assigned(gRawGrp) Then gRawGrp := CreateObject(TStringList);
    If Not Assigned(gRawHead) Then gRawHead := CreateObject(TStringList);
    If Not Assigned(gViewD) Then gViewD := CreateObject(TStringList);
    If Not Assigned(gViewN) Then gViewN := CreateObject(TStringList);
    If Not Assigned(gViewQ) Then gViewQ := CreateObject(TStringList);
    If Not Assigned(gViewKey) Then gViewKey := CreateObject(TStringList);
    If Not Assigned(gViewGrp) Then gViewGrp := CreateObject(TStringList);
    If Not Assigned(gViewRaw) Then gViewRaw := CreateObject(TStringList);
    If Not Assigned(gNoMergeD) Then gNoMergeD := CreateObject(TStringList);
    If Not Assigned(gOutSrc) Then gOutSrc := CreateObject(TStringList);
    If Not Assigned(gBlockX) Then gBlockX := CreateObject(TStringList);
    If Not Assigned(gBlockXRight) Then gBlockXRight := CreateObject(TStringList);
    If Not Assigned(gGridX) Then gGridX := CreateObject(TStringList);
    If Not Assigned(gGridY) Then gGridY := CreateObject(TStringList);
    If Not Assigned(gEditedD) Then gEditedD := CreateObject(TStringList);
    If Not Assigned(gEditedN) Then gEditedN := CreateObject(TStringList);
    If Not Assigned(gSkipD) Then gSkipD := CreateObject(TStringList);
    If Not Assigned(gGapD) Then gGapD := CreateObject(TStringList);
End;

Function IsSkippedRow(V : Integer) : Boolean;
Begin
    Result := False;
    If Not Assigned(gViewKey) Then Exit;
    If (V < 0) Or (V > gViewKey.Count - 1) Then Exit;
    If Not Assigned(gSkipD) Then Exit;
    Result := gSkipD.IndexOf(gViewKey.Strings[V]) >= 0;
End;

{ Перед строкой просмотра выводится пустая строка таблицы }
Function IsGapRow(V : Integer) : Boolean;
Begin
    Result := False;
    If Not Assigned(gViewKey) Then Exit;
    If (V < 0) Or (V > gViewKey.Count - 1) Then Exit;
    If Not Assigned(gGapD) Then Exit;
    Result := gGapD.IndexOf(gViewKey.Strings[V]) >= 0;
End;

Function CountSkipped(Dummy : Integer) : Integer;
Var V : Integer;
Begin
    Result := 0;
    If Not Assigned(gViewKey) Then Exit;
    V := 0;
    While V <= gViewKey.Count - 1 Do
    Begin
        If IsSkippedRow(V) Then Inc(Result);
        Inc(V);
    End;
End;

Function CountGaps(Dummy : Integer) : Integer;
Var V : Integer;
Begin
    Result := 0;
    If Not Assigned(gViewKey) Then Exit;
    V := 0;
    While V <= gViewKey.Count - 1 Do
    Begin
        If IsGapRow(V) Then Inc(Result);
        Inc(V);
    End;
End;

{ Статусная строка под сеткой (единая точка - вместо трёх хардкодов) }
Procedure UpdateStatusLine(Dummy : Integer);
Begin
    If Not Assigned(gViewD) Then Exit;
    gParam0 := IntToStr(gViewD.Count);
    gParam1 := IntToStr(gMergeCount);
    gParam2 := IntToStr(CountSkipped(0));
    gParam3 := IntToStr(CountGaps(0));
    LblStatus.Caption := GetLang('StatusText');
End;

{ Синхронизация флажков панели "Выбранная строка" со строкой V списка.
  Программная установка Checked обёрнута во флаг gSyncRowChecks: если среда
  вызывает OnClick при программном изменении Checked, обработчик выходит
  сразу - именно так слетали галочки в rev.3.2. }
Procedure SyncRowPanel(V : Integer);
Var G : Integer;
Begin
    gSyncRowChecks := True;
    Try
        If V < 0 Then
        Begin
            ChkRowMerge.Enabled := False;
            ChkRowMerge.Checked := False;
            ChkRowSkip.Enabled := False;
            ChkRowSkip.Checked := False;
            ChkRowGap.Enabled := False;
            ChkRowGap.Checked := False;
            Exit;
        End;
        If Not Assigned(gViewKey) Then Exit;
        If V > gViewKey.Count - 1 Then Exit;
        G := StrToIntDef(gViewGrp.Strings[V], -1);
        If G < 0 Then
        Begin
            ChkRowMerge.Enabled := False;
            ChkRowMerge.Checked := False;
        End
        Else
        Begin
            ChkRowMerge.Enabled := True;
            If Copy(gGrpMerged.Strings[G], 1, 1) = '1' Then ChkRowMerge.Checked := True
            Else ChkRowMerge.Checked := False;
        End;
        ChkRowSkip.Enabled := True;
        If IsSkippedRow(V) Then ChkRowSkip.Checked := True Else ChkRowSkip.Checked := False;
        ChkRowGap.Enabled := True;
        If IsGapRow(V) Then ChkRowGap.Checked := True Else ChkRowGap.Checked := False;
    Finally
        gSyncRowChecks := False;
    End;
End;

{ Переключение флажка "Объединить" строки V: инвертирует состояние группы
  и обновляет ячейку сетки. Состояние группы - единственный источник истины. }
Procedure ToggleMergeRow(V : Integer);
Var G : Integer;
Begin
    If Not Assigned(gViewGrp) Then Exit;
    If Not Assigned(gViewKey) Then Exit;
    If (V < 0) Or (V > gViewKey.Count - 1) Then Exit;
    G := StrToIntDef(gViewGrp.Strings[V], -1);
    If G < 0 Then Exit;
    If Copy(gGrpMerged.Strings[G], 1, 1) = '1' Then
        gGrpMerged.Strings[G] := '0'
    Else
        gGrpMerged.Strings[G] := '1';
    If Copy(gGrpMerged.Strings[G], 1, 1) = '1' Then
        Grid.Cells[GRID_COL_MERGE, V + 1] := CB_ON
    Else
        Grid.Cells[GRID_COL_MERGE, V + 1] := CB_OFF;
End;

{ Переключение флажка "Пропустить позицию" строки V }
Procedure ToggleSkipRow(V : Integer);
Var I : Integer;
    Key : String;
Begin
    If Not Assigned(gViewKey) Then Exit;
    If (V < 0) Or (V > gViewKey.Count - 1) Then Exit;
    Key := gViewKey.Strings[V];
    If Key = '' Then Exit;
    If gSkipD.IndexOf(Key) < 0 Then
    Begin
        gSkipD.Add(Key);
        Grid.Cells[GRID_COL_SKIP, V + 1] := CB_ON;
    End
    Else
    Begin
        gSkipD.Delete(gSkipD.IndexOf(Key));
        Grid.Cells[GRID_COL_SKIP, V + 1] := CB_OFF;
    End;
End;

{ Переключение флажка "Пустая строка перед записью" строки V }
Procedure ToggleGapRow(V : Integer);
Var I : Integer;
    Key : String;
Begin
    If Not Assigned(gViewKey) Then Exit;
    If (V < 0) Or (V > gViewKey.Count - 1) Then Exit;
    Key := gViewKey.Strings[V];
    If Key = '' Then Exit;
    If gGapD.IndexOf(Key) < 0 Then
    Begin
        gGapD.Add(Key);
        Grid.Cells[GRID_COL_GAP, V + 1] := CB_ON;
    End
    Else
    Begin
        gGapD.Delete(gGapD.IndexOf(Key));
        Grid.Cells[GRID_COL_GAP, V + 1] := CB_OFF;
    End;
End;

{ Пересобирает строки просмотра по исходным записям, группам и флажкам
  и заполняет сетку окна. Маркер "Объединить": [v] - группа объединена,
  [  ] - группа разобрана (флажок доступен), пусто - группа невозможна. }
Procedure RebuildView(Dummy : Integer);
Var I, V, G, Q, NStart, NNum : Integer;
    Des, Pfx : String;
Begin
    If Not Assigned(gDesignators) Then Exit;
    gViewD   := CreateObject(TStringList);
    gViewN   := CreateObject(TStringList);
    gViewQ   := CreateObject(TStringList);
    gViewKey := CreateObject(TStringList);
    gViewGrp := CreateObject(TStringList);
    gViewRaw := CreateObject(TStringList);
    gMergeCount := 0;
    I := gFirstRecord - 1;
    If I < 0 Then I := 0;
    While I <= gDesignators.Count - 1 Do
    Begin
        G := StrToIntDef(gRawGrp.Strings[I], -1);
        If (gDoMerge) And (G >= 0) And
           (Copy(gRawHead.Strings[I], 1, 1) = '1') And
           (Copy(gGrpMerged.Strings[G], 1, 1) = '1') Then
        Begin
            NStart := StrToIntDef(gGrpStart.Strings[G], I);
            Q := StrToIntDef(gGrpCnt.Strings[G], 1);
            Des := JoinRange(gDesignators.Strings[NStart], Q);
            gViewD.Add(Des);
            gViewN.Add(gNames.Strings[NStart]);
            gViewQ.Add(IntToStr(Q));
            gViewKey.Add(Des);
            gViewGrp.Add(IntToStr(G));
            gViewRaw.Add(IntToStr(NStart));
            Inc(gMergeCount);
            Inc(I, Q);
        End
        Else
        Begin
            gViewD.Add(gDesignators.Strings[I]);
            gViewN.Add(gNames.Strings[I]);
            gViewQ.Add('1');
            gViewKey.Add(gDesignators.Strings[I]);
            gViewGrp.Add(IntToStr(G));
            gViewRaw.Add(IntToStr(I));
            Inc(I);
        End;
    End;

    If gViewD.Count + 1 < 2 Then Grid.RowCount := 2
    Else Grid.RowCount := gViewD.Count + 1;
    { заголовки столбцов - из локализации (в .dfm их нет, и не нужно) }
    Grid.Cells[GRID_COL_NO, 0] := GetLang('GridColNo');
    Grid.Cells[GRID_COL_DES, 0] := GetLang('GridColDes');
    Grid.Cells[GRID_COL_NAME, 0] := GetLang('GridColName');
    Grid.Cells[GRID_COL_QTY, 0] := GetLang('GridColQty');
    Grid.Cells[GRID_COL_PRIM, 0] := GetLang('GridColPrim');
    Grid.Cells[GRID_COL_MERGE, 0] := GetLang('GridColMerge');
    Grid.Cells[GRID_COL_SKIP, 0] := GetLang('GridColSkip');
    Grid.Cells[GRID_COL_GAP, 0] := GetLang('GridColGap');
    V := 0;
    While V <= gViewD.Count - 1 Do
    Begin
        Grid.Cells[GRID_COL_NO, V + 1] := IntToStr(V + 1);
        Grid.Cells[GRID_COL_DES, V + 1] := gViewD.Strings[V];
        Grid.Cells[GRID_COL_NAME, V + 1] := gViewN.Strings[V];
        Grid.Cells[GRID_COL_QTY, V + 1] := gViewQ.Strings[V];
        Grid.Cells[GRID_COL_PRIM, V + 1] := '';
        G := StrToIntDef(gViewGrp.Strings[V], -1);
        If (G >= 0) And (Copy(gGrpMerged.Strings[G], 1, 1) = '1') Then
            Grid.Cells[GRID_COL_MERGE, V + 1] := CB_ON
        Else If G >= 0 Then
            Grid.Cells[GRID_COL_MERGE, V + 1] := CB_OFF
        Else
            Grid.Cells[GRID_COL_MERGE, V + 1] := '';
        If IsSkippedRow(V) Then Grid.Cells[GRID_COL_SKIP, V + 1] := CB_ON
        Else Grid.Cells[GRID_COL_SKIP, V + 1] := CB_OFF;
        If IsGapRow(V) Then Grid.Cells[GRID_COL_GAP, V + 1] := CB_ON
        Else Grid.Cells[GRID_COL_GAP, V + 1] := CB_OFF;
        Inc(V);
    End;
    Grid.ColWidths[GRID_COL_NO] := 26;
    Grid.ColWidths[GRID_COL_DES] := 92;
    Grid.ColWidths[GRID_COL_NAME] := 178;
    Grid.ColWidths[GRID_COL_QTY] := 30;
    Grid.ColWidths[GRID_COL_PRIM] := 34;
    Grid.ColWidths[GRID_COL_MERGE] := 54;
    Grid.ColWidths[GRID_COL_SKIP] := 54;
    Grid.ColWidths[GRID_COL_GAP] := 58;
    
    UpdateStatusLine(0);
End;

{ Заполнение окна текущим состоянием (перед ShowModal) }
{ ЗДЕСЬ МЫ ПРОГРАММНО ЗАДАЕМ ВСЕ ТЕКСТЫ ИНТЕРФЕЙСА ИЗ LANG.INI }
Procedure FillDialogFromState(Dummy : Integer);
Begin
    Grid.ColCount := GRID_COLS;
    Grid.FixedCols := 0;
    SpecDialog.Caption := GetLang('Title');
    gSelRow := -1;
    gSyncRowChecks := False;
    
    { === ПОЛНАЯ ЛОКАЛИЗАЦИЯ ИНТЕРФЕЙСА === }
    
    { Заголовки групп (Group Boxes) }
    GrpFont.Caption := ' ' + GetLang('FontLabel') + ' ';
    GrpTasks.Caption := ' ' + GetLang('TasksLabel') + ' ';
    GrpRow.Caption := ' ' + GetLang('RowLabel') + ' ';
    GrpCont.Caption := ' ' + GetLang('ContLabel') + ' ';
    
    { Лейблы внутри групп }
    LblFontName.Caption := GetLang('FontLabel');
    LblFontSize.Caption := GetLang('SizeLabel');
    LblFirst.Caption := GetLang('FirstRecLabel');
    LblTemplate.Caption := GetLang('TemplateLabel');
    
    { Чекбоксы }
    ChkMerge.Caption := GetLang('MergeCheckbox');
    ChkPreview.Caption := GetLang('PreviewCheckbox');
    ChkSaveSettings.Caption := GetLang('SaveCheckbox');
    ChkRowMerge.Caption := GetLang('RowMergeLabel');
    ChkRowSkip.Caption := GetLang('RowSkipLabel');
    ChkRowGap.Caption := GetLang('RowGapLabel');
    
    { Кнопки }
    BtnOk.Caption := GetLang('BtnOk');
    BtnCancel.Caption := GetLang('BtnCancel');
    
    { Поля ввода }
    EdFontName.Text := gFontName;
    EdFontSize.Text := IntToStr(gFontSize);
    EdFirstRecord.Text := IntToStr(gFirstRecord);
    EdTemplate.Text := gNameTemplate;
    
    { Состояние чекбоксов. Прогон 5: программное изменение Checked в Altium
      вызывает OnClick (ChkRowMerge: в DFM Checked=True, здесь False ->
      OnClick -> UpdateStatusLine до RebuildView -> gViewD.Count по nil ->
      'Undeclared identifier: Count'). Весь блок под гвардией. }
    gSyncRowChecks := True;
    Try
        ChkMerge.Checked := gDoMerge;
        ChkPreview.Checked := gUsePreview;
        ChkSaveSettings.Checked := gSaveSettings;
        ChkRowMerge.Checked := False;
        ChkRowSkip.Checked := False;
        ChkRowGap.Checked := False;
    Finally
        gSyncRowChecks := False;
    End;
    
    RebuildView(0);
End;

{------------------------------------------------------------------------------}
{ Настройки текущей схемы (файл в каталоге проекта)                            }
{------------------------------------------------------------------------------}

{ Полный путь файла настроек: каталог проекта (или каталог .SchDoc),
  имя "<ИмяЛиста>.SpecForEskd.ini" }
Function SettingsFilePath(Dummy : Integer) : String;
Var Dir, DocPath : String;
    OK : Boolean;
    Proj : Variant;
Begin
    Result := '';
    DocPath := gDoc.DocumentName;
    Dir := DirOfPath(DocPath);
    OK := False;
    Try
        { GetWorkspace.DM_FocusedProject - рабочий шаблон SchParameters.pas
          (Altium-Designer-addons); доступ через Variant, чтобы ошибка была
          времени выполнения и перехватывалась, а не ломала компиляцию }
        Proj := GetWorkspace.DM_FocusedProject;
        Dir := DirOfPath(Proj.DM_ProjectFullPath);
        OK := True;
    Except
        OK := False;
    End;
    If (Not OK) Or (Dir = '') Then Dir := DirOfPath(DocPath);
    If Dir = '' Then Exit;
    If BaseNameOfPath(DocPath) = '' Then Exit;
    Result := Dir + BaseNameOfPath(DocPath) + '.SpecForEskd.ini';
End;

{ Загрузка настроек: шрифт, флажки, пропущенные позиции, пустые строки.
  Нет файла или не читается - значения по умолчанию. }
Procedure LoadSettings(Dummy : Integer);
Var List : TStringList;
    I, P : Integer;
    S, Key, Val : String;
Begin
    gFontName := FONT_NAME;
    gFontSize := FONT_SIZE;
    gDoMerge := True;
    gUsePreview := True;
    gSaveSettings := True;
    gFirstRecord := 1;
    gNameTemplate := '';
    gStampHMM := STAMP_H_MM;
    If Not Assigned(gNoMergeD) Then gNoMergeD := CreateObject(TStringList);
    gSettingsFile := SettingsFilePath(0);
    If gSettingsFile = '' Then Exit;
    { Прогон 4: EFOpenError от LoadFromFile показывает диалог Altium даже
      внутри Try/Except, поэтому к отсутствующему файлу не обращаемся
      (FileExists - рабочий шаблон скриптов для Altium). }
    If Not FileExists(gSettingsFile) Then Exit;
    List := CreateObject(TStringList);
    Try
        List.LoadFromFile(gSettingsFile);
    Except
        Exit;   { не читается - настройки по умолчанию }
    End;
    I := 0;
    While I <= List.Count - 1 Do
    Begin
        S := Trim(List.Strings[I]);
        P := Pos('=', S);
        If P > 1 Then
        Begin
            Key := Trim(Copy(S, 1, P - 1));
            Val := Trim(Copy(S, P + 1, Length(S) - P));
            If Key = 'FontName' Then
                gFontName := Val
            Else If Key = 'FontSize' Then
            Begin
                gFontSize := StrToIntDef(Val, gFontSize);
                If gFontSize <= 0 Then gFontSize := FONT_SIZE;
            End
            Else If Key = 'Merge' Then
            Begin
                If Val = '1' Then gDoMerge := True Else gDoMerge := False;
            End
            Else If Key = 'Preview' Then
            Begin
                If Val = '1' Then gUsePreview := True Else gUsePreview := False;
            End
            Else If Key = 'Save' Then
            Begin
                If Val = '1' Then gSaveSettings := True Else gSaveSettings := False;
            End
            Else If Key = 'FirstRecord' Then
                gFirstRecord := StrToIntDef(Val, 1)
            Else If Key = 'Template' Then
                gNameTemplate := Val
            Else If Key = 'Gap' Then
            Begin
                If Val <> '' Then gGapD.Add(Val);
            End
            Else If Key = 'Skip' Then
            Begin
                If Val <> '' Then gSkipD.Add(Val);
            End
            Else If Key = 'NoMerge' Then
            Begin
                If Val <> '' Then gNoMergeD.Add(Val);
            End
            Else If Key = 'StampHMM' Then
            Begin
                gStampHMM := StrToIntDef(Val, STAMP_H_MM);
                If (gStampHMM < 10) Or (gStampHMM > 275) Then gStampHMM := STAMP_H_MM;
            End;
        End;
        Inc(I);
    End;
    { прогон 6: низ блока над штампом - по фактической высоте штампа (ini) }
    gY0 := MM2Coord(FRAME_BOTTOM_MM + gStampHMM + STAMP_GAP_MM);
    If gFirstRecord < 1 Then gFirstRecord := 1;
End;

{ Сохранение настроек текущей схемы }
Procedure SaveSettings(Dummy : Integer);
Var List : TStringList;
    V, G, SI : Integer;
Begin
    If (Not gSaveSettings) Or (gSettingsFile = '') Then Exit;
    If Not Assigned(gSkipD) Then Exit;
    If Not Assigned(gGapD) Then Exit;
    If Not Assigned(gNoMergeD) Then Exit;
    List := CreateObject(TStringList);
    List.Add('SpecForEskd settings of this sheet');
    List.Add('FontName=' + gFontName);
    List.Add('FontSize=' + IntToStr(gFontSize));
    List.Add('StampHMM=' + IntToStr(gStampHMM));
    If gDoMerge Then List.Add('Merge=1') Else List.Add('Merge=0');
    If gUsePreview Then List.Add('Preview=1') Else List.Add('Preview=0');
    List.Add('Save=1');
    List.Add('FirstRecord=' + IntToStr(gFirstRecord));
    List.Add('Template=' + gNameTemplate);
    V := 0;
    While V <= gGapD.Count - 1 Do
    Begin
        List.Add('Gap=' + gGapD.Strings[V]);
        Inc(V);
    End;
    V := 0;
    While V <= gSkipD.Count - 1 Do
    Begin
        List.Add('Skip=' + gSkipD.Strings[V]);
        Inc(V);
    End;
    { разобранные группы: после перезапуска объединение останется выключенным }
    If Assigned(gGrpStart) Then
    Begin
        G := 0;
        While G <= gGrpStart.Count - 1 Do
        Begin
            If Copy(gGrpMerged.Strings[G], 1, 1) = '0' Then
            Begin
                SI := StrToIntDef(gGrpStart.Strings[G], 0);
                List.Add('NoMerge=' + JoinRange(gDesignators.Strings[SI],
                          StrToIntDef(gGrpCnt.Strings[G], 1)));
            End;
            Inc(G);
        End;
    End;
    Try
        List.SaveToFile(gSettingsFile);
    Except
        gParam0 := gSettingsFile;
        ShowLangError('SaveSettingsError');
    End;
End;

{------------------------------------------------------------------------------}
{ Размещение по листу                                                          }
{------------------------------------------------------------------------------}

{ Поток вывода: строки просмотра без пропущенных; перед строками с флажком
  "Пустая строка" - маркер '-' (пустая строка таблицы на листе) }
Procedure BuildOutputStream(Dummy : Integer);
Var V : Integer;
Begin
    gOutSrc := CreateObject(TStringList);
    If Not Assigned(gViewD) Then Exit;
    V := 0;
    While V <= gViewD.Count - 1 Do
    Begin
        If Not IsSkippedRow(V) Then
        Begin
            If IsGapRow(V) Then gOutSrc.Add('-');
            gOutSrc.Add(IntToStr(V));
        End;
        Inc(V);
    End;
    gOutRows := gOutSrc.Count;
End;

{ Добавить вертикальные координаты сетки одного блока }
Procedure AddGridX(X : Integer);
Begin
    gGridX.Add(IntToStr(X));
    gGridX.Add(IntToStr(X + gColPozo));
    gGridX.Add(IntToStr(X + gColPozo + gColName));
    gGridX.Add(IntToStr(X + gColPozo + gColName + gColQty));
    gGridX.Add(IntToStr(X + gW));
End;

{ Добавить горизонтальные координаты строк от низа блока до верха рамки }
Procedure AddGridY(YBottom : Integer);
Var K, Y, FrameTopY : Integer;
Begin
    FrameTopY := MM2Coord(gSheetHMM - SHEET_MARGIN_MM);
    K := 0;
    Y := YBottom;
    While Y <= FrameTopY Do
    Begin
        gGridY.Add(IntToStr(Y));
        K := K + 1;
        Y := YBottom + K * gRH;
    End;
End;

{ Есть ли координата V в списке (с допуском gEps) }
Function FindCoord(List : TStringList; V : Integer) : Boolean;
Var I, W : Integer;
Begin
    Result := False;
    If List = Nil Then Exit;
    I := 0;
    While I <= List.Count - 1 Do
    Begin
        W := StrToIntDef(List.Strings[I], -1);
        If Abs(W - V) <= gEps Then
        Begin
            Result := True;
            Break;
        End;
        Inc(I);
    End;
End;

{ Расчёт размещения. Колонки-блоки строятся СЛЕВА НАПРАВО:
  блоки, целиком помещающиеся левее штампа, стоят от левой рамки и от самой
  нижней линии рамки листа; блоки над штампом стоят от правой рамки (как
  прежде) с низом на высоте Y_BOTTOM_MM. Записи заполняют левые блоки
  первыми. }
{ Расчёт размещения. Левые блоки стоят ВПЛОТНУЮ СЛЕВА от основной надписи
  (штампа): первый блок прижат к штампу - его правый край проходит через
  нижний ЛЕВЫЙ угол штампа (185 мм от правой рамки, 5 мм от низа), каждый
  следующий блок - левее; низ левых блоков - нижняя линия рамки листа,
  заполнение снизу вверх. ПОСЛЕДНИЙ перенос ставится РОВНО НАД штампом
  (левый край блока = левый край штампа) во всю высоту страницы (низ - 62 мм).
  Записи заполняют левые блоки первыми, затем блок над штампом. }
Procedure ComputeLayout(Dummy : Integer);
Var AvailTopMM, RowH10, StampLeftMM, FrameRightX, StampLeftX : Integer;
    Remaining, B, Cap, Take, LastB, K, BX : Integer;
Begin
    ReadSheetSize(0);
    If (gSheetWMM <= 0) Or (gSheetHMM <= 0) Then
    Begin
        gSheetWMM := FALLBACK_W_MM;
        gSheetHMM := FALLBACK_H_MM;
    End;
    RowH10 := Round(ROW_HEIGHT_MM * 10);
    AvailTopMM := gSheetHMM - SHEET_MARGIN_MM;
    StampLeftMM := gSheetWMM - SHEET_MARGIN_MM - STAMP_W_MM;
    FrameRightX := MM2Coord(gSheetWMM - SHEET_MARGIN_MM);
    StampLeftX  := MM2Coord(StampLeftMM);

    gLeftMax := (StampLeftMM - FRAME_LEFT_MM) Div Round(TABLE_WIDTH_MM);
    If gLeftMax < 0 Then gLeftMax := 0;
    gRowsLeft := ((AvailTopMM - FRAME_BOTTOM_MM) * 10 Div RowH10) - 1;
    If gRowsLeft < 1 Then gRowsLeft := 1;
    gRowsAbove := ((AvailTopMM - FRAME_BOTTOM_MM - gStampHMM - STAMP_GAP_MM) * 10 Div RowH10) - 1;
    If gRowsAbove < 1 Then gRowsAbove := 1;
    gAboveMax := 1;   { над штампом - один блок во всю высоту страницы }
    gMaxBlockH := (gRowsLeft + 1) * gRH;

    Remaining := gOutRows;
    If Remaining < 0 Then Remaining := 0;
    gColumns := 0;
    gLeftBlocks := 0;
    LastB := 0;
    If Remaining = 0 Then
        { режим удаления прежней таблицы: зона по всем возможным блокам }
        gColumns := MinI(gLeftMax + gAboveMax, MAX_COLUMNS)
    Else
    Begin
        { прогон 6 (ГОСТ): ПЕРВЫЙ блок - СРАЗУ НАД ШТАМПОМ (низ блока - верх
          основной надписи); продолжение - слева от штампа, блоки от нижней
          рамки листа вверх, вплотную справа налево }
        Take := MinI(Remaining, gRowsAbove);
        If Take > 0 Then
        Begin
            Remaining := Remaining - Take;
            LastB := 1;
        End;
        B := 2;
        While (Remaining > 0) And (B - 1 <= gLeftMax) And (B <= MAX_COLUMNS) Do
        Begin
            Take := MinI(Remaining, gRowsLeft);
            If Take <= 0 Then Break;
            Remaining := Remaining - Take;
            gLeftBlocks := B - 1;
            LastB := B;
            Inc(B);
        End;
        gColumns := LastB;
        If gColumns = 0 Then gColumns := 1;
    End;
    gDeficit := Remaining;

    { зона удаления: вся ширина рамки (старые версии ставили колонки иначе) }
    gX0Rem := MM2Coord(FRAME_LEFT_MM);
    gWAllRem := FrameRightX - gX0Rem;

    { координатные списки сетки для безопасного удаления прежней таблицы:
      НОВЫЕ позиции (вплотную к штампу + блок над штампом) и позиции ПРЕЖНИХ
      версий (от левой рамки и от правой рамки) }
    gBlockX := CreateObject(TStringList);
    gBlockXRight := CreateObject(TStringList);
    gGridX := CreateObject(TStringList);
    K := 1;
    While K <= MAX_COLUMNS Do
    Begin
        { новое: левые блоки вплотную к штампу, справа налево }
        BX := StampLeftX - K * gW;
        gBlockX.Add(IntToStr(BX));
        AddGridX(BX);
        { прежние версии: левые блоки от левой рамки }
        BX := MM2Coord(FRAME_LEFT_MM) + (K - 1) * gW;
        gBlockX.Add(IntToStr(BX));
        AddGridX(BX);
        If K = 1 Then
        Begin
            { новое: блок над штампом - ровно над основной надписью }
            gBlockXRight.Add(IntToStr(StampLeftX));
            AddGridX(StampLeftX);
        End;
        { прежние версии: блоки над штампом от правой рамки }
        BX := FrameRightX - K * gW;
        gBlockXRight.Add(IntToStr(BX));
        AddGridX(BX);
        Inc(K);
    End;
    gGridY := CreateObject(TStringList);
    AddGridY(gY0Left);                       { левые блоки: низ у нижней рамки }
    AddGridY(gY0);                           { блок над штампом: 62 мм }
    AddGridY(MM2Coord(Y_BOTTOM_OLD_MM));     { прежние версии: 72 мм }
End;

{ Сводка размещения до отрисовки (предпросмотр) + подтверждение }
Procedure ShowPlacementSummary(Dummy : Integer);
Var S : String;
Begin
    If Not Assigned(gViewD) Then Exit;
    gParam0 := IntToStr(gOutRows);
    gParam1 := IntToStr(gViewD.Count);
    gParam2 := IntToStr(gMergeCount);
    S := GetLang('SumRows');
    gParam0 := IntToStr(gSheetWMM);
    gParam1 := IntToStr(gSheetHMM);
    S := S + #13#10 + GetLang('SumSheet');
    gParam0 := IntToStr(gColumns - gLeftBlocks);
    gParam1 := IntToStr(gRowsAbove);
    S := S + #13#10 + GetLang('SumAbove');
    gParam0 := IntToStr(gLeftBlocks);
    gParam1 := IntToStr(gRowsLeft);
    S := S + #13#10 + GetLang('SumLeft');
    gParam0 := IntToStr(gOutRows - gDeficit);
    S := S + #13#10 + GetLang('SumFit');
    gParam0 := gFontName;
    gParam1 := IntToStr(gFontSize);
    S := S + #13#10 + GetLang('SumFont');
    gParam0 := gSettingsFile;
    S := S + #13#10 + GetLang('SumSaved');
    If gDeficit > 0 Then
    Begin
        gParam0 := IntToStr(gDeficit);
        S := S + #13#10 + GetLang('DeficitWarning');
    End;
    ShowInfo(S);
    If Not ConfirmLang('ConfirmBuild') Then gCancelled := True;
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

{ Верх прежней таблицы: по вертикальным линиям сетки, идущим от координаты
  строки сетки вверх (низ блока - 5 мм или 72 мм) }
Function FindOldTableTop(Dummy : Integer) : Integer;
Var Iter : ISch_Iterator;
    Ln   : ISch_Line;
    X1, Y1, X2, Y2, T, MinY, Len : Integer;
Begin
    Result := 0;
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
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
               (X1 >= gX0Rem - gEps) And (X1 <= gX0Rem + gWAllRem + gEps) Then
            Begin
                MinY := MinI(Y1, Y2);
                Len := MaxI(Y1, Y2) - MinY;
                { длина линии блока кратна высоте строки 7,5 мм и не больше
                  gMaxBlockH - линии рамки (во всю высоту листа) и штампа
                  (55 мм = 7,33 строки) под это правило не подпадают }
                If FindCoord(gGridY, MinY) And (Len >= gRH Div 2) And
                   (Len <= gMaxBlockH + gEps) And
                   (Abs((Len Div gRH) * gRH - Len) <= gEps) Then
                Begin
                    T := MaxI(Y1, Y2);
                    If T > Result Then Result := T;
                End;
            End;
            Ln := Iter.NextSchObject;
        End;
    Finally
        gDoc.SchIterator_Destroy(Iter);
    End;
End;

{ Удаление линий сетки прежней таблицы: вертикальные - по координатам граф,
  горизонтальные - полная ширина колонки на координате строки }
Procedure RemoveOldLines(Dummy : Integer; TopY : Integer);
Var Iter  : ISch_Iterator;
    Obj, ToDel : ISch_GraphicalObject;
    Ln    : ISch_Line;
    X1, Y1, X2, Y2, MinY, Len : Integer;
Begin
    If TopY <= 0 Then Exit;
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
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
            ToDel := Nil;
            If Abs(X1 - X2) <= gEps Then
            Begin
                { вертикальная линия графы; кратность высоте строки и предел
                  длины отсекают рамку листа и границы штампа }
                MinY := MinI(Y1, Y2);
                Len := MaxI(Y1, Y2) - MinY;
                If (X1 >= gX0Rem - gEps) And (X1 <= gX0Rem + gWAllRem + gEps) And
                   FindCoord(gGridX, X1) And FindCoord(gGridY, MinY) And
                   (MaxI(Y1, Y2) <= TopY + gEps) And
                   (Len <= gMaxBlockH + gEps) And
                   (Abs((Len Div gRH) * gRH - Len) <= gEps) Then
                    ToDel := Obj;
            End
            Else If Abs(Y1 - Y2) <= gEps Then
            Begin
                { горизонтальная линия строки: полная ширина блока }
                If FindCoord(gGridY, Y1) And
                   (Y1 >= gY0Left - gEps) And (Y1 <= TopY + gEps) And
                   (FindCoord(gBlockX, MinI(X1, X2)) Or
                    FindCoord(gBlockXRight, MinI(X1, X2))) And
                   (Abs(MaxI(X1, X2) - MinI(X1, X2) - gW) <= gEps) Then
                    ToDel := Obj;
            End;
            If ToDel <> Nil Then
            Begin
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

{ Удаление текстов внутри прямоугольников блоков прежней таблицы.
  Левые блоки - от нижней рамки, правые (над штампом) - от 72 мм. }
Procedure RemoveOldLabels(Dummy : Integer; TopY : Integer);
Var Iter  : ISch_Iterator;
    Obj, ToDel : ISch_GraphicalObject;
    X, Y, I, K, BX, TX : Integer;
    TextX : TStringList;
    HitX, HitY : Boolean;
Begin
    If TopY <= 0 Then Exit;
    { точные X позиций текстов граф: центр "Поз.", левый край "Наименования",
      центры "Кол." и "Примечание" для каждого возможного блока }
    TextX := CreateObject(TStringList);
    I := 0;
    While I <= gBlockX.Count - 1 Do
    Begin
        BX := StrToIntDef(gBlockX.Strings[I], 0);
        TextX.Add(IntToStr(BX + gColPozo Div 2));
        TextX.Add(IntToStr(BX + gColPozo + gIndent));
        TextX.Add(IntToStr(BX + gColPozo + gColName + gColQty Div 2));
        TextX.Add(IntToStr(BX + gColPozo + gColName + gColQty + gColPrim Div 2));
        Inc(I);
    End;
    I := 0;
    While I <= gBlockXRight.Count - 1 Do
    Begin
        BX := StrToIntDef(gBlockXRight.Strings[I], 0);
        TextX.Add(IntToStr(BX + gColPozo Div 2));
        TextX.Add(IntToStr(BX + gColPozo + gIndent));
        TextX.Add(IntToStr(BX + gColPozo + gColName + gColQty Div 2));
        TextX.Add(IntToStr(BX + gColPozo + gColName + gColQty + gColPrim Div 2));
        Inc(I);
    End;
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
    Iter.AddFilter_ObjectSet(MkSet(eLabel));
    Try
        Obj := Iter.FirstSchObject;
        While Obj <> Nil Do
        Begin
            X := Obj.Location.X;
            Y := Obj.Location.Y;
            HitX := False;
            K := 0;
            While K <= TextX.Count - 1 Do
            Begin
                TX := StrToIntDef(TextX.Strings[K], -1000000);
                If Abs(X - TX) <= gEps Then
                Begin
                    HitX := True;
                    Break;
                End;
                Inc(K);
            End;
            { Y текста ячейки = линия сетки + половина строки }
            HitY := FindCoord(gGridY, Y - gRH Div 2);
            If HitX And HitY And (Y >= gY0Left - gEps) And (Y <= TopY + gEps) Then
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

{ Последняя исходная запись (0-базная) строки просмотра V }
Function ViewRawLast(V : Integer) : Integer;
Var RI, G, NStart, Q : Integer;
Begin
    RI := StrToIntDef(gViewRaw.Strings[V], -1);
    Result := RI;
    If RI < 0 Then Exit;
    G := StrToIntDef(gRawGrp.Strings[RI], -1);
    If G >= 0 Then
    Begin
        NStart := StrToIntDef(gGrpStart.Strings[G], RI);
        Q := StrToIntDef(gGrpCnt.Strings[G], 1);
        If NStart + Q - 1 > Result Then Result := NStart + Q - 1;
    End;
End;

{ Отрисовка таблицы блоками (прогон 6, порядок по ГОСТ): ПЕРВЫЙ блок - ровно
  над штампом (левый край блока = левый край штампа, низ блока - верх основной
  надписи + зазор). Продолжение - вплотную слева от штампа: каждый следующий
  блок левее, низ - нижняя линия рамки листа (блок растёт снизу вверх).
  Записи заполняют блок над штампом первыми, затем левые блоки; сверху вниз
  внутри каждого блока; строка заголовков - верхняя В КАЖДОМ блоке. }
Procedure DrawTable(Dummy : Integer);
Var I, R, B, V, ColX0, BlkY0, TopY, HeaderCY, RowCY, ColX, Cap, RowsThis : Integer;
    StampLeftX : Integer;
    S : String;
Begin
    R := 0;
    gLastRawDrawn := gFirstRecord - 2;
    StampLeftX := MM2Coord(gSheetWMM - SHEET_MARGIN_MM - STAMP_W_MM);
    For B := 1 To gColumns Do
    Begin
        If B = 1 Then
        Begin
            { прогон 6: ПЕРВЫЙ блок - РОВНО НАД ШТАМПОМ: перечень элементов
              начинается сразу над основной надписью }
            ColX0 := StampLeftX;
            BlkY0 := gY0;
            Cap := gRowsAbove;
        End
        Else
        Begin
            { продолжение - слева от штампа, вплотную, справа налево;
              низ - нижняя линия рамки листа, блок растёт снизу вверх }
            ColX0 := StampLeftX - (B - 1) * gW;
            BlkY0 := gY0Left;
            Cap := gRowsLeft;
        End;
        { восстановлено из рабочей версии пользователя (прогон 6): в rev.3.3
          присваивания RowsThis/TopY были потеряны - рисовалась только
          полоска заголовка у нижней кромки листа, без строк данных }
        RowsThis := Cap;
        If R + RowsThis > gOutRows Then RowsThis := gOutRows - R;
        If RowsThis <= 0 Then Break;
        TopY := BlkY0 + (RowsThis + 1) * gRH;

        { горизонтальные линии: низ, границы строк, верх }
        For I := 0 To RowsThis + 1 Do
            AddTableLine(0, ColX0, BlkY0 + I * gRH, ColX0 + gW, BlkY0 + I * gRH);

        { вертикальные линии: границы граф }
        AddTableLine(0, ColX0, BlkY0, ColX0, TopY);
        ColX := ColX0 + gColPozo;
        AddTableLine(0, ColX, BlkY0, ColX, TopY);
        ColX := ColX0 + gColPozo + gColName;
        AddTableLine(0, ColX, BlkY0, ColX, TopY);
        ColX := ColX0 + gColPozo + gColName + gColQty;
        AddTableLine(0, ColX, BlkY0, ColX, TopY);
        AddTableLine(0, ColX0 + gW, BlkY0, ColX0 + gW, TopY);

        { строка заголовков - верхняя, в каждом блоке (продолжении таблицы) }
        HeaderCY := BlkY0 + RowsThis * gRH + gRH Div 2;
        { Используем локализованные заголовки столбцов }
        AddTableText(0, GetLang('TableHeaderPozo'), ColX0 + gColPozo Div 2, HeaderCY, True);
        AddTableText(0, GetLang('TableHeaderName'), ColX0 + gColPozo + gColName Div 2, HeaderCY, True);
        AddTableText(0, GetLang('TableHeaderQty'), ColX0 + gColPozo + gColName + gColQty Div 2, HeaderCY, True);
        AddTableText(0, GetLang('TableHeaderPrim'), ColX0 + gColPozo + gColName + gColQty + gColPrim Div 2, HeaderCY, True);

        { записи и пустые строки: сверху вниз под строкой заголовков }
        For I := 0 To RowsThis - 1 Do
        Begin
            RowCY := BlkY0 + (RowsThis - I) * gRH - gRH Div 2;
            S := gOutSrc.Strings[R + I];
            If S <> '-' Then
            Begin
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
{ Сохранение документа и правка наименований                                   }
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

{ Запись отредактированных названий в параметры компонентов }
Procedure ApplyEditedNames(Dummy : Integer);
Var Iter : ISch_Iterator;
    Comp : ISch_Component;
    Des  : String;
    Idx  : Integer;
Begin
    If Not Assigned(gEditedD) Then Exit;
    If gEditedD.Count = 0 Then Exit;
    Iter := gDoc.SchIterator_Create;
    If Iter = Nil Then Exit;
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

{ Пересбор списка: сбор + сортировка + группы + сетка окна
  (после смены шаблона наименований или номера первой записи) }
Procedure ReCollectAll(Dummy : Integer);
Begin
    SchServer.ProcessControl.PreProcess(gDoc, '');
    Try
        CollectElements(0);
    Finally
        SchServer.ProcessControl.PostProcess(gDoc, '');
    End;
    gTemplateUsed := gNameTemplate;
    SortElements(0);
    BuildGroups(0);
    ApplyNoMerge(0);
    RebuildView(0);
End;

{ Правки наименований из сетки окна: ячейки "Наименование", отличающиеся
  от собранного значения, применяются ко всем членам группы }
Procedure ReadNameEdits(Dummy : Integer);
Var V, RI, G, NStart, Q, J : Integer;
    CellN : String;
Begin
    gEditedD := CreateObject(TStringList);
    gEditedN := CreateObject(TStringList);
    V := 0;
    While V <= gViewD.Count - 1 Do
    Begin
        CellN := Trim(Grid.Cells[GRID_COL_NAME, V + 1]);
        If CellN <> gViewN.Strings[V] Then
        Begin
            RI := StrToIntDef(gViewRaw.Strings[V], -1);
            If RI >= 0 Then
            Begin
                G := StrToIntDef(gRawGrp.Strings[RI], -1);
                If G >= 0 Then
                Begin
                    NStart := StrToIntDef(gGrpStart.Strings[G], RI);
                    Q := StrToIntDef(gGrpCnt.Strings[G], 1);
                    J := NStart;
                    While J <= NStart + Q - 1 Do
                    Begin
                        gEditedD.Add(gDesignators.Strings[J]);
                        gEditedN.Add(CellN);
                        Inc(J);
                    End;
                End
                Else
                Begin
                    gEditedD.Add(gDesignators.Strings[RI]);
                    gEditedN.Add(CellN);
                End;
                gViewN.Strings[V] := CellN;
            End;
        End;
        Inc(V);
    End;
End;

{------------------------------------------------------------------------------}
{ Обработчики окна (окно описано в SpecForEskd.dfm)                            }
{------------------------------------------------------------------------------}

{ Выделение строки сетки: синхронизация флажков "Выбранная строка" }
Procedure TSpecDialog.GridSelectCell(Sender : TObject; ACol, ARow : Integer; Var CanSelect : Boolean);
Var V : Integer;
Begin
    InitLists(0);
    If ARow < Grid.FixedRows Then
    Begin
        gSelRow := -1;
        SyncRowPanel(-1);
        Exit;
    End;
    V := ARow - Grid.FixedRows;
    If Not Assigned(gViewKey) Then Exit;
    If V > gViewKey.Count - 1 Then Exit;
    gSelRow := V;
    SyncRowPanel(V);
End;

{ Флажок "Объединить эту группу": объединить или разобрать группу
  выделенной строки. 
  ИСПРАВЛЕНО: теперь корректно берет индекс группы из gViewGrp, 
  а не пытается парсить обозначение из gViewKey. }
Procedure TSpecDialog.ChkRowMergeClick(Sender : TObject);
Begin
    InitLists(0);
    If gSyncRowChecks Then Exit;
    ToggleMergeRow(gSelRow);
    SyncRowPanel(gSelRow);
    UpdateStatusLine(0);
End;

{ Флажок "Пропустить позицию": исключить выделенную строку из вывода }
Procedure TSpecDialog.ChkRowSkipClick(Sender : TObject);
Begin
    InitLists(0);
    If gSyncRowChecks Then Exit;
    ToggleSkipRow(gSelRow);
    SyncRowPanel(gSelRow);
    UpdateStatusLine(0);
End;

{ Флажок "Пустая строка перед записью": пропуск строки в таблице на листе }
Procedure TSpecDialog.ChkRowGapClick(Sender : TObject);
Begin
    InitLists(0);
    If gSyncRowChecks Then Exit;
    ToggleGapRow(gSelRow);
    SyncRowPanel(gSelRow);
    UpdateStatusLine(0);
End;

{ Клик по сетке: щелчок по ячейке-флажку (столбцы "Объединить", "Проп.",
  "Пусто") переключает флаг этой строки - флажки живут прямо в сетке. }
{ Прогон 6: прокрутка колеса над сеткой вызывала OnClick - флажки под
  курсором переключались сами. Переключение перенесено с OnClick на
  OnMouseUp: у прокрутки колеса нет нажатия кнопки, OnMouseUp при ней
  не возникает. }
Procedure TSpecDialog.GridMouseUpProc(Sender : TObject; Button : TMouseButton;
    Shift : TShiftState; X, Y : Integer);
Var ACol, ARow, V : Integer;
Begin
    InitLists(0);
    If gSyncRowChecks Then Exit;
    If Not Assigned(gViewKey) Then Exit;
    ACol := Grid.Col;
    ARow := Grid.Row;
    If ARow < Grid.FixedRows Then Exit;
    V := ARow - Grid.FixedRows;
    If (V < 0) Or (V > gViewKey.Count - 1) Then Exit;
    gSelRow := V;
    If ACol = GRID_COL_MERGE Then ToggleMergeRow(V)
    Else If ACol = GRID_COL_SKIP Then ToggleSkipRow(V)
    Else If ACol = GRID_COL_GAP Then ToggleGapRow(V)
    Else Exit;
    SyncRowPanel(V);
    UpdateStatusLine(0);
End;

{ Главный флажок объединения: пересобрать список }
Procedure TSpecDialog.ChkMergeClick(Sender : TObject);
Var SelV : Integer;
Begin
    InitLists(0);
    If gSyncRowChecks Then Exit;
    If Not Assigned(gDesignators) Then Exit;
    If Grid.Row >= Grid.FixedRows Then SelV := Grid.Row - Grid.FixedRows
    Else SelV := -1;
    gDoMerge := ChkMerge.Checked;
    RebuildView(0);
    If SelV > gViewD.Count - 1 Then SelV := gViewD.Count - 1;
    If SelV >= 0 Then Grid.Row := SelV + Grid.FixedRows;
End;

Procedure TSpecDialog.BtnCancelClick(Sender : TObject);
Begin
    ModalResult := mrCancel;
End;

{ Кнопка "Построить": проверка и чтение значений окна.
  При ошибке проверки окно остаётся открытым (ModalResult := mrNone). }
Procedure TSpecDialog.BtnOkClick(Sender : TObject);
Var F, FSz : Integer;
Begin
    FSz := StrToIntDef(Trim(EdFontSize.Text), 0);
    If FSz <= 0 Then
    Begin
        ShowLangError('ErrorFontSize');
        BtnOk.ModalResult := mrNone;
        Exit;
    End;
    If Trim(EdFontName.Text) = '' Then
    Begin
        ShowLangError('ErrorFontName');
        BtnOk.ModalResult := mrNone;
        Exit;
    End;
    F := StrToIntDef(Trim(EdFirstRecord.Text), 1);
    If (F < 1) Or (F > gDesignators.Count) Then
    Begin
        gParam0 := IntToStr(F); gParam1 := IntToStr(gDesignators.Count);
        ShowLangError('ErrorFirstRec');
        BtnOk.ModalResult := mrNone;
        Exit;
    End;
    gFontName  := Trim(EdFontName.Text);
    gFontSize  := FSz;
    gFirstRecord := F;
    gNameTemplate := Trim(EdTemplate.Text);
    gDoMerge   := ChkMerge.Checked;
    gUsePreview := ChkPreview.Checked;
    gSaveSettings := ChkSaveSettings.Checked;
    If gNameTemplate <> gTemplateUsed Then
    Begin
        { шаблон изменился: пересбор списка, правки ячеек сбрасываются }
        ReCollectAll(0);
        gEditedD := CreateObject(TStringList);
        gEditedN := CreateObject(TStringList);
    End
    Else
        ReadNameEdits(0);
    BtnOk.ModalResult := mrOk;
End;

{------------------------------------------------------------------------------}
{ ГЛАВНАЯ ПРОЦЕДУРА: построить перечень элементов                              }
{------------------------------------------------------------------------------}

Procedure GenerateElementList;
Var MR, Placed, NRaw, NextFirst : Integer;
Begin
    If SchServer = Nil Then Exit;
    gRemoved := 0;
    gCancelled := False;
    gTemplateUsed := '';
    gSettingsFile := '';
    gSyncRowChecks := False;
    gSelRow := -1;
    InitBuiltinLang(0);
    gDoc := SchServer.GetCurrentSchDocument;
    If gDoc = Nil Then
    Begin
        ShowLangError('ErrorNoDoc');
        Exit;
    End;
    If gDoc.ObjectID <> eSheet Then
    Begin
        ShowLangError('ErrorNotSch');
        Exit;
    End;
    { Lang.ini рядом с проектом/схемой необязателен: весь русский текст есть
      во встроенной локализации, ini только переопределяет отдельные строки }
    LoadLanguage(0);
    ComputeGeometry(0);
    InitLists(0);
    LoadSettings(0);


    { 1. Сбор компонентов

    { 1. Сбор компонентов с записью параметра SpecForEskd }
    SchServer.ProcessControl.PreProcess(gDoc, '');
    Try
        CollectElements(0);
    Finally
        SchServer.ProcessControl.PostProcess(gDoc, '');
    End;
    gTemplateUsed := gNameTemplate;

    NRaw := gDesignators.Count;
    If NRaw = 0 Then
    Begin
        ShowLangInfo('ErrorNoComps');
        Exit;
    End;
    If gFirstRecord > NRaw Then
    Begin
        gParam0 := IntToStr(gFirstRecord); gParam1 := IntToStr(NRaw);
        ShowLangError('ErrorFirstRec');
        Exit;
    End;

    { 2. Сортировка, группы, окно настроек }
    SortElements(0);
    BuildGroups(0);
    ApplyNoMerge(0);

    Try
        FillDialogFromState(0);
    Except
        ShowLangError('ErrorFormFill');
        Exit;
    End;

    Try
        MR := SpecDialog.ShowModal;
    Except
        ShowLangError('ErrorFormShow');
        Exit;
    End;

    If MR <> mrOk Then
    Begin
        gParam0 := PARAM_NAME;
        ShowLangInfo('InfoCancelled');
        Exit;
    End;

    { 3. Сохранение настроек и шрифт }
    If gSaveSettings Then SaveSettings(0);
    gFontID := SchServer.FontManager.GetFontID(gFontSize, 0, False, False, False, False, gFontName);

    { 4. Правки наименований из сетки - в параметры компонентов }
    If gEditedD.Count > 0 Then
    Begin
        SchServer.ProcessControl.PreProcess(gDoc, '');
        Try
            ApplyEditedNames(0);
        Finally
            SchServer.ProcessControl.PostProcess(gDoc, '');
        End;
        { синхронизировать собранные наименования с правками }
        NRaw := 0;
        While NRaw <= gEditedD.Count - 1 Do
        Begin
            If gDesignators.IndexOf(gEditedD.Strings[NRaw]) >= 0 Then
                gNames.Strings[gDesignators.IndexOf(gEditedD.Strings[NRaw])] := gEditedN.Strings[NRaw];
            Inc(NRaw);
        End;
        RebuildView(0);
    End;

    { 5. Поток вывода и расчёт размещения }
    BuildOutputStream(0);
    If gOutRows = 0 Then
    Begin
        ShowLangInfo('InfoAllSkipped');
        Exit;
    End;
    ComputeLayout(0);

    { 6. Предпросмотр: сводка размещения до отрисовки }
    If gUsePreview Then ShowPlacementSummary(0);

    If Not gCancelled Then
    Begin
        { 7. Удаление прежней таблицы и отрисовка новой }
        SchServer.ProcessControl.PreProcess(gDoc, '');
        Try
            If AUTO_DELETE_OLD Then RemoveOldTable(0);
            DrawTable(0);
        Finally
            SchServer.ProcessControl.PostProcess(gDoc, '');
        End;

        gDoc.GraphicallyInvalidate;
        SaveCurrentSheet(0);

        Placed := gOutRows - gDeficit;

        { 8. Предпросмотр-откат: оставить таблицу или удалить только что построенную }
        If gUsePreview Then
            If Not ConfirmLang('ConfirmKeep') Then
            Begin
                SchServer.ProcessControl.PreProcess(gDoc, '');
                Try
                    RemoveOldTable(0);
                Finally
                    SchServer.ProcessControl.PostProcess(gDoc, '');
                End;
                gDoc.GraphicallyInvalidate;
                SaveCurrentSheet(0);
                gParam0 := PARAM_NAME;
                ShowLangInfo('InfoRollback');
                Exit;
            End;

        gParam0 := IntToStr(Placed); gParam1 := IntToStr(gOutRows); gParam2 := IntToStr(gMergeCount);
        gParam3 := IntToStr(gLeftBlocks); gParam4 := IntToStr(gColumns - gLeftBlocks); gParam5 := gSettingsFile;
        ShowInfo(GetLang('InfoBuilt'));
        
        If gDeficit > 0 Then
        Begin
            NextFirst := gLastRawDrawn + 2;
            gParam0 := IntToStr(gDeficit); gParam1 := IntToStr(NextFirst);
            ShowLangInfo('InfoDeficit');
        End;
    End
    Else
    Begin
        gParam0 := PARAM_NAME;
        ShowLangInfo('InfoCancelSummary');
    End;
End;

{------------------------------------------------------------------------------}
{ Вспомогательная процедура: удалить только таблицу (без построения новой)     }
{------------------------------------------------------------------------------}

Procedure DeleteElementListTable;
Begin
    If SchServer = Nil Then Exit;
    InitBuiltinLang(0);
    gDoc := SchServer.GetCurrentSchDocument;
    If gDoc = Nil Then
    Begin
        ShowLangError('ErrorNoDoc');
        Exit;
    End;
    If gDoc.ObjectID <> eSheet Then
    Begin
        ShowLangError('ErrorNotSch');
        Exit;
    End;

    LoadLanguage(0);
    gRemoved := 0;
    ComputeGeometry(0);
    gOutRows := 0;      { режим удаления: зона по всем возможным блокам }
    ComputeLayout(0);   { строит координатные списки сетки }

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
        gParam0 := IntToStr(gRemoved);
        ShowLangInfo('DeleteSuccess');
    End
    Else
        ShowLangInfo('DeleteNotFound');
End;
