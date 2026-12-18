unit uhaushalt;

{ Private Einnahmen und Ausgaben auf dem bestehenden Beleg.
  Später können Belege, Fotos und die KI hier weitere Ausgaben anlegen,
  ohne eine zweite Buchhaltung. Noch ohne Daueraufträge und ohne Bilder.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

function HaushaltBereit: Boolean;
function HaushaltEinrichten(out Fehler: string): Boolean;
procedure HaushaltZeigen;

implementation

uses
  Forms, Controls, StdCtrls, ExtCtrls, Grids, Dialogs, Graphics, LCLType,
  udatenbank, ubeleg, ubelegfenster, ubelegarttausch, ufenster, unachschlage;

function HaushaltFrage(const Zusammenfassung, Bezeichnung, Kuerzel: string;
  Konflikt: Boolean; var NeuerName, NeuesKuerzel: string): TBelegartWahl;
begin
  if Konflikt then
    Result := bwAbbrechen
  else
    Result := bwNeu;
end;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function ArtDa(const Kuerzel: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  if not Bereit then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['kuerzel'] := Kuerzel;
    Result := PlanlosDB.SkalarMit(
      'SELECT COUNT(*) FROM modulart WHERE kuerzel = :kuerzel', Parameter) <> '0';
  finally
    Parameter.Free;
  end;
end;

function HaushaltBereit: Boolean;
begin
  Result := ArtDa('einnahme') and ArtDa('ausgabe');
end;

function PaketDatei(const Name: string): string;
var
  Neben, Oben: string;
begin
  Neben := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
    'belegarten' + DirectorySeparator + Name;
  Oben := ExpandFileName(IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
    '..' + DirectorySeparator + 'belegarten' + DirectorySeparator + Name);
  if FileExists(Neben) then
    Result := Neben
  else if FileExists(Oben) then
    Result := Oben
  else
    Result := '';
end;

procedure RechtDazu(const Kuerzel: string);
begin
  PlanlosDB.Ausfuehren(
    'INSERT INTO recht (rolle_id, modulart_id, sehen, neu, aendern, loeschen, ' +
    'drucken, kopieren) SELECT r.id, m.id, 1, 1, 1, 1, 0, 1 FROM rolle r, modulart m ' +
    'WHERE r.bezeichnung IN (''Admin'', ''Administrator'', ''DBAdmin'') AND ' +
    'm.kuerzel = ' + QuotedStr(Kuerzel) + ' AND NOT EXISTS (SELECT 1 FROM recht x ' +
    'WHERE x.rolle_id = r.id AND x.modulart_id = m.id)', nil);
  PlanlosDB.Ausfuehren(
    'INSERT INTO rollenrecht (rolle_id, zielart, ziel, sehen, neu, aendern, ' +
    'kopieren, loeschen, drucken) SELECT r.id, ''beleg'', ' + QuotedStr(Kuerzel) +
    ', 1, 1, 1, 1, 1, 0 FROM rolle r WHERE r.bezeichnung IN ' +
    '(''Admin'', ''Administrator'', ''DBAdmin'') AND NOT EXISTS (' +
    'SELECT 1 FROM rollenrecht t WHERE t.rolle_id = r.id AND t.zielart = ''beleg'' ' +
    'AND t.ziel = ' + QuotedStr(Kuerzel) + ')', nil);
end;

procedure ArtAnlegen(const Kuerzel, Name, Kreis, Beschreibung: string; Sortierung: Integer);
var
  Parameter: TStringList;
begin
  if ArtDa(Kuerzel) then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['kuerzel'] := Kuerzel;
    Parameter.Values['name'] := Name;
    Parameter.Values['kreis'] := Kreis;
    Parameter.Values['text'] := Beschreibung;
    Parameter.Values['sortierung'] := IntToStr(Sortierung);
    PlanlosDB.Ausfuehren(
      'INSERT INTO modulart (kuerzel, bezeichnung, beschreibung, nummernkreis, ' +
      'sortierung, aktiv, bereich_kopf, intern_en, bereich_positionen, bereich_summe, ' +
      'bereich_fuss, haushalt, mwst, mwst_satz, kopf_datum, kopf_nr, kopf_adressfeld, ' +
      'kopf_bearbeiter, kopf_zeichen, kopftext_an, fusstext_an, intern_projekt, ' +
      'intern_adresse, intern_bezeichnung, intern_gruppierung, intern_notiz, ' +
      'datensatz_neu, datensatz_kopieren, datensatz_aendern, datensatz_loeschen, ' +
      'datensatz_suchen, datensatz_speichern, datensatz_ausgabe, pos_spalten, ' +
      'fenster_kopf_an, fenster_intern_an, fenster_summe_an, fenster_fuss_an, ' +
      'fenster_brief_an) VALUES (:kuerzel, :name, :text, :kreis, :sortierung, 1, ' +
      '1, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, ' +
      '0, 1, 0, ''-'', 1, 1, 0, 0, 0)', Parameter);
  finally
    Parameter.Free;
  end;
end;

procedure ArtHolen(const Datei, Kuerzel, Name, Kreis, Beschreibung: string;
  Sortierung: Integer; out Fehler: string);
var
  Pfad: string;
begin
  Fehler := '';
  if ArtDa(Kuerzel) then
    Exit;
  Pfad := PaketDatei(Datei);
  if (Pfad <> '') and not BelegartImportieren(Pfad, @HaushaltFrage, Fehler) then
    Fehler := '';
  if not ArtDa(Kuerzel) then
    ArtAnlegen(Kuerzel, Name, Kreis, Beschreibung, Sortierung);
  PlanlosDB.Ausfuehren(
    'UPDATE modulart SET haushalt = 1 WHERE kuerzel = ' + QuotedStr(Kuerzel) +
    ' AND haushalt = 0', nil);
  RechtDazu(Kuerzel);
end;

procedure Kategorien;
const
  Ausgabe: array[0..6] of string = (
    'Lebensmittel', 'Wohnen', 'Mobilität', 'Versicherungen', 'Freizeit',
    'Gesundheit', 'Sonstiges');
  Einnahme: array[0..2] of string = ('Gehalt', 'Rente', 'Sonstiges');
var
  i: Integer;
begin
  for i := 0 to High(Ausgabe) do
    NachschlageSicher('haushalt_ausgabe', Ausgabe[i]);
  for i := 0 to High(Einnahme) do
    NachschlageSicher('haushalt_einnahme', Einnahme[i]);
  PlanlosDB.Ausfuehren(
    'INSERT INTO rollenrecht (rolle_id, zielart, ziel, sehen, neu, aendern, ' +
    'kopieren, loeschen, drucken) SELECT r.id, ''maske'', ''haushalt_ausgabe'', ' +
    '1, 1, 1, 1, 1, 0 FROM rolle r WHERE r.bezeichnung IN ' +
    '(''Admin'', ''Administrator'', ''DBAdmin'') AND NOT EXISTS (' +
    'SELECT 1 FROM rollenrecht t WHERE t.rolle_id = r.id AND t.zielart = ''maske'' ' +
    'AND t.ziel = ''haushalt_ausgabe'')', nil);
  PlanlosDB.Ausfuehren(
    'INSERT INTO rollenrecht (rolle_id, zielart, ziel, sehen, neu, aendern, ' +
    'kopieren, loeschen, drucken) SELECT r.id, ''maske'', ''haushalt_einnahme'', ' +
    '1, 1, 1, 1, 1, 0 FROM rolle r WHERE r.bezeichnung IN ' +
    '(''Admin'', ''Administrator'', ''DBAdmin'') AND NOT EXISTS (' +
    'SELECT 1 FROM rollenrecht t WHERE t.rolle_id = r.id AND t.zielart = ''maske'' ' +
    'AND t.ziel = ''haushalt_einnahme'')', nil);
end;

function HaushaltEinrichten(out Fehler: string): Boolean;
begin
  Result := False;
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  ArtHolen('einnahme.planlos-belegart', 'einnahme', 'Einnahme', 'EIN-',
    'Private Einnahme. Ohne Steuer, Lager und Kunden.', 80, Fehler);
  ArtHolen('ausgabe.planlos-belegart', 'ausgabe', 'Ausgabe', 'AUS-',
    'Private Ausgabe. Ohne Steuer, Lager und Kunden.', 81, Fehler);
  Kategorien;
  Result := HaushaltBereit;
  if not Result then
    Fehler := 'Einnahme und Ausgabe konnten nicht angelegt werden.';
end;

type
  THaushaltFenster = class(TForm)
    procedure Erzeugen(Sender: TObject);
    procedure ZeitraumWahl(Sender: TObject);
    procedure KategorieKlick(Sender: TObject);
    procedure EintragDoppel(Sender: TObject);
    procedure NeuEinnahme(Sender: TObject);
    procedure NeuAusgabe(Sender: TObject);
    procedure PaketKlick(Sender: TObject);
    procedure SchliessenKlick(Sender: TObject);
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    ComboJahr: TComboBox;
    ComboMonat: TComboBox;
    LabelStand: TLabel;
    LabelEinnahme: TLabel;
    LabelAusgabe: TLabel;
    LabelRest: TLabel;
    GridKategorie: TStringGrid;
    GridEintrag: TStringGrid;
    ButtonPaket: TButton;
    FIds: array of Int64;
    FArten: array of string;
    FKategorie: string;
    FNurKategorie: Boolean;
    procedure Leiste;
    procedure Laden;
    procedure Eintraege(const Kategorie: string; NurDiese: Boolean);
    procedure Neu(const Kuerzel: string);
  end;

procedure THaushaltFenster.Leiste;
var
  Unten: TPanel;
begin
  Unten := TPanel.Create(Self);
  Unten.Parent := Self;
  Unten.Align := alBottom;
  Unten.Height := 49;
  Unten.BevelOuter := bvNone;
  Unten.Caption := '';
  Unten.Tag := TastenleistenTag;
  TastenleisteKennzeichnen(Unten);
  with TLabel.Create(Self) do
  begin
    Parent := Unten;
    SetBounds(8, 5, 110, 14);
    Alignment := taCenter;
    AutoSize := False;
    Caption := 'ESC';
    Font.Color := clWhite;
    ParentFont := False;
  end;
  with TButton.Create(Self) do
  begin
    Parent := Unten;
    SetBounds(8, 22, 110, 22);
    Caption := 'schliessen';
    Cancel := True;
    OnClick := @SchliessenKlick;
  end;
  with TLabel.Create(Self) do
  begin
    Parent := Unten;
    SetBounds(140, 5, 120, 14);
    Alignment := taCenter;
    AutoSize := False;
    Caption := 'F2';
    Font.Color := clWhite;
    ParentFont := False;
  end;
  with TButton.Create(Self) do
  begin
    Parent := Unten;
    SetBounds(140, 22, 120, 22);
    Caption := 'Einnahme';
    OnClick := @NeuEinnahme;
  end;
  with TLabel.Create(Self) do
  begin
    Parent := Unten;
    SetBounds(270, 5, 120, 14);
    Alignment := taCenter;
    AutoSize := False;
    Caption := 'F3';
    Font.Color := clWhite;
    ParentFont := False;
  end;
  with TButton.Create(Self) do
  begin
    Parent := Unten;
    SetBounds(270, 22, 120, 22);
    Caption := 'Ausgabe';
    OnClick := @NeuAusgabe;
  end;
end;

procedure THaushaltFenster.Erzeugen(Sender: TObject);
var
  Oben: TPanel;
  Jahr, i: Integer;
const
  Monate: array[0..12] of string = (
    'ganzes Jahr', 'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
    'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember');
begin
  Caption := 'Haushaltsübersicht';
  Width := 860;
  Height := 560;
  Position := poScreenCenter;
  KeyPreview := True;
  OnKeyDown := @Taste;
  Leiste;
  Oben := TPanel.Create(Self);
  Oben.Parent := Self;
  Oben.Align := alTop;
  Oben.Height := 78;
  Oben.BevelOuter := bvNone;
  with TLabel.Create(Self) do
  begin
    Parent := Oben;
    SetBounds(8, 10, 70, 16);
    Caption := 'Zeitraum';
  end;
  ComboJahr := TComboBox.Create(Self);
  ComboJahr.Parent := Oben;
  ComboJahr.Style := csDropDownList;
  ComboJahr.SetBounds(80, 6, 90, 24);
  for Jahr := 2000 to 2040 do
    ComboJahr.Items.Add(IntToStr(Jahr));
  ComboJahr.ItemIndex := ComboJahr.Items.IndexOf(FormatDateTime('yyyy', Date));
  ComboJahr.OnChange := @ZeitraumWahl;
  ComboMonat := TComboBox.Create(Self);
  ComboMonat.Parent := Oben;
  ComboMonat.Style := csDropDownList;
  ComboMonat.SetBounds(180, 6, 140, 24);
  for i := 0 to 12 do
    ComboMonat.Items.Add(Monate[i]);
  ComboMonat.ItemIndex := StrToIntDef(FormatDateTime('m', Date), 1);
  ComboMonat.OnChange := @ZeitraumWahl;
  ButtonPaket := TButton.Create(Self);
  ButtonPaket.Parent := Oben;
  ButtonPaket.SetBounds(340, 6, 180, 24);
  ButtonPaket.Caption := 'Haushaltpaket laden';
  ButtonPaket.OnClick := @PaketKlick;
  LabelEinnahme := TLabel.Create(Self);
  LabelEinnahme.Parent := Oben;
  LabelEinnahme.SetBounds(8, 42, 250, 18);
  LabelAusgabe := TLabel.Create(Self);
  LabelAusgabe.Parent := Oben;
  LabelAusgabe.SetBounds(270, 42, 250, 18);
  LabelRest := TLabel.Create(Self);
  LabelRest.Parent := Oben;
  LabelRest.SetBounds(530, 42, 250, 18);
  LabelStand := TLabel.Create(Self);
  LabelStand.Parent := Self;
  LabelStand.Align := alTop;
  LabelStand.Height := 22;
  LabelStand.Caption := '';
  GridKategorie := TStringGrid.Create(Self);
  GridKategorie.Parent := Self;
  GridKategorie.Align := alLeft;
  GridKategorie.Width := 320;
  GridKategorie.ColCount := 3;
  GridKategorie.FixedRows := 1;
  GridKategorie.RowCount := 2;
  GridKategorie.Options := GridKategorie.Options + [goRowSelect, goThumbTracking] -
    [goEditing];
  GridKategorie.OnClick := @KategorieKlick;
  GridKategorie.Cells[0, 0] := 'Kategorie';
  GridKategorie.Cells[1, 0] := 'Summe';
  GridKategorie.Cells[2, 0] := 'Anteil';
  GridEintrag := TStringGrid.Create(Self);
  GridEintrag.Parent := Self;
  GridEintrag.Align := alClient;
  GridEintrag.ColCount := 5;
  GridEintrag.FixedRows := 1;
  GridEintrag.RowCount := 2;
  GridEintrag.Options := GridEintrag.Options + [goRowSelect, goThumbTracking] -
    [goEditing];
  GridEintrag.OnDblClick := @EintragDoppel;
  GridEintrag.Cells[0, 0] := 'Datum';
  GridEintrag.Cells[1, 0] := 'Art';
  GridEintrag.Cells[2, 0] := 'Wofür';
  GridEintrag.Cells[3, 0] := 'Betrag';
  GridEintrag.Cells[4, 0] := 'Notiz';
end;

function Euro(Cent: Int64): string;
begin
  Result := CentAlsText(Cent) + ' €';
end;

procedure THaushaltFenster.Eintraege(const Kategorie: string; NurDiese: Boolean);
var
  Jahr, Monat, Filter, Einschraenkung: string;
  Spalten, Zeilen, Stueck: TStringList;
  i: Integer;
begin
  FKategorie := Kategorie;
  FNurKategorie := NurDiese;
  SetLength(FIds, 0);
  SetLength(FArten, 0);
  GridEintrag.RowCount := 2;
  for i := 0 to 4 do
    GridEintrag.Cells[i, 1] := '';
  if not HaushaltBereit then
    Exit;
  Jahr := ComboJahr.Text;
  if ComboMonat.ItemIndex <= 0 then
    Monat := ''
  else
    Monat := Format('%.2d', [ComboMonat.ItemIndex]);
  Filter := Jahr;
  if Monat <> '' then
    Filter := Jahr + '-' + Monat;
  if NurDiese then
    Einschraenkung := ' AND COALESCE(b.gruppierung, '''') = ' + QuotedStr(Kategorie)
  else
    Einschraenkung := '';
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Stueck := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT b.id, m.kuerzel, substr(b.erfasst, 1, 10), b.bezeichnung, ' +
      'COALESCE(b.notiz, ''''), COALESCE((SELECT p.einzelpreis_cent FROM ' +
      'belegposition p WHERE p.beleg_id = b.id ORDER BY p.position_nr LIMIT 1), 0) ' +
      'FROM beleg b JOIN modulart m ON m.id = b.modulart_id ' +
      'WHERE m.kuerzel IN (''einnahme'', ''ausgabe'') AND b.erfasst LIKE ' +
      QuotedStr(Filter + '%') + Einschraenkung + ' ' +
      'ORDER BY b.erfasst, b.id', nil, Spalten, Zeilen);
    if Zeilen.Count = 0 then
      Exit;
    GridEintrag.RowCount := Zeilen.Count + 1;
    SetLength(FIds, Zeilen.Count);
    SetLength(FArten, Zeilen.Count);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Stueck.Clear;
      Stueck.StrictDelimiter := True;
      Stueck.Delimiter := #9;
      Stueck.DelimitedText := Zeilen[i];
      if Stueck.Count < 6 then
        Continue;
      FIds[i] := StrToInt64Def(Stueck[0], 0);
      FArten[i] := Stueck[1];
      GridEintrag.Cells[0, i + 1] := Stueck[2];
      if Stueck[1] = 'einnahme' then
        GridEintrag.Cells[1, i + 1] := 'Einnahme'
      else
        GridEintrag.Cells[1, i + 1] := 'Ausgabe';
      GridEintrag.Cells[2, i + 1] := Stueck[3];
      GridEintrag.Cells[3, i + 1] := Euro(StrToInt64Def(Stueck[5], 0));
      GridEintrag.Cells[4, i + 1] := Stueck[4];
    end;
  finally
    Stueck.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure THaushaltFenster.Laden;
var
  Jahr, Monat, Filter: string;
  Spalten, Zeilen, Stueck: TStringList;
  i, Zeile: Integer;
  Einnahme, Ausgabe,   Summe, Anteil: Int64;
  KatName: string;
begin
  ButtonPaket.Visible := not HaushaltBereit;
  if not HaushaltBereit then
  begin
    LabelStand.Caption := 'Das Haushaltpaket ist noch nicht geladen.';
    LabelEinnahme.Caption := 'Einnahmen';
    LabelAusgabe.Caption := 'Ausgaben';
    LabelRest.Caption := 'Übrig';
    GridKategorie.RowCount := 2;
    Eintraege('', False);
    Exit;
  end;
  LabelStand.Caption := '';
  Jahr := ComboJahr.Text;
  if ComboMonat.ItemIndex <= 0 then
  begin
    Monat := '';
    Filter := Jahr;
  end
  else
  begin
    Monat := Format('%.2d', [ComboMonat.ItemIndex]);
    Filter := Jahr + '-' + Monat;
  end;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Stueck := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT m.kuerzel, COALESCE(b.gruppierung, ''''), ' +
      'COALESCE(SUM((SELECT p.einzelpreis_cent FROM belegposition p ' +
      'WHERE p.beleg_id = b.id ORDER BY p.position_nr LIMIT 1)), 0) ' +
      'FROM beleg b JOIN modulart m ON m.id = b.modulart_id ' +
      'WHERE m.kuerzel IN (''einnahme'', ''ausgabe'') AND b.erfasst LIKE ' +
      QuotedStr(Filter + '%') + ' GROUP BY m.kuerzel, COALESCE(b.gruppierung, '''') ' +
      'ORDER BY m.kuerzel, 2', nil, Spalten, Zeilen);
    Einnahme := 0;
    Ausgabe := 0;
    GridKategorie.RowCount := 2;
    Zeile := 1;
    GridKategorie.Cells[0, 1] := 'Alle';
    GridKategorie.Cells[1, 1] := '';
    GridKategorie.Cells[2, 1] := '';
    for i := 0 to Zeilen.Count - 1 do
    begin
      Stueck.Clear;
      Stueck.StrictDelimiter := True;
      Stueck.Delimiter := #9;
      Stueck.DelimitedText := Zeilen[i];
      if Stueck.Count < 3 then
        Continue;
      Summe := StrToInt64Def(Stueck[2], 0);
      if Stueck[0] = 'einnahme' then
        Einnahme := Einnahme + Summe
      else
        Ausgabe := Ausgabe + Summe;
    end;
    for i := 0 to Zeilen.Count - 1 do
    begin
      Stueck.Clear;
      Stueck.StrictDelimiter := True;
      Stueck.Delimiter := #9;
      Stueck.DelimitedText := Zeilen[i];
      if (Stueck.Count < 3) or (Stueck[0] <> 'ausgabe') then
        Continue;
      Inc(Zeile);
      if GridKategorie.RowCount < Zeile + 1 then
        GridKategorie.RowCount := Zeile + 1;
      KatName := Stueck[1];
      if KatName = '' then
        KatName := 'Ohne Kategorie';
      Summe := StrToInt64Def(Stueck[2], 0);
      if Ausgabe = 0 then
        Anteil := 0
      else
        Anteil := (Summe * 100) div Ausgabe;
      GridKategorie.Cells[0, Zeile] := KatName;
      GridKategorie.Cells[1, Zeile] := Euro(Summe);
      GridKategorie.Cells[2, Zeile] := IntToStr(Anteil) + ' %';
    end;
    if Zeile = 1 then
      GridKategorie.RowCount := 2
    else
      GridKategorie.RowCount := Zeile + 1;
    GridKategorie.Cells[1, 1] := Euro(Ausgabe);
    LabelEinnahme.Caption := 'Einnahmen  ' + Euro(Einnahme);
    LabelAusgabe.Caption := 'Ausgaben  ' + Euro(Ausgabe);
    LabelRest.Caption := 'Übrig  ' + Euro(Einnahme - Ausgabe);
  finally
    Stueck.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
  Eintraege(FKategorie, FNurKategorie);
end;

procedure THaushaltFenster.ZeitraumWahl(Sender: TObject);
begin
  FKategorie := '';
  FNurKategorie := False;
  Laden;
end;

procedure THaushaltFenster.KategorieKlick(Sender: TObject);
var
  KatName: string;
begin
  if GridKategorie.Row <= 1 then
    Eintraege('', False)
  else
  begin
    KatName := GridKategorie.Cells[0, GridKategorie.Row];
    if KatName = 'Ohne Kategorie' then
      Eintraege('', True)
    else
      Eintraege(KatName, True);
  end;
end;

procedure THaushaltFenster.EintragDoppel(Sender: TObject);
var
  Zeile: Integer;
begin
  Zeile := GridEintrag.Row - 1;
  if (Zeile < 0) or (Zeile > High(FIds)) or (FIds[Zeile] = 0) then
    Exit;
  BelegBearbeiten(FArten[Zeile], FIds[Zeile]);
  Laden;
end;

procedure THaushaltFenster.Neu(const Kuerzel: string);
begin
  if not ArtDa(Kuerzel) then
  begin
    LabelStand.Caption := 'Zuerst das Haushaltpaket laden.';
    Exit;
  end;
  BelegBearbeiten(Kuerzel, 0);
  Laden;
end;

procedure THaushaltFenster.NeuEinnahme(Sender: TObject);
begin
  Neu('einnahme');
end;

procedure THaushaltFenster.NeuAusgabe(Sender: TObject);
begin
  Neu('ausgabe');
end;

procedure THaushaltFenster.PaketKlick(Sender: TObject);
var
  Fehler: string;
begin
  if not HaushaltEinrichten(Fehler) then
  begin
    if Fehler <> '' then
      ShowMessage(Fehler);
    Exit;
  end;
  LabelStand.Caption := 'Haushaltpaket geladen. Die Geschäftsbelege bleiben unverändert.';
  Laden;
end;

procedure THaushaltFenster.SchliessenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure THaushaltFenster.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F2 then
  begin
    Neu('einnahme');
    Key := 0;
  end
  else if Key = VK_F3 then
  begin
    Neu('ausgabe');
    Key := 0;
  end;
end;

procedure HaushaltZeigen;
var
  Fenster: THaushaltFenster;
begin
  Fenster := THaushaltFenster.CreateNew(nil);
  try
    Fenster.Erzeugen(nil);
    Fenster.Laden;
    Fenster.ShowModal;
  finally
    Fenster.Free;
  end;
end;

end.
