unit udbpflege;

{ Datenbankpflege: Tabellen ansehen, und nur nach Sicherung ändern.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

procedure DatenbankpflegeZeigen;

implementation

uses
  Classes, SysUtils, Math, Forms, Controls, StdCtrls, ExtCtrls, Grids, Graphics,
  Dialogs, LCLType, DateUtils, udatenbank, ubenutzer, ufenster, ufensterdaten;

type
  TSpalteInfo = record
    Name: string;
    Typ: string;
    NotNull: Boolean;
    Gesperrt: Boolean;
  end;

  TDbPflege = class(TForm)
  private
    FTabelle: string;
    FSpalten: array of TSpalteInfo;
    FZeilen: TStringList;
    FIds: array of Int64;
    FAend: TStringList;
    FSicht: array of Integer;
    FSortSpalte: Integer;
    FSortAuf: Boolean;
    FFuellen: Boolean;
    FBearbeiten: Boolean;
    EditSuche: TEdit;
    CheckBearbeiten: TCheckBox;
    GridTabellen: TStringGrid;
    GridDaten: TStringGrid;
    LabelStand: TLabel;
    ButtonSpeichern: TButton;
    procedure Erzeugen(Sender: TObject);
    procedure Zerstoeren(Sender: TObject);
    procedure Zeigen(Sender: TObject);
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure SucheGeaendert(Sender: TObject);
    procedure TabelleKlick(Sender: TObject);
    procedure KopfKlick(Sender: TObject; IsColumn: Boolean; Index: Integer);
    procedure BearbeitenKlick(Sender: TObject);
    procedure ZelleFertig(Sender: TObject);
    procedure ZelleFarbe(Sender: TObject; aCol, aRow: Integer; aState: TGridDrawState);
    procedure EditorWahl(Sender: TObject; aCol, aRow: Integer; var Editor: TWinControl);
    procedure SpeichernKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure TabellenLaden;
    procedure InhaltLaden(const Tabelle: string);
    procedure Gitter;
    function Feld(Index, Spalte: Integer): string;
    function Zelle(Index, Spalte: Integer): string;
    function AendLesen(const Schluessel: string; out Wert: string): Boolean;
    procedure AenderungSetzen(Index, Spalte: Integer; const Wert: string);
    function Sicherung(out Ziel, Fehler: string): Boolean;
    function Schmutzig: Boolean;
    procedure Verwerfen;
  end;

function QuoteName(const Name: string): string;
begin
  Result := '"' + StringReplace(Name, '"', '""', [rfReplaceAll]) + '"';
end;

function NameSicher(const Name: string): Boolean;
var
  i: Integer;
begin
  Result := Name <> '';
  for i := 1 to Length(Name) do
    if not (Name[i] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      Exit(False);
end;

function IstCent(const Name: string): Boolean;
begin
  Result := (Length(Name) >= 5) and
    (LowerCase(Copy(Name, Length(Name) - 4, 5)) = '_cent');
end;

function IstDatum(const Name, Typ: string): Boolean;
var
  N, T: string;
begin
  N := LowerCase(Name);
  T := UpperCase(Typ);
  Result := (Pos('DATE', T) > 0) or (Pos('TIME', T) > 0) or (N = 'erfasst') or
    (N = 'angelegt') or (N = 'geaendert') or
    ((Length(N) >= 6) and (Copy(N, Length(N) - 5, 6) = '_datum'));
end;

function ZahlOk(const Wert: string; Ganz: Boolean): Boolean;
var
  Normal: string;
  Ganzzahl: Int64;
  Komma: Extended;
  Format: TFormatSettings;
begin
  if Wert = '' then
    Exit(True);
  Normal := StringReplace(Wert, ',', '.', [rfReplaceAll]);
  if Ganz then
    Result := TryStrToInt64(Normal, Ganzzahl)
  else
  begin
    Format := DefaultFormatSettings;
    Format.DecimalSeparator := '.';
    Result := TryStrToFloat(Normal, Komma, Format);
  end;
end;

function DatumOk(const Wert: string): Boolean;
var
  Jahr, Monat, Tag, Stunde, Minute, Sekunde: Integer;
  Probe: TDateTime;
begin
  if Wert = '' then
    Exit(True);
  if (Length(Wert) <> 10) and (Length(Wert) <> 19) then
    Exit(False);
  if (Wert[5] <> '-') or (Wert[8] <> '-') then
    Exit(False);
  Jahr := StrToIntDef(Copy(Wert, 1, 4), -1);
  Monat := StrToIntDef(Copy(Wert, 6, 2), -1);
  Tag := StrToIntDef(Copy(Wert, 9, 2), -1);
  if not TryEncodeDate(Jahr, Monat, Tag, Probe) then
    Exit(False);
  if Length(Wert) = 10 then
    Exit(True);
  if (Wert[11] <> 'T') and (Wert[11] <> ' ') then
    Exit(False);
  if (Wert[14] <> ':') or (Wert[17] <> ':') then
    Exit(False);
  Stunde := StrToIntDef(Copy(Wert, 12, 2), -1);
  Minute := StrToIntDef(Copy(Wert, 15, 2), -1);
  Sekunde := StrToIntDef(Copy(Wert, 18, 2), -1);
  Result := TryEncodeTime(Stunde, Minute, Sekunde, 0, Probe);
end;

function WertPruefen(const Spalte: TSpalteInfo; const Wert: string;
  out Fehler: string): Boolean;
var
  Typ: string;
begin
  Fehler := '';
  if (Trim(Wert) = '') and Spalte.NotNull then
  begin
    Fehler := '„' + Spalte.Name + '“ darf nicht leer sein.';
    Exit(False);
  end;
  if Trim(Wert) = '' then
    Exit(True);
  Typ := UpperCase(Spalte.Typ);
  if IstCent(Spalte.Name) then
  begin
    Result := ZahlOk(Trim(Wert), True);
    if not Result then
      Fehler := '„' + Spalte.Name + '“ ist ein Cent-Betrag und braucht eine ganze Zahl.';
  end
  else if IstDatum(Spalte.Name, Spalte.Typ) then
  begin
    Result := DatumOk(Trim(Wert));
    if not Result then
      Fehler := '„' + Spalte.Name + '“ braucht ein Datum wie 2026-11-30 ' +
        'oder 2026-11-30T18:00:00.';
  end
  else if (Pos('INT', Typ) > 0) then
  begin
    Result := ZahlOk(Trim(Wert), True);
    if not Result then
      Fehler := '„' + Spalte.Name + '“ braucht eine ganze Zahl.';
  end
  else if (Pos('REAL', Typ) > 0) or (Pos('FLOA', Typ) > 0) or
          (Pos('DOUB', Typ) > 0) or (Pos('NUM', Typ) > 0) or (Pos('DEC', Typ) > 0) then
  begin
    Result := ZahlOk(Trim(Wert), False);
    if not Result then
      Fehler := '„' + Spalte.Name + '“ braucht eine Zahl.';
  end
  else
    Result := True;
end;

function FeldAus(const Zeile: string; Spalte: Integer): string;
var
  Rest: string;
  i, Tab: Integer;
begin
  Rest := Zeile;
  for i := 0 to Spalte do
  begin
    Tab := Pos(#9, Rest);
    if i = Spalte then
    begin
      if Tab = 0 then
        Result := Rest
      else
        Result := Copy(Rest, 1, Tab - 1);
      Exit;
    end;
    if Tab = 0 then
      Exit('');
    Delete(Rest, 1, Tab);
  end;
  Result := '';
end;

procedure DatenbankpflegeZeigen;
var
  Fenster: TDbPflege;
begin
  if not DarfSqlAendern then
  begin
    ShowMessage('Die Datenbankpflege ist Admin und DBAdmin vorbehalten.');
    Exit;
  end;
  if (PlanlosDB = nil) or not PlanlosDB.Verbunden then
  begin
    ShowMessage('Die Datenbank ist nicht geöffnet.');
    Exit;
  end;
  Fenster := TDbPflege.CreateNew(Application);
  try
    Fenster.Erzeugen(nil);
    Fenster.OnShow := @Fenster.Zeigen;
    Fenster.OnKeyDown := @Fenster.Taste;
    Fenster.ShowModal;
  finally
    Fenster.Free;
  end;
end;

function TDbPflege.Sicherung(out Ziel, Fehler: string): Boolean;
var
  Quelle: TFileStream;
  Kopie: TFileStream;
  Ordner, Datei: string;
begin
  Result := False;
  Fehler := '';
  Ziel := '';
  Datei := PlanlosDB.Pfad;
  if (Datei = '') or not FileExists(Datei) then
  begin
    Fehler := 'Die Datenbankdatei wurde nicht gefunden.';
    Exit;
  end;
  Ordner := IncludeTrailingPathDelimiter(ExtractFilePath(Datei)) + 'sicherung';
  if not DirectoryExists(Ordner) and not ForceDirectories(Ordner) then
  begin
    Fehler := 'Der Ordner für die Sicherung fehlt.';
    Exit;
  end;
  Ziel := IncludeTrailingPathDelimiter(Ordner) + 'planlos-vor-dbpflege-' +
    FormatDateTime('yyyymmddhhnnss', Now) + '.sqlite';
  try
    Quelle := TFileStream.Create(Datei, fmOpenRead or fmShareDenyNone);
    try
      Kopie := TFileStream.Create(Ziel, fmCreate);
      try
        Kopie.CopyFrom(Quelle, Quelle.Size);
      finally
        Kopie.Free;
      end;
    finally
      Quelle.Free;
    end;
    Result := FileExists(Ziel);
  except
    on E: Exception do
      Fehler := E.Message;
  end;
end;

function TDbPflege.Schmutzig: Boolean;
begin
  Result := (FAend <> nil) and (FAend.Count > 0);
end;

procedure TDbPflege.Verwerfen;
begin
  if FAend <> nil then
    FAend.Clear;
  Gitter;
end;

procedure TDbPflege.Erzeugen(Sender: TObject);
var
  Links, Rechts, Unten, Schalter: TPanel;
  Abbruch: TButton;
  Esc, F10: TLabel;
begin
  Caption := 'Datenbankpflege';
  Position := poScreenCenter;
  Width := 980;
  Height := 560;
  KeyPreview := True;
  FSortSpalte := -1;
  FSortAuf := True;
  FZeilen := TStringList.Create;
  FAend := TStringList.Create;
  OnDestroy := @Zerstoeren;

  Unten := TPanel.Create(Self);
  Unten.Parent := Self;
  Unten.Align := alBottom;
  Unten.Height := 40;
  Unten.BevelOuter := bvNone;
  TastenleisteKennzeichnen(Unten);
  Esc := TLabel.Create(Self);
  Esc.Parent := Unten;
  Esc.Caption := 'ESC';
  Esc.Alignment := taCenter;
  Esc.AutoSize := False;
  Esc.Font.Color := clTeal;
  Esc.SetBounds(8, 0, 92, 14);
  Abbruch := TButton.Create(Self);
  Abbruch.Parent := Unten;
  Abbruch.Caption := 'schließen';
  Abbruch.SetBounds(8, 16, 92, 22);
  Abbruch.OnClick := @AbbrechenKlick;
  F10 := TLabel.Create(Self);
  F10.Parent := Unten;
  F10.Caption := 'F10';
  F10.Alignment := taCenter;
  F10.AutoSize := False;
  F10.Font.Color := clTeal;
  F10.Anchors := [akTop, akRight];
  F10.SetBounds(860, 0, 100, 14);
  ButtonSpeichern := TButton.Create(Self);
  ButtonSpeichern.Parent := Unten;
  ButtonSpeichern.Name := 'ButtonSpeichern';
  ButtonSpeichern.Caption := 'speichern';
  ButtonSpeichern.Anchors := [akTop, akRight];
  ButtonSpeichern.SetBounds(860, 16, 100, 22);
  ButtonSpeichern.Enabled := False;
  ButtonSpeichern.OnClick := @SpeichernKlick;

  Links := TPanel.Create(Self);
  Links.Parent := Self;
  Links.Align := alLeft;
  Links.Width := 240;
  Links.BevelOuter := bvNone;
  GridTabellen := TStringGrid.Create(Self);
  GridTabellen.Parent := Links;
  GridTabellen.Align := alClient;
  GridTabellen.ColCount := 2;
  GridTabellen.FixedCols := 0;
  GridTabellen.RowCount := 2;
  GridTabellen.Options := [goFixedVertLine, goFixedHorzLine, goVertLine,
    goHorzLine, goRowSelect, goColSizing, goThumbTracking];
  GridTabellen.OnClick := @TabelleKlick;

  Rechts := TPanel.Create(Self);
  Rechts.Parent := Self;
  Rechts.Align := alClient;
  Rechts.BevelOuter := bvNone;
  EditSuche := TEdit.Create(Self);
  EditSuche.Parent := Rechts;
  EditSuche.Align := alTop;
  EditSuche.TextHint := 'Suchen';
  EditSuche.BorderSpacing.Left := 8;
  EditSuche.BorderSpacing.Top := 8;
  EditSuche.BorderSpacing.Right := 36;
  EditSuche.BorderSpacing.Bottom := 4;
  EditSuche.OnChange := @SucheGeaendert;
  Schalter := TPanel.Create(Self);
  Schalter.Parent := Rechts;
  Schalter.Align := alTop;
  Schalter.Height := 28;
  Schalter.BevelOuter := bvNone;
  CheckBearbeiten := TCheckBox.Create(Self);
  CheckBearbeiten.Parent := Schalter;
  CheckBearbeiten.Name := 'CheckBearbeiten';
  CheckBearbeiten.Caption := 'Bearbeiten';
  CheckBearbeiten.SetBounds(8, 4, 120, 22);
  CheckBearbeiten.OnClick := @BearbeitenKlick;
  LabelStand := TLabel.Create(Self);
  LabelStand.Parent := Schalter;
  LabelStand.AutoSize := False;
  LabelStand.SetBounds(136, 6, 560, 16);
  LabelStand.Caption := 'Nur ansehen.';
  GridDaten := TStringGrid.Create(Self);
  GridDaten.Parent := Rechts;
  GridDaten.Align := alClient;
  GridDaten.FixedCols := 0;
  GridDaten.RowCount := 2;
  GridDaten.ColCount := 1;
  GridDaten.Options := [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine,
    goColSizing, goRowSelect, goThumbTracking];
  GridDaten.OnHeaderClick := @KopfKlick;
  GridDaten.OnEditingDone := @ZelleFertig;
  GridDaten.OnPrepareCanvas := @ZelleFarbe;
  GridDaten.OnSelectEditor := @EditorWahl;
  Unten.BringToFront;
end;

procedure TDbPflege.Zerstoeren(Sender: TObject);
begin
  FZeilen.Free;
  FAend.Free;
end;

procedure TDbPflege.Zeigen(Sender: TObject);
begin
  FensterMerken(Self, 'dbpflege', '');
  FensterSicher('dbpflege', '');
  SichtAnwenden(Self, 'dbpflege', '');
  TabellenLaden;
  if GridTabellen.RowCount > 1 then
  begin
    GridTabellen.Row := 1;
    InhaltLaden(GridTabellen.Cells[0, 1]);
  end;
end;

procedure TDbPflege.TabellenLaden;
var
  Spalten, Zeilen: TStringList;
  i, Zahl: Integer;
begin
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT name FROM sqlite_master WHERE type = ''table'' AND ' +
      'name NOT LIKE ''sqlite_%'' ORDER BY name', nil, Spalten, Zeilen);
    GridTabellen.RowCount := Zeilen.Count + 1;
    GridTabellen.Cells[0, 0] := 'Tabelle';
    GridTabellen.Cells[1, 0] := 'Zahl';
    for i := 0 to Zeilen.Count - 1 do
    begin
      GridTabellen.Cells[0, i + 1] := Zeilen[i];
      Zahl := 0;
      if NameSicher(Zeilen[i]) then
        Zahl := PlanlosDB.Ganzzahl('SELECT COUNT(*) FROM ' + QuoteName(Zeilen[i]));
      GridTabellen.Cells[1, i + 1] := IntToStr(Zahl);
    end;
    GridTabellen.ColWidths[1] := 56;
    GridTabellen.ColWidths[0] := GridTabellen.ClientWidth - 74;
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure TDbPflege.InhaltLaden(const Tabelle: string);
var
  Spalten, Zeilen, Teile: TStringList;
  i, p, Tab: Integer;
  Rest, Zeile: string;
  Info: TSpalteInfo;
begin
  if not NameSicher(Tabelle) then
    Exit;
  if Schmutzig then
  begin
    if MessageDlg('Ungespeicherte Änderungen verwerfen?', mtConfirmation,
      [mbYes, mbNo], 0) <> mrYes then
      Exit;
    FAend.Clear;
  end;
  FTabelle := Tabelle;
  FSortSpalte := -1;
  SetLength(FSpalten, 0);
  FZeilen.Clear;
  SetLength(FIds, 0);
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Teile := TStringList.Create;
  try
    PlanlosDB.AlleZeilen('PRAGMA table_info(' + QuoteName(Tabelle) + ')',
      nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Teile.Clear;
      Rest := Zeilen[i];
      repeat
        Tab := Pos(#9, Rest);
        if Tab = 0 then
        begin
          Teile.Add(Rest);
          Break;
        end;
        Teile.Add(Copy(Rest, 1, Tab - 1));
        Delete(Rest, 1, Tab);
      until False;
      if Teile.Count < 6 then
        Continue;
      Info.Name := Teile[1];
      Info.Typ := Teile[2];
      Info.NotNull := Teile[3] = '1';
      Info.Gesperrt := (Teile[5] <> '0') or (LowerCase(Info.Name) = 'id');
      SetLength(FSpalten, Length(FSpalten) + 1);
      FSpalten[High(FSpalten)] := Info;
    end;
    PlanlosDB.AlleZeilen('PRAGMA foreign_key_list(' + QuoteName(Tabelle) + ')',
      nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Teile.Clear;
      Rest := Zeilen[i];
      repeat
        Tab := Pos(#9, Rest);
        if Tab = 0 then
        begin
          Teile.Add(Rest);
          Break;
        end;
        Teile.Add(Copy(Rest, 1, Tab - 1));
        Delete(Rest, 1, Tab);
      until False;
      if Teile.Count < 4 then
        Continue;
      for p := 0 to High(FSpalten) do
        if FSpalten[p].Name = Teile[3] then
          FSpalten[p].Gesperrt := True;
    end;
    PlanlosDB.AlleZeilen('SELECT rowid, * FROM ' + QuoteName(Tabelle),
      nil, Spalten, Zeilen);
    SetLength(FIds, Zeilen.Count);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Tab := Pos(#9, Zeilen[i]);
      if Tab = 0 then
      begin
        FIds[i] := StrToInt64Def(Zeilen[i], 0);
        FZeilen.Add('');
      end
      else
      begin
        FIds[i] := StrToInt64Def(Copy(Zeilen[i], 1, Tab - 1), 0);
        Zeile := Copy(Zeilen[i], Tab + 1, MaxInt);
        FZeilen.Add(Zeile);
      end;
    end;
  finally
    Teile.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
  Gitter;
  LabelStand.Caption := Tabelle + ': ' + IntToStr(FZeilen.Count) + ' Datensätze.';
end;

function TDbPflege.Feld(Index, Spalte: Integer): string;
begin
  if (Index < 0) or (Index >= FZeilen.Count) then
    Result := ''
  else
    Result := FeldAus(FZeilen[Index], Spalte);
end;

function TDbPflege.AendLesen(const Schluessel: string; out Wert: string): Boolean;
var
  i, Tab: Integer;
begin
  for i := 0 to FAend.Count - 1 do
  begin
    Tab := Pos(#9, FAend[i]);
    if (Tab > 1) and (Copy(FAend[i], 1, Tab - 1) = Schluessel) then
    begin
      Wert := Copy(FAend[i], Tab + 1, MaxInt);
      Exit(True);
    end;
  end;
  Wert := '';
  Result := False;
end;

function TDbPflege.Zelle(Index, Spalte: Integer): string;
var
  Schluessel: string;
begin
  Schluessel := IntToStr(FIds[Index]) + '|' + IntToStr(Spalte);
  if not AendLesen(Schluessel, Result) then
    Result := Feld(Index, Spalte);
end;

procedure TDbPflege.AenderungSetzen(Index, Spalte: Integer; const Wert: string);
var
  Schluessel: string;
  i, Tab: Integer;
begin
  Schluessel := IntToStr(FIds[Index]) + '|' + IntToStr(Spalte);
  for i := FAend.Count - 1 downto 0 do
  begin
    Tab := Pos(#9, FAend[i]);
    if (Tab > 1) and (Copy(FAend[i], 1, Tab - 1) = Schluessel) then
      FAend.Delete(i);
  end;
  if Wert <> Feld(Index, Spalte) then
    FAend.Add(Schluessel + #9 + Wert);
  ButtonSpeichern.Enabled := FBearbeiten and Schmutzig;
end;

procedure TDbPflege.Gitter;
var
  i, s, n: Integer;
  Suche: string;

  function Passt(Index: Integer): Boolean;
  var
    c: Integer;
  begin
    if Suche = '' then
      Exit(True);
    for c := 0 to High(FSpalten) do
      if Pos(Suche, LowerCase(Zelle(Index, c))) > 0 then
        Exit(True);
    Result := False;
  end;

  procedure Tauschen(a, b: Integer);
  var
    Merke: Integer;
  begin
    Merke := FSicht[a];
    FSicht[a] := FSicht[b];
    FSicht[b] := Merke;
  end;

  function Kleiner(a, b: Integer): Boolean;
  var
    Links, Rechts: string;
    L, R: Int64;
    Zahlen: Boolean;
  begin
    Links := Zelle(FSicht[a], FSortSpalte);
    Rechts := Zelle(FSicht[b], FSortSpalte);
    Zahlen := (Pos('INT', UpperCase(FSpalten[FSortSpalte].Typ)) > 0) or
      IstCent(FSpalten[FSortSpalte].Name);
    if Zahlen and TryStrToInt64(Links, L) and TryStrToInt64(Rechts, R) then
      Result := L < R
    else
      Result := LowerCase(Links) < LowerCase(Rechts);
    if not FSortAuf then
      Result := not Result and (LowerCase(Links) <> LowerCase(Rechts));
  end;

begin
  FFuellen := True;
  try
    Suche := LowerCase(Trim(EditSuche.Text));
    SetLength(FSicht, 0);
    for i := 0 to FZeilen.Count - 1 do
      if Passt(i) then
      begin
        SetLength(FSicht, Length(FSicht) + 1);
        FSicht[High(FSicht)] := i;
      end;
    if (FSortSpalte >= 0) and (FSortSpalte <= High(FSpalten)) then
      for i := 1 to High(FSicht) do
      begin
        n := i;
        while (n > 0) and Kleiner(n, n - 1) do
        begin
          Tauschen(n, n - 1);
          Dec(n);
        end;
      end;
    GridDaten.ColCount := Max(1, Length(FSpalten));
    GridDaten.RowCount := Max(2, Length(FSicht) + 1);
    for s := 0 to High(FSpalten) do
      GridDaten.Cells[s, 0] := FSpalten[s].Name;
    for i := 1 to GridDaten.RowCount - 1 do
      for s := 0 to GridDaten.ColCount - 1 do
        GridDaten.Cells[s, i] := '';
    for i := 0 to High(FSicht) do
      for s := 0 to High(FSpalten) do
        GridDaten.Cells[s, i + 1] := Zelle(FSicht[i], s);
    if FBearbeiten then
      GridDaten.Options := GridDaten.Options + [goEditing] - [goRowSelect]
    else
      GridDaten.Options := GridDaten.Options - [goEditing] + [goRowSelect];
  finally
    FFuellen := False;
  end;
end;

procedure TDbPflege.SucheGeaendert(Sender: TObject);
begin
  if FTabelle <> '' then
    Gitter;
end;

procedure TDbPflege.TabelleKlick(Sender: TObject);
begin
  if GridTabellen.Row < 1 then
    Exit;
  if GridTabellen.Cells[0, GridTabellen.Row] = FTabelle then
    Exit;
  InhaltLaden(GridTabellen.Cells[0, GridTabellen.Row]);
end;

procedure TDbPflege.KopfKlick(Sender: TObject; IsColumn: Boolean; Index: Integer);
begin
  if not IsColumn or (Index < 0) or (Index > High(FSpalten)) then
    Exit;
  if FSortSpalte = Index then
    FSortAuf := not FSortAuf
  else
  begin
    FSortSpalte := Index;
    FSortAuf := True;
  end;
  Gitter;
end;

procedure TDbPflege.BearbeitenKlick(Sender: TObject);
var
  Ziel, Fehler: string;
begin
  if FFuellen or not CheckBearbeiten.Enabled then
    Exit;
  if CheckBearbeiten.Checked then
  begin
    if not Sicherung(Ziel, Fehler) then
    begin
      FFuellen := True;
      CheckBearbeiten.Checked := False;
      FFuellen := False;
      if Fehler = '' then
        Fehler := 'Die Sicherung ist nicht angelegt worden.';
      ShowMessage(Fehler);
      Exit;
    end;
    FBearbeiten := True;
    LabelStand.Caption := 'Bearbeiten. Sicherung: ' + ExtractFileName(Ziel);
    Gitter;
  end
  else
  begin
    if Schmutzig and (MessageDlg('Ungespeicherte Änderungen verwerfen?',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    begin
      FFuellen := True;
      CheckBearbeiten.Checked := True;
      FFuellen := False;
      Exit;
    end;
    Verwerfen;
    FBearbeiten := False;
    LabelStand.Caption := 'Nur ansehen.';
    ButtonSpeichern.Enabled := False;
    Gitter;
  end;
end;

procedure TDbPflege.ZelleFarbe(Sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
begin
  if (aRow < 1) or (aCol < 0) or (aCol > High(FSpalten)) then
    Exit;
  if FSpalten[aCol].Gesperrt then
    GridDaten.Canvas.Font.Color := clGrayText;
end;

procedure TDbPflege.EditorWahl(Sender: TObject; aCol, aRow: Integer;
  var Editor: TWinControl);
begin
  if not FBearbeiten or (aRow < 1) or (aCol < 0) or (aCol > High(FSpalten)) or
     FSpalten[aCol].Gesperrt then
    Editor := nil;
end;

procedure TDbPflege.ZelleFertig(Sender: TObject);
var
  Sicht, Spalte: Integer;
  Wert, Fehler: string;
begin
  if FFuellen or not FBearbeiten then
    Exit;
  Sicht := GridDaten.Row - 1;
  Spalte := GridDaten.Col;
  if (Sicht < 0) or (Sicht > High(FSicht)) or (Spalte < 0) or
     (Spalte > High(FSpalten)) then
    Exit;
  if FSpalten[Spalte].Gesperrt then
  begin
    GridDaten.Cells[Spalte, GridDaten.Row] := Zelle(FSicht[Sicht], Spalte);
    Exit;
  end;
  Wert := Trim(GridDaten.Cells[Spalte, GridDaten.Row]);
  if not WertPruefen(FSpalten[Spalte], Wert, Fehler) then
  begin
    ShowMessage(Fehler);
    GridDaten.Cells[Spalte, GridDaten.Row] := Zelle(FSicht[Sicht], Spalte);
    Exit;
  end;
  AenderungSetzen(FSicht[Sicht], Spalte, Wert);
end;

procedure TDbPflege.SpeichernKlick(Sender: TObject);
var
  i, Trennung, Spalte, Index: Integer;
  Schluessel, Wert, Fehler, SQL: string;
  Parameter: TStringList;
  RowId: Int64;
begin
  if not FBearbeiten or not Schmutzig then
    Exit;
  for i := 0 to FAend.Count - 1 do
  begin
    Trennung := Pos(#9, FAend[i]);
    Schluessel := Copy(FAend[i], 1, Trennung - 1);
    Trennung := Pos('|', Schluessel);
    Spalte := StrToIntDef(Copy(Schluessel, Trennung + 1, MaxInt), -1);
    if (Spalte < 0) or (Spalte > High(FSpalten)) then
      Continue;
    if not WertPruefen(FSpalten[Spalte], Copy(FAend[i], Pos(#9, FAend[i]) + 1, MaxInt),
      Fehler) then
    begin
      ShowMessage(Fehler);
      Exit;
    end;
  end;
  Parameter := TStringList.Create;
  try
    for i := 0 to FAend.Count - 1 do
    begin
      Trennung := Pos(#9, FAend[i]);
      Schluessel := Copy(FAend[i], 1, Trennung - 1);
      Wert := Copy(FAend[i], Trennung + 1, MaxInt);
      Trennung := Pos('|', Schluessel);
      RowId := StrToInt64Def(Copy(Schluessel, 1, Trennung - 1), 0);
      Spalte := StrToIntDef(Copy(Schluessel, Trennung + 1, MaxInt), -1);
      if (RowId = 0) or (Spalte < 0) or FSpalten[Spalte].Gesperrt then
        Continue;
      Parameter.Clear;
      Parameter.Values['rid'] := IntToStr(RowId);
      if Wert = '' then
        SQL := 'UPDATE ' + QuoteName(FTabelle) + ' SET ' +
          QuoteName(FSpalten[Spalte].Name) + ' = NULL WHERE rowid = :rid'
      else
      begin
        Parameter.Values['wert'] := Wert;
        SQL := 'UPDATE ' + QuoteName(FTabelle) + ' SET ' +
          QuoteName(FSpalten[Spalte].Name) + ' = :wert WHERE rowid = :rid';
      end;
      try
        PlanlosDB.Ausfuehren(SQL, Parameter);
      except
        on E: Exception do
        begin
          ShowMessage(E.Message);
          Exit;
        end;
      end;
    end;
  finally
    Parameter.Free;
  end;
  FAend.Clear;
  ButtonSpeichern.Enabled := False;
  Index := GridTabellen.Row;
  InhaltLaden(FTabelle);
  TabellenLaden;
  if (Index >= 1) and (Index < GridTabellen.RowCount) then
    GridTabellen.Row := Index;
end;

procedure TDbPflege.AbbrechenKlick(Sender: TObject);
begin
  if Schmutzig then
  begin
    Verwerfen;
    LabelStand.Caption := 'Änderungen verworfen.';
    Exit;
  end;
  ModalResult := mrCancel;
end;

procedure TDbPflege.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    AbbrechenKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F10) and (Shift = []) then
  begin
    SpeichernKlick(nil);
    Key := 0;
  end
  else if Key = VK_F12 then
    Key := 0;
end;

end.
