unit uartikelwahl;

{ Artikel aussuchen für eine Belegposition. Links die Gruppe, rechts die
  Artikel. Enter übernimmt, Esc geht zurück. Neu, Ändern und Löschen gelten
  nur für Artikel. Gruppen pflegt das eigene Fenster.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Grids, ExtCtrls, Graphics,
  LCLType, Dialogs;

function ArtikelWaehlen(out Id: Int64; const Kontext: string = '';
  const KiWeg: string = ''): Boolean;
function ArtikelwahlEinstellen(Formular: TCustomForm): Boolean;
procedure ArtikelwahlNeu(Formular: TCustomForm);

implementation

{$R *.lfm}

uses
  udatenbank, ufenster, ufensterprobe, ufensterdaten, uartikel, uartikelfenster, uartikelgruppe,
  usuche, ubenutzer, ueinstellung, ueinstellfenster, uki;

type
  TArtikelWahl = class(TForm)
    EditFilter: TEdit;
    PanelMitte: TPanel;
    PanelGruppe: TPanel;
    PanelGruppeKnopf: TPanel;
    ButtonGruppen: TButton;
    GridGruppe: TStringGrid;
    SplitterMitte: TSplitter;
    PanelArtikel: TPanel;
    PanelArtikelKnopf: TPanel;
    LabelNeu: TLabel;
    ButtonNeu: TButton;
    LabelAendern: TLabel;
    ButtonAendern: TButton;
    LabelKopieren: TLabel;
    ButtonKopieren: TButton;
    LabelLoeschen: TLabel;
    ButtonLoeschen: TButton;
    GridArtikel: TStringGrid;
    PanelKnopf: TPanel;
    LabelEsc: TLabel;
    ButtonZurueck: TButton;
    LabelReturn: TLabel;
    ButtonUebernehmen: TButton;
    procedure FormZeigen(Sender: TObject);
    procedure FormGroesse(Sender: TObject);
    procedure SplitterBewegt(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure GruppeKlick(Sender: TObject);
    procedure ArtikelDoppel(Sender: TObject);
    procedure FilterTaste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ZurueckKlick(Sender: TObject);
    procedure UebernehmenKlick(Sender: TObject);
    procedure NeuKlick(Sender: TObject);
    procedure AendernKlick(Sender: TObject);
    procedure KopierenKlick(Sender: TObject);
    procedure LoeschenKlick(Sender: TObject);
    procedure GruppenKlick(Sender: TObject);
    procedure ArtikelLeiste(Sender: TObject);
    procedure ArtikelKlick(Sender: TObject);
    procedure ZelleVorbereiten(Sender: TObject; aCol, aRow: Integer;
      aState: TGridDrawState);
  private
    FGruppen: array of Int64;
    FArtikel: array of Int64;
    FId: Int64;
    FKontext: string;
    FKiWeg: string;
    FFuellen: Boolean;
    FAnteil: Double;
    FTeilen: Boolean;
    procedure GruppenLaden;
    procedure ArtikelLaden;
    procedure GruppeMarkieren(GruppeId: Int64);
    procedure ArtikelMarkieren(Id: Int64);
    procedure Uebernehmen;
    procedure KnoepfeSetzen;
    procedure FlaecheTeilen;
    procedure SpaltenBreite;
    procedure FokusSetzen;
    function GewaehlterArtikel: Int64;
    function ArtikelErlaubt(const Aktion: string): Boolean;
  end;

function ArtikelWaehlen(out Id: Int64; const Kontext: string = '';
  const KiWeg: string = ''): Boolean;
var
  Fenster: TArtikelWahl;
begin
  Id := 0;
  Fenster := TArtikelWahl.Create(Application);
  try
    Fenster.FKontext := Kontext;
    Fenster.FKiWeg := KiWeg;
    Fenster.FAnteil := 0.5;
    FensterMerken(Fenster, 'artikelwahl', Kontext);
    if FensterStattModal(Fenster) then
      Id := 0
    else if Fenster.ShowModal = mrOk then
      Id := Fenster.FId;
    Result := Id > 0;
  finally
    Fenster.Free;
  end;
end;

procedure Teile(const Zeile: string; Ziel: TStrings);
var
  Rest, Stueck: string;
  PosTab: Integer;
begin
  Ziel.Clear;
  Rest := Zeile;
  repeat
    PosTab := Pos(#9, Rest);
    if PosTab = 0 then
    begin
      Ziel.Add(Rest);
      Break;
    end;
    Stueck := Copy(Rest, 1, PosTab - 1);
    Ziel.Add(Stueck);
    Delete(Rest, 1, PosTab);
  until False;
end;

procedure TArtikelWahl.GruppenLaden;
var
  Spalten, Zeilen, Stueck: TStringList;
  i, Bisher: Integer;
begin
  Bisher := 0;
  if (GridGruppe.Row >= 1) and (GridGruppe.Row <= Length(FGruppen)) then
    Bisher := GridGruppe.Row;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Stueck := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT id, bezeichnung FROM artikelgruppe ORDER BY bezeichnung, id',
      nil, Spalten, Zeilen);
    FFuellen := True;
    try
      GridGruppe.ColCount := 1;
      GridGruppe.RowCount := Zeilen.Count + 2;
      GridGruppe.Cells[0, 0] := 'Gruppe';
      GridGruppe.Cells[0, 1] := 'Alle';
      SetLength(FGruppen, Zeilen.Count + 1);
      FGruppen[0] := 0;
      for i := 0 to Zeilen.Count - 1 do
      begin
        Teile(Zeilen[i], Stueck);
        FGruppen[i + 1] := StrToInt64Def(Stueck[0], 0);
        if Stueck.Count > 1 then
          GridGruppe.Cells[0, i + 2] := Stueck[1];
      end;
      if (Bisher >= 1) and (Bisher < GridGruppe.RowCount) then
        GridGruppe.Row := Bisher
      else
        GridGruppe.Row := 1;
    finally
      FFuellen := False;
    end;
  finally
    Stueck.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure TArtikelWahl.ArtikelLaden;
var
  Parameter, Spalten, Zeilen, Stueck: TStringList;
  i, GruppeZeile: Integer;
  GruppeId, Ek: Int64;
  Aufschlag: Integer;
begin
  GruppeZeile := GridGruppe.Row;
  if (GruppeZeile < 1) or (GruppeZeile > Length(FGruppen)) then
    GruppeId := 0
  else
    GruppeId := FGruppen[GruppeZeile - 1];
  Parameter := TStringList.Create;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Stueck := TStringList.Create;
  try
    if GruppeId = 0 then
      Parameter.Values['alle'] := '1'
    else
      Parameter.Values['alle'] := '0';
    Parameter.Values['gruppe'] := IntToStr(GruppeId);
    Parameter.Values['muster'] := '%' + Trim(EditFilter.Text) + '%';
    PlanlosDB.AlleZeilen(
      'SELECT a.id, a.bezeichnung, ' +
      'CASE WHEN COALESCE(a.einheit_menge, '''') <> '''' THEN a.einheit_menge ' +
      'ELSE COALESCE(a.einheit_ek, '''') END, a.ek_cent, a.aufschlag_bp, ' +
      'COALESCE(a.pos_text, '''') ' +
      'FROM artikel a ' +
      'WHERE (:alle = ''1'' OR a.gruppe_id = :gruppe) AND a.bezeichnung LIKE :muster ' +
      'ORDER BY a.bezeichnung, a.id', Parameter, Spalten, Zeilen);
    GridArtikel.ColCount := 5;
    if Zeilen.Count = 0 then
      GridArtikel.RowCount := 2
    else
      GridArtikel.RowCount := Zeilen.Count + 1;
    GridArtikel.Cells[0, 0] := 'Artikel';
    GridArtikel.Cells[1, 0] := 'Einheit';
    GridArtikel.Cells[2, 0] := 'EK-Preis';
    GridArtikel.Cells[3, 0] := 'VK-Preis';
    GridArtikel.Cells[4, 0] := 'Positionstext';
    for i := 1 to 3 do
      GridArtikel.Cells[i, 1] := '';
    GridArtikel.Cells[0, 1] := '';
    SetLength(FArtikel, Zeilen.Count);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Teile(Zeilen[i], Stueck);
      FArtikel[i] := StrToInt64Def(Stueck[0], 0);
      if Stueck.Count > 1 then
        GridArtikel.Cells[0, i + 1] := Stueck[1];
      if Stueck.Count > 2 then
        GridArtikel.Cells[1, i + 1] := Stueck[2];
      Ek := 0;
      Aufschlag := 0;
      if Stueck.Count > 3 then
        Ek := StrToInt64Def(Stueck[3], 0);
      if Stueck.Count > 4 then
        Aufschlag := StrToIntDef(Stueck[4], 0);
      GridArtikel.Cells[2, i + 1] := TextAusCent(Ek);
      GridArtikel.Cells[3, i + 1] := TextAusCent(VerkaufspreisCent(Ek, Aufschlag));
      if Stueck.Count > 5 then
        GridArtikel.Cells[4, i + 1] := Stueck[5];
    end;
    SpaltenBreite;
    KiKontextSetzen(Self, 'artikelwahl', IntToStr(GewaehlterArtikel));
  finally
    Stueck.Free;
    Zeilen.Free;
    Spalten.Free;
    Parameter.Free;
  end;
end;

procedure TArtikelWahl.GruppeMarkieren(GruppeId: Int64);
var
  i: Integer;
begin
  for i := 0 to High(FGruppen) do
    if FGruppen[i] = GruppeId then
    begin
      if GridGruppe.Row <> i + 1 then
        GridGruppe.Row := i + 1
      else
        ArtikelLaden;
      Exit;
    end;
  if GridGruppe.Row <> 1 then
    GridGruppe.Row := 1
  else
    ArtikelLaden;
end;

procedure TArtikelWahl.ArtikelMarkieren(Id: Int64);
var
  i: Integer;
begin
  for i := 0 to High(FArtikel) do
    if FArtikel[i] = Id then
    begin
      GridArtikel.Row := i + 1;
      Exit;
    end;
end;

procedure TArtikelWahl.Uebernehmen;
var
  Zeile: Integer;
begin
  Zeile := GridArtikel.Row;
  if (Zeile < 1) or (Zeile > Length(FArtikel)) then
    Exit;
  FId := FArtikel[Zeile - 1];
  if FId > 0 then
    ModalResult := mrOk;
end;

function TArtikelWahl.GewaehlterArtikel: Int64;
var
  Zeile: Integer;
begin
  Zeile := GridArtikel.Row;
  if (Zeile < 1) or (Zeile > Length(FArtikel)) then
    Result := 0
  else
    Result := FArtikel[Zeile - 1];
end;

function TArtikelWahl.ArtikelErlaubt(const Aktion: string): Boolean;
var
  Meldung: string;
begin
  Result := AktionZulaessig('maske', 'artikel', Aktion, Meldung);
  if not Result then
    ShowMessage(Meldung);
end;

procedure TArtikelWahl.KnoepfeSetzen;

  procedure An(Knopf: TButton; Schild: TLabel; const Element: string);
  var
    Zustand: string;
  begin
    Zustand := ufensterdaten.ElementZustand('artikelwahl', FKontext, Element);
    if Zustand = '' then
      Zustand := 'sichtbar';
    Knopf.Visible := Zustand <> 'unsichtbar';
    if Schild <> nil then
      Schild.Visible := Knopf.Visible;
    Knopf.Enabled := Zustand <> 'ausgegraut';
  end;

begin
  An(ButtonNeu, LabelNeu, 'neu');
  An(ButtonAendern, LabelAendern, 'aendern');
  An(ButtonKopieren, LabelKopieren, 'kopieren');
  An(ButtonLoeschen, LabelLoeschen, 'loeschen');
  An(ButtonGruppen, nil, 'gruppen');
  PanelGruppeKnopf.Visible := ButtonGruppen.Visible;
  PanelArtikelKnopf.Visible := ButtonNeu.Visible or ButtonAendern.Visible or
    ButtonKopieren.Visible or ButtonLoeschen.Visible;
  SichtAnwenden(Self, 'artikelwahl', FKontext);
end;

procedure TArtikelWahl.FlaecheTeilen;
var
  Mitte: Integer;
begin
  if (PanelMitte = nil) or FTeilen then
    Exit;
  Mitte := PanelMitte.ClientWidth - SplitterMitte.Width;
  if Mitte < 120 then
    Exit;
  if (FAnteil < 0.2) or (FAnteil > 0.8) then
    FAnteil := 0.5;
  FTeilen := True;
  try
    PanelGruppe.Width := Round(Mitte * FAnteil);
  finally
    FTeilen := False;
  end;
  SpaltenBreite;
end;

procedure TArtikelWahl.SpaltenBreite;
var
  Rest: Integer;

  function SpalteSichtbar(const Element: string): Boolean;
  begin
    Result := (ufensterdaten.ElementZustand('artikelwahl', FKontext, Element) <>
      'unsichtbar') and (FeldRecht('quelle', '45', Element) <> 'unsichtbar');
  end;

begin
  if GridArtikel.ColCount < 5 then
    Exit;
  if SpalteSichtbar('einheit') then
    GridArtikel.ColWidths[1] := 72
  else
    GridArtikel.ColWidths[1] := 0;
  if SpalteSichtbar('ek') then
    GridArtikel.ColWidths[2] := 84
  else
    GridArtikel.ColWidths[2] := 0;
  if SpalteSichtbar('vk') then
    GridArtikel.ColWidths[3] := 84
  else
    GridArtikel.ColWidths[3] := 0;
  if SpalteSichtbar('positionstext') then
    GridArtikel.ColWidths[4] := 140
  else
    GridArtikel.ColWidths[4] := 0;
  Rest := GridArtikel.ClientWidth - 18 - GridArtikel.ColWidths[1] -
    GridArtikel.ColWidths[2] - GridArtikel.ColWidths[3] - GridArtikel.ColWidths[4];
  if Rest < 80 then
    Rest := 80;
  GridArtikel.ColWidths[0] := Rest;
  if GridGruppe.ColCount > 0 then
    GridGruppe.ColWidths[0] := GridGruppe.ClientWidth - 18;
end;

procedure TArtikelWahl.ZelleVorbereiten(Sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
const
  Namen: array[0..4] of string = (
    'artikel', 'einheit', 'ek', 'vk', 'positionstext');
begin
  if (aCol < 0) or (aCol > 4) then
    Exit;
  if (ufensterdaten.ElementZustand('artikelwahl', FKontext, Namen[aCol]) = 'ausgegraut') or
     (FeldRecht('quelle', '45', Namen[aCol]) = 'ausgegraut') then
    GridArtikel.Canvas.Font.Color := clGray;
end;

procedure TArtikelWahl.FormZeigen(Sender: TObject);
begin
  FensterSicher('artikelwahl', FKontext);
  KnoepfeSetzen;
  GridArtikel.OnPrepareCanvas := @ZelleVorbereiten;
  PanelGruppe.Width := 220;
  GruppenLaden;
  ArtikelLaden;
  ArtikelLeiste(nil);
  if Trim(FKiWeg) <> '' then
    KiHerkunftSetzen(Self, EditFilter, FKiWeg)
  else
    KiHerkunftSetzen(Self, EditFilter, 'Artikel');
  KiKontextSetzen(Self, 'artikelwahl', IntToStr(GewaehlterArtikel));
  FokusSetzen;
  KnopfleistenQuelle(Self, QArtikelAussuchen, BelegartOderHaupt(FKontext));
end;

procedure TArtikelWahl.FokusSetzen;
var
  Wahl: string;
begin
  GridGruppe.TabOrder := 0;
  EditFilter.TabOrder := 1;
  GridArtikel.TabOrder := 2;
  GridGruppe.TabStop := True;
  EditFilter.TabStop := True;
  GridArtikel.TabStop := True;
  ButtonNeu.TabStop := False;
  ButtonAendern.TabStop := False;
  ButtonKopieren.TabStop := False;
  ButtonLoeschen.TabStop := False;
  ButtonGruppen.TabStop := False;
  ButtonZurueck.TabStop := False;
  ButtonUebernehmen.TabStop := False;
  Wahl := ueinstellung.ElementZustand(QArtikelAussuchen, BelegartOderHaupt(FKontext),
    AktuellerBenutzer, 'startfokus');
  if (Wahl = 'suchfeld') and EditFilter.CanFocus then
    SicherFokus(EditFilter)
  else if (Wahl = 'liste') and GridArtikel.CanFocus then
    SicherFokus(GridArtikel)
  else if GridGruppe.CanFocus then
    SicherFokus(GridGruppe);
end;

procedure TArtikelWahl.FormGroesse(Sender: TObject);
begin
  ArtikelLeiste(nil);
  SpaltenBreite;
end;

procedure TArtikelWahl.SplitterBewegt(Sender: TObject);
var
  Mitte: Integer;
begin
  if FTeilen then
    Exit;
  Mitte := PanelMitte.ClientWidth - SplitterMitte.Width;
  if Mitte > 0 then
    FAnteil := PanelGruppe.Width / Mitte;
  SpaltenBreite;
end;

procedure TArtikelWahl.GruppeKlick(Sender: TObject);
begin
  if FFuellen then
    Exit;
  ArtikelLaden;
end;

procedure TArtikelWahl.ArtikelKlick(Sender: TObject);
begin
  KiKontextSetzen(Self, 'artikelwahl', IntToStr(GewaehlterArtikel));
end;

procedure TArtikelWahl.ArtikelDoppel(Sender: TObject);
begin
  Uebernehmen;
end;

procedure TArtikelWahl.FilterTaste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    ArtikelLaden;
    Key := 0;
  end;
end;

procedure TArtikelWahl.ZurueckKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TArtikelWahl.UebernehmenKlick(Sender: TObject);
begin
  Uebernehmen;
end;

procedure TArtikelWahl.NeuKlick(Sender: TObject);
var
  NeuId: Int64;
  Artikel: TArtikel;
begin
  if not ButtonNeu.Visible then
    Exit;
  if not ArtikelErlaubt('neu') then
    Exit;
  NeuId := ArtikelBearbeiten(0);
  if NeuId <= 0 then
    Exit;
  if uartikel.ArtikelLaden(NeuId, Artikel) then
    GruppeMarkieren(Artikel.GruppeId)
  else
    ArtikelLaden;
  ArtikelMarkieren(NeuId);
end;

procedure TArtikelWahl.AendernKlick(Sender: TObject);
var
  Id: Int64;
begin
  if not ButtonAendern.Visible then
    Exit;
  Id := GewaehlterArtikel;
  if Id <= 0 then
  begin
    ShowMessage('Bitte zuerst einen Artikel auswählen.');
    Exit;
  end;
  if not ArtikelErlaubt('aendern') then
    Exit;
  if ArtikelBearbeiten(Id) > 0 then
  begin
    ArtikelLaden;
    ArtikelMarkieren(Id);
  end;
end;

procedure TArtikelWahl.KopierenKlick(Sender: TObject);
var
  Id, NeuId: Int64;
  Fehler: string;
  Artikel: TArtikel;
begin
  if not ButtonKopieren.Visible or not ButtonKopieren.Enabled then
    Exit;
  Id := GewaehlterArtikel;
  if Id <= 0 then
  begin
    ShowMessage('Bitte zuerst einen Artikel auswählen.');
    Exit;
  end;
  if not ArtikelErlaubt('kopieren') then
    Exit;
  NeuId := ArtikelKopieren(Id, Fehler);
  if NeuId <= 0 then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  if uartikel.ArtikelLaden(NeuId, Artikel) then
    GruppeMarkieren(Artikel.GruppeId)
  else
    ArtikelLaden;
  ArtikelMarkieren(NeuId);
end;

procedure TArtikelWahl.LoeschenKlick(Sender: TObject);
var
  Id: Int64;
  Zeile: Integer;
  Fehler, Bezeichnung: string;
begin
  if not ButtonLoeschen.Visible then
    Exit;
  Zeile := GridArtikel.Row;
  Id := GewaehlterArtikel;
  if Id <= 0 then
  begin
    ShowMessage('Bitte zuerst einen Artikel auswählen.');
    Exit;
  end;
  if not ArtikelErlaubt('loeschen') then
    Exit;
  Bezeichnung := GridArtikel.Cells[0, Zeile];
  if MessageDlg('Artikel „' + Bezeichnung + '“ löschen?', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then
    Exit;
  if not ArtikelLoeschen(Id, Fehler) then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  ArtikelLaden;
end;

procedure TArtikelWahl.GruppenKlick(Sender: TObject);
var
  Id: Int64;
begin
  if not ButtonGruppen.Visible then
    Exit;
  ListenWahl('artikelgruppe', True, Id, QArtikelgruppeHaupt, BelegartHaupt,
    KiAuswahlWeg('Artikel aussuchen', 'Gruppe', 'Artikelgruppe aussuchen'));
  GruppenLaden;
  ArtikelLaden;
end;

procedure TArtikelWahl.ArtikelLeiste(Sender: TObject);
var
  Knoepfe: array[0..3] of TButton;
  Schilder: array[0..3] of TLabel;
  i, Zahl, Luecke, Breite, Links: Integer;

  function Absolut(Control: TControl): Integer;
  begin
    Result := 0;
    while (Control <> nil) and not (Control is TCustomForm) do
    begin
      Result := Result + Control.Left;
      Control := Control.Parent;
    end;
  end;

begin
  if PanelArtikelKnopf = nil then
    Exit;
  Knoepfe[0] := ButtonNeu;
  Knoepfe[1] := ButtonAendern;
  Knoepfe[2] := ButtonKopieren;
  Knoepfe[3] := ButtonLoeschen;
  Schilder[0] := LabelNeu;
  Schilder[1] := LabelAendern;
  Schilder[2] := LabelKopieren;
  Schilder[3] := LabelLoeschen;
  Zahl := 0;
  for i := 0 to 3 do
    if (Knoepfe[i] <> nil) and Knoepfe[i].Visible then
      Inc(Zahl);
  if Zahl = 0 then
    Exit;
  if PanelKnopf <> nil then
    KnopfgruppenRichten(PanelKnopf);
  KnopfgruppenRichten(PanelArtikelKnopf);
  Luecke := 8;
  Breite := 96;
  Links := PanelArtikelKnopf.ClientWidth - Breite - Luecke;
  if (ButtonUebernehmen <> nil) and (ButtonUebernehmen.Width > 40) and
     (ButtonUebernehmen.Parent <> nil) then
  begin
    Breite := ButtonUebernehmen.Width;
    Links := Absolut(ButtonUebernehmen) - Absolut(PanelArtikelKnopf);
  end;
  if Links < Luecke then
    Links := Luecke;
  KnopfreiheVerteilen(Knoepfe, Schilder, Luecke, Links, Breite);
  ButtonGruppen.SetBounds(8, 16, PanelGruppeKnopf.ClientWidth - 16, 22);
end;

procedure TArtikelWahl.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (ActiveControl = GridGruppe) and (Key = VK_TAB) and (ssShift in Shift) then
  begin
    if EditFilter.CanFocus then
      SicherFokus(EditFilter);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = EditFilter) and (Key = VK_TAB) then
  begin
    if ssShift in Shift then
    begin
      if GridGruppe.CanFocus then
        SicherFokus(GridGruppe);
    end
    else if GridArtikel.CanFocus then
      SicherFokus(GridArtikel);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = GridArtikel) and (Key = VK_TAB) then
  begin
    if ssShift in Shift then
    begin
      if EditFilter.CanFocus then
        SicherFokus(EditFilter);
    end
    else if GridGruppe.CanFocus then
      SicherFokus(GridGruppe);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = GridGruppe) and (Shift = []) and
     ((Key = VK_RETURN) or (Key = VK_TAB)) then
  begin
    if GridArtikel.CanFocus then
      SicherFokus(GridArtikel);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = GridArtikel) and (Key = VK_RETURN) and (Shift = []) then
  begin
    Key := 0;
    Exit;
  end;
  if (Key = VK_ESCAPE) or (Key = VK_F12) then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if (Key = VK_F10) and (Shift = []) then
  begin
    Uebernehmen;
    Key := 0;
  end
  else if (Key = VK_F2) and (Shift = []) then
  begin
    NeuKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F5) and (Shift = []) then
  begin
    KopierenKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F6) and (Shift = []) then
  begin
    AendernKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F8) and (Shift = []) then
  begin
    LoeschenKlick(nil);
    Key := 0;
  end;
end;

function ArtikelwahlEinstellen(Formular: TCustomForm): Boolean;
var
  Wahl: TArtikelWahl;
  Satz: TEinstellung;
  Neu: Boolean;
  Art: string;
begin
  Result := Formular is TArtikelWahl;
  if not Result then
    Exit;
  Wahl := TArtikelWahl(Formular);
  Art := BelegartOderHaupt(Wahl.FKontext);
  if not EinstellungBereit(QArtikelAussuchen, Art, AktuellerBenutzer, Satz, Neu) then
    Exit;
  if EinstellungenZeigen(Satz, DarfSqlAendern, Formular) then
    EinstellungenNeuAnwenden(Formular);
end;

procedure ArtikelwahlNeu(Formular: TCustomForm);
var
  Wahl: TArtikelWahl;
  Satz: TEinstellung;
  Neu: Boolean;
  Art: string;
begin
  if not (Formular is TArtikelWahl) then
    Exit;
  Wahl := TArtikelWahl(Formular);
  Art := BelegartOderHaupt(Wahl.FKontext);
  if EinstellungBereit(QArtikelAussuchen, Art, AktuellerBenutzer, Satz, Neu) and
     not Satz.Kaskadiert and (Satz.Breite > 40) and (Satz.Hoehe > 40) then
    Wahl.SetBounds(Satz.Links, Satz.Oben, Satz.Breite, Satz.Hoehe);
  Wahl.KnoepfeSetzen;
  Wahl.SpaltenBreite;
  Wahl.ArtikelLeiste(nil);
  Wahl.FokusSetzen;
end;

end.
