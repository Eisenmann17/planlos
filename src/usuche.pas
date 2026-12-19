unit usuche;

{ Das eine Suchfenster. Die Maske entscheidet, welche Adressart
  und welche Spalten es zeigt.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, Grids,
  Graphics, LCLType, utastenleiste, umaske, ueingabe;

type
  TSuchfenster = class(TForm)
  private
    FFilter: TEdit;
    FHinweis: TLabel;
    FListe: TStringGrid;
    FStatus: TLabel;
    FKuerzel: string;
    FBezeichnung: string;
    FTastenInfo: TTastenListe;
    FIds: array of Int64;
    FAuswahl: Integer;
    FModal: Boolean;
    FFuss: TPanel;
    FLeiste: TPanel;
    FNeu: TButton;
    FKopieren: TButton;
    FAendern: TButton;
    FSortieren: TButton;
    FLoeschen: TButton;
    FExport: TButton;
    FImport: TButton;
    FAbbrechen: TButton;
    FEnde: TButton;
    FLabelNeu: TLabel;
    FLabelKopieren: TLabel;
    FLabelAendern: TLabel;
    FLabelSortieren: TLabel;
    FLabelLoeschen: TLabel;
    FLabelExport: TLabel;
    FLabelImport: TLabel;
    FLabelEsc: TLabel;
    FLabelEnde: TLabel;
    FOben: TPanel;
    FZweiZeilen: Boolean;
    FGroesseFest: Boolean;
    FRichte: Boolean;
    FRichtZahl: Integer;
    FSortierung: Integer;
    FSortManuell: Boolean;
    FSortSpalte: Integer;
    FSortAbwaerts: Boolean;
    FKopfSort: Boolean;
    KopfX: Integer;
    KopfY: Integer;
    FSqlOrdnet: Boolean;
    FNeuAn: Boolean;
    FKopierenAn: Boolean;
    FAendernAn: Boolean;
    FLoeschenAn: Boolean;
    FVorgabe: Boolean;
    FEinschraenkung: string;
    FQuelle: Integer;
    FBelegart: string;
    FKiWeg: string;
    FNeueEinstellung: Boolean;
    FNeueId: Int64;
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormZeigen(Sender: TObject);
    procedure FormZerstoeren(Sender: TObject);
    procedure NeueEinstellungPruefen(Data: PtrInt);
    procedure KnopfKlick(Sender: TObject);
    procedure ListeKlick(Sender: TObject);
    procedure ListeDoppel(Sender: TObject);
    procedure LeisteRichten(Sender: TObject);
    procedure StandardBreite;
    procedure NachZeigen(Data: PtrInt);
    procedure ZeilenSortieren;
    procedure NachFeldSortieren(const Feld: string);
    function SpalteFuer(const Feld: string): Integer;
    procedure ZeilenSortierenNach(Spalte: Integer);
    procedure KopfSortieren(Spalte: Integer);
    procedure GitterRunter(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer);
    procedure GitterLos(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer);
    procedure LeisteFest;
    function SortierText: string;
    procedure FokusSetzen;
    procedure KnoepfeStellen;
    function VorgabeErlaubt(const Aktionsname: string): Boolean;
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FilterTaste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TasteGedrueckt(Sender: TObject; Ebene, Taste: Integer);
    procedure TastenAusDaten;
    procedure AktionAusfuehren(const Aktionsname: string);
    procedure BelegartExportKlick;
    procedure BelegartImportKlick;
    function StammAktion(const Aktionsname: string): Boolean;
    procedure ListeLaden;
  public
    NachSchluss: TNotifyEvent;
    constructor Create(TheOwner: TComponent); override;
    function Oeffne(const Kuerzel: string; Quelle: Integer = 0;
      const Belegart: string = ''): Boolean;
    procedure Einstellungen;
    function EnthaeltText(const GesuchterText: string): Boolean;
    procedure WaehleId(Id: Int64);
    function GewaehlteId: Int64;
    procedure UebernehmenNeueId(Id: Int64);
    procedure SetzeFilter(const Suchtext: string);
    procedure SetzeFunktionen(Neu, Kopieren, Aendern, Loeschen: Boolean);
    procedure SetzeEinschraenkung(const Wert: string);
  end;

procedure AdressSucheZeigen(const Kuerzel: string; NachSchluss: TNotifyEvent = nil;
  Quelle: Integer = 0; const Belegart: string = '');
function AdressSucheWaehlen(const Kuerzel: string; Quelle: Integer = 0;
  const Belegart: string = ''; const KiWeg: string = ''): Int64;
function ListenWahl(const Kuerzel: string; Bearbeiten: Boolean; out Id: Int64;
  Quelle: Integer = 0; const Belegart: string = ''; const KiWeg: string = ''): Boolean;
function ListenWahlMit(const Kuerzel, Einschraenkung: string; Bearbeiten: Boolean;
  out Id: Int64; Quelle: Integer = 0; const Belegart: string = '';
  const KiWeg: string = ''): Boolean;
function SucheEinstellen(Formular: TCustomForm): Boolean;
procedure SuchfensterNeu(Formular: TCustomForm);
function SuchfensterIstArtikelgruppe(Formular: TCustomForm): Boolean;
function SuchfensterGroesseFest(Formular: TCustomForm): Boolean;
procedure SuchfensterLageFest(Formular: TCustomForm);

implementation

uses
  ubenutzer, uartikel, uartikelfenster, uartikelgruppe, unachschlage,
  ustueckgruppe, ustueckliste,
  unachschlagefenster, uprojekt, uprojektfenster, utextbaustein,
  utextbausteinfenster, umodulart, umodulartfenster, ubelegarttausch, udatenbank, ufenster,
  ufensterdaten, ufensterprobe, ueinstellung, ueinstellfenster;

function FesteListe(const Kuerzel: string): Boolean; forward;

procedure AdressSucheZeigen(const Kuerzel: string; NachSchluss: TNotifyEvent;
  Quelle: Integer; const Belegart: string);
var
  Fenster: TSuchfenster;
  Meldung: string;
begin
  if not AktionZulaessig('maske', Kuerzel, 'sehen', Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  Fenster := TSuchfenster.Create(Application);
  Fenster.NachSchluss := NachSchluss;
  if not Fenster.Oeffne(Kuerzel, Quelle, Belegart) then
  begin
    Fenster.Free;
    ShowMessage('Die Maske ' + Kuerzel + ' ist nicht angelegt.');
    Exit;
  end;
  Fenster.Show;
end;

function AdressSucheWaehlen(const Kuerzel: string; Quelle: Integer;
  const Belegart, KiWeg: string): Int64;
var
  Fenster: TSuchfenster;
  Meldung: string;
begin
  Result := 0;
  if not AktionZulaessig('maske', Kuerzel, 'sehen', Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  Fenster := TSuchfenster.Create(Application);
  try
    Fenster.FModal := True;
    Fenster.FKiWeg := KiWeg;
    if not Fenster.Oeffne(Kuerzel, Quelle, Belegart) then
      Exit;
    if Fenster.ShowModal = mrOk then
      Result := Fenster.GewaehlteId;
  finally
    Fenster.Free;
  end;
end;

function ListenWahlMit(const Kuerzel, Einschraenkung: string; Bearbeiten: Boolean;
  out Id: Int64; Quelle: Integer; const Belegart, KiWeg: string): Boolean;
var
  Fenster: TSuchfenster;
  Meldung: string;
begin
  Result := False;
  Id := 0;
  if not AktionZulaessig('maske', Kuerzel, 'sehen', Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  Fenster := TSuchfenster.Create(Application);
  try
    Fenster.FModal := True;
    Fenster.FKiWeg := KiWeg;
    Fenster.FEinschraenkung := Einschraenkung;
    if not Fenster.Oeffne(Kuerzel, Quelle, Belegart) then
      Exit;
    if not Bearbeiten and not FesteListe(Kuerzel) then
      Fenster.SetzeFunktionen(False, False, False, False);
    if FensterStattModal(Fenster) then
      Result := False
    else if Fenster.ShowModal = mrOk then
    begin
      Id := Fenster.GewaehlteId;
      Result := Id > 0;
    end;
  finally
    Fenster.Free;
  end;
end;

function ListenWahl(const Kuerzel: string; Bearbeiten: Boolean; out Id: Int64;
  Quelle: Integer; const Belegart, KiWeg: string): Boolean;
begin
  Result := ListenWahlMit(Kuerzel, '', Bearbeiten, Id, Quelle, Belegart, KiWeg);
end;

function SucheEinstellen(Formular: TCustomForm): Boolean;
begin
  Result := Formular is TSuchfenster;
  if Result then
    TSuchfenster(Formular).Einstellungen;
end;

function SuchfensterIstArtikelgruppe(Formular: TCustomForm): Boolean;
begin
  Result := (Formular is TSuchfenster) and
    (TSuchfenster(Formular).FKuerzel = 'artikelgruppe');
end;

function SuchfensterGroesseFest(Formular: TCustomForm): Boolean;
begin
  Result := (Formular is TSuchfenster) and TSuchfenster(Formular).FGroesseFest;
end;

procedure SuchfensterLageFest(Formular: TCustomForm);
var
  Fenster: TSuchfenster;
  Satz: TEinstellung;
  Neu: Boolean;
begin
  if not (Formular is TSuchfenster) then
    Exit;
  Fenster := TSuchfenster(Formular);
  if not Fenster.FGroesseFest then
    Exit;
  if not EinstellungBereit(Fenster.FQuelle, Fenster.FBelegart, AktuellerBenutzer,
    Satz, Neu) then
    Exit;
  Fenster.Position := poDesigned;
  Fenster.SetBounds(Satz.Links, Satz.Oben, Satz.Breite, Satz.Hoehe);
end;

procedure SuchfensterNeu(Formular: TCustomForm);
var
  Fenster: TSuchfenster;
  Satz: TEinstellung;
  Neu: Boolean;
begin
  if not (Formular is TSuchfenster) then
    Exit;
  Fenster := TSuchfenster(Formular);
  if not EinstellungBereit(Fenster.FQuelle, Fenster.FBelegart, AktuellerBenutzer,
    Satz, Neu) then
    Exit;
  Fenster.FGroesseFest := not Satz.Kaskadiert and (Satz.Breite > 40) and
    (Satz.Hoehe > 40);
  if Fenster.FGroesseFest then
    Fenster.SetBounds(Satz.Links, Satz.Oben, Satz.Breite, Satz.Hoehe);
  if Satz.Hinweis <> '' then
    Fenster.FHinweis.Caption := Satz.Hinweis;
  if Satz.Filter <> '' then
    Fenster.FFilter.Text := Satz.Filter;
  Fenster.ListeLaden;
  Fenster.KnoepfeStellen;
  Fenster.LeisteRichten(nil);
  Fenster.StandardBreite;
  Fenster.FokusSetzen;
end;

procedure TSuchfenster.SetzeEinschraenkung(const Wert: string);
begin
  FEinschraenkung := Wert;
end;

constructor TSuchfenster.Create(TheOwner: TComponent);

  function Schild(const Taste: string): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := FLeiste;
    Result.Top := 0;
    Result.Height := 14;
    Result.Caption := Taste;
    Result.Alignment := taCenter;
    Result.AutoSize := False;
    Result.Font.Color := clTeal;
    Result.Font.Height := -11;
    Result.Font.Name := 'MS Sans Serif';
    Result.ParentFont := False;
  end;

  function Knopf(const Text, Aktion: string): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := FLeiste;
    Result.Top := 16;
    Result.Width := 77;
    Result.Height := 22;
    Result.Caption := Text;
    Result.Hint := Aktion;
    Result.OnClick := @KnopfKlick;
  end;

begin
  inherited CreateNew(TheOwner, 1);
  Position := poDesigned;
  KeyPreview := True;
  Caption := 'Planlos';
  OnKeyDown := @FormKeyDown;
  OnClose := @FormClose;
  OnShow := @FormZeigen;
  OnDestroy := @FormZerstoeren;

  FFuss := TPanel.Create(Self);
  FFuss.Parent := Self;
  FFuss.Align := alBottom;
  FFuss.Height := 60;
  FFuss.BorderSpacing.Top := 8;
  FFuss.BevelOuter := bvNone;
  FFuss.Caption := '';

  FLeiste := TPanel.Create(Self);
  FLeiste.Parent := FFuss;
  FLeiste.Align := alClient;
  FLeiste.Height := 40;
  FLeiste.BevelOuter := bvNone;
  FLeiste.Caption := '';
  FLeiste.OnResize := @LeisteRichten;
  TastenleisteKennzeichnen(FLeiste);
  FOben := TPanel.Create(Self);
  FOben.Parent := FFuss;
  FOben.Align := alTop;
  FOben.Visible := False;
  FOben.Height := 0;
  FOben.BevelOuter := bvNone;
  FOben.Caption := '';
  FOben.OnResize := @LeisteRichten;
  TastenleisteKennzeichnen(FOben);
  FLabelNeu := Schild('F2');
  FNeu := Knopf('neu', 'neu');
  FLabelKopieren := Schild('F5');
  FKopieren := Knopf('kopieren', 'kopieren');
  FLabelAendern := Schild('F6');
  FAendern := Knopf('ändern', 'aendern');
  FLabelSortieren := Schild('F7');
  FSortieren := Knopf('sortieren', 'sortieren');
  FLabelLoeschen := Schild('F8');
  FLoeschen := Knopf('löschen', 'loeschen');
  FLabelExport := Schild('F3');
  FExport := Knopf('exportieren', 'exportieren');
  FLabelImport := Schild('F4');
  FImport := Knopf('importieren', 'importieren');
  FExport.Visible := False;
  FImport.Visible := False;
  FLabelExport.Visible := False;
  FLabelImport.Visible := False;
  FLabelEsc := Schild('ESC');
  FAbbrechen := Knopf('abbrechen', 'schliessen');
  FAbbrechen.Visible := False;
  FLabelEsc.Visible := False;
  FAbbrechen.TabStop := False;
  FLabelEnde := Schild('F10');
  FEnde := Knopf('Ende', 'schliessen');
  FEnde.Width := 92;

  FStatus := TLabel.Create(Self);
  FStatus.Parent := FFuss;
  FStatus.Align := alBottom;
  FStatus.Height := 20;
  FStatus.AutoSize := False;
  FStatus.Layout := tlCenter;
  FStatus.BorderSpacing.Left := 8;
  FStatus.Caption := '';

  FHinweis := TLabel.Create(Self);
  FHinweis.Parent := Self;
  FHinweis.Align := alTop;
  FHinweis.Height := 22;
  FHinweis.AutoSize := False;
  FHinweis.Layout := tlCenter;
  FHinweis.BorderSpacing.Left := 8;
  FHinweis.BorderSpacing.Right := 36;

  FFilter := TEdit.Create(Self);
  FFilter.Parent := Self;
  FFilter.Align := alTop;
  FFilter.Hint := 'Name, Firma oder Ort';
  FFilter.ShowHint := True;
  FFilter.TextHint := 'Name, Firma oder Ort';
  FFilter.BorderSpacing.Left := 8;
  FFilter.BorderSpacing.Right := 36;
  FFilter.OnKeyDown := @FilterTaste;

  FListe := TStringGrid.Create(Self);
  FListe.Parent := Self;
  FListe.Align := alClient;
  FListe.BorderSpacing.Left := 8;
  FListe.BorderSpacing.Right := 8;
  FListe.FixedCols := 0;
  FListe.FixedRows := 1;
  FListe.RowCount := 1;
  FListe.ColCount := 1;
  FListe.Options := [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine,
    goRowSelect, goColSizing, goThumbTracking];
  FListe.OnClick := @ListeKlick;
  FListe.OnDblClick := @ListeDoppel;
  FFilter.TabStop := True;
  FFilter.TabOrder := 0;
  FListe.TabStop := True;
  FListe.TabOrder := 1;
  FNeu.TabStop := False;
  FKopieren.TabStop := False;
  FAendern.TabStop := False;
  FSortieren.TabStop := False;
  FLoeschen.TabStop := False;
  FExport.TabStop := False;
  FImport.TabStop := False;
  FEnde.TabStop := False;
  FSortSpalte := -1;
  FListe.OnMouseDown := @GitterRunter;
  FListe.OnMouseUp := @GitterLos;
  LeisteRichten(nil);
end;

function FesteListe(const Kuerzel: string): Boolean;
begin
  Result := (Kuerzel = 'textbaustein') or (Kuerzel = 'projekt') or
    (Kuerzel = 'gruppierung') or (Kuerzel = 'kunde') or
    (Kuerzel = 'lieferant') or (Kuerzel = 'kontakt') or
    (Kuerzel = 'mitarbeiter') or (Kuerzel = 'artikelgruppe') or
    (Kuerzel = 'kategorie') or (Kuerzel = 'benutzer');
end;

procedure TSuchfenster.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  if FModal then
  begin
    if ModalResult = mrNone then
      ModalResult := mrCancel;
    CloseAction := caHide;
  end
  else
  begin
    if Assigned(NachSchluss) then
      NachSchluss(Self);
    CloseAction := caFree;
  end;
end;

function TSuchfenster.Oeffne(const Kuerzel: string; Quelle: Integer;
  const Belegart: string): Boolean;
var
  Info: TMaskenInfo;
  Satz: TEinstellung;
  Neu: Boolean;
begin
  FKuerzel := Kuerzel;
  if Quelle > 0 then
    FQuelle := Quelle
  else
    FQuelle := QuelleDerMaske(Kuerzel);
  FBelegart := BelegartOderHaupt(Belegart);
  Result := MaskeLaden(Kuerzel, Info);
  if not Result then
    Exit;
  FBezeichnung := Info.Bezeichnung;
  Caption := 'Planlos - ' + Info.Bezeichnung;
  if not EinstellungBereit(FQuelle, FBelegart, AktuellerBenutzer, Satz, Neu) then
    Exit(False);
  if Neu then
  begin
    FNeueEinstellung := True;
    FNeueId := Satz.Id;
  end;
  Position := poDesigned;
  FGroesseFest := not Satz.Kaskadiert and (Satz.Breite > 40) and (Satz.Hoehe > 40);
  if FGroesseFest then
    SetBounds(Satz.Links, Satz.Oben, Satz.Breite, Satz.Hoehe)
  else
  begin
    if Info.Links > 0 then
      Left := Info.Links
    else
      Left := 40;
    if Info.Oben > 0 then
      Top := Info.Oben
    else
      Top := 30;
    Width := Info.Breite;
    Height := Info.Hoehe;
  end;
  if Satz.Hinweis <> '' then
    FHinweis.Caption := Satz.Hinweis
  else
    FHinweis.Caption := 'Maske ' + Info.Bezeichnung + '.';
  if Satz.Filter <> '' then
    FFilter.Text := Satz.Filter;
  TastenAusDaten;
  ListeLaden;
  KnoepfeStellen;
  LeisteRichten(nil);
  StandardBreite;
  KnopfleisteHintergrund(FLeiste, FQuelle, FBelegart);
  KnopfleisteHintergrund(FOben, FQuelle, FBelegart);
  if not FNeueEinstellung then
    FokusSetzen;
end;

procedure TSuchfenster.FormZeigen(Sender: TObject);
var
  Herkunft: string;
begin
  Herkunft := Trim(FKiWeg);
  if Herkunft = '' then
  begin
    if FKuerzel = 'artikel' then
      Herkunft := 'Artikel'
    else if FKuerzel = 'stueckliste' then
      Herkunft := 'Stückliste'
    else if (FKuerzel = 'mitarbeiter') or (FKuerzel = 'benutzer') then
      Herkunft := 'Bearbeiter'
    else if FKuerzel = 'gruppierung' then
      Herkunft := 'Gruppe'
    else if FKuerzel = 'kategorie' then
      Herkunft := 'Kategorie';
    if Herkunft = '' then
      Herkunft := FKuerzel;
  end;
  KiHerkunftSetzen(Self, FFilter, Herkunft);
  if not FGroesseFest and (FKuerzel = 'artikelgruppe') then
    FensterAnDenAufrufer(Self);
  Application.QueueAsyncCall(@NachZeigen, 0);
  if not FNeueEinstellung then
    Exit;
  FNeueEinstellung := False;
  Application.QueueAsyncCall(@NeueEinstellungPruefen, 0);
end;

procedure TSuchfenster.NachZeigen(Data: PtrInt);
begin
  if csDestroying in ComponentState then
    Exit;
  { FensterAnwenden setzt die Stellung nach OnShow noch einmal.
    Die Liste aus Artikel aussuchen soll dann einen Schritt weiter stehen. }
  if not FGroesseFest and (FKuerzel = 'artikelgruppe') then
    FensterAnDenAufrufer(Self);
  LeisteRichten(nil);
end;

procedure TSuchfenster.FormZerstoeren(Sender: TObject);
var
  Fehler: string;
begin
  Application.RemoveAsyncCalls(Self);
  if FNeueId > 0 then
    EinstellungLoeschen(FNeueId, Fehler);
end;

procedure TSuchfenster.NeueEinstellungPruefen(Data: PtrInt);
var
  Satz: TEinstellung;
  Fehler: string;
  Id: Int64;
begin
  if csDestroying in ComponentState then
    Exit;
  Id := FNeueId;
  if (Id <= 0) or not Visible then
    Exit;
  if not EinstellungLesen(FQuelle, FBelegart, AktuellerBenutzer, Satz) then
    Exit;
  if EinstellungenZeigen(Satz, DarfSqlAendern, Self) then
  begin
    FNeueId := 0;
    EinstellungenNeuAnwenden(Self);
  end
  else
  begin
    FNeueId := 0;
    EinstellungLoeschen(Id, Fehler);
    Close;
  end;
end;

procedure TSuchfenster.Einstellungen;
var
  Satz: TEinstellung;
  Neu: Boolean;
begin
  if not EinstellungBereit(FQuelle, FBelegart, AktuellerBenutzer, Satz, Neu) then
    Exit;
  if EinstellungenZeigen(Satz, DarfSqlAendern, Self) then
    EinstellungenNeuAnwenden(Self);
end;

procedure TSuchfenster.TastenAusDaten;
begin
  FTastenInfo := TastenLaden(FKuerzel, 'suche');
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

function SqlHatOrder(const SQL: string): Boolean;
var
  Text: string;
  i: Integer;
begin
  Text := LowerCase(SQL);
  i := Pos('order by', Text);
  Result := i > 0;
end;

procedure ZeilenFiltern(Zeilen: TStrings; const Suchtext: string);
var
  i, p: Integer;
  Nadel, Heu: string;
begin
  Nadel := LowerCase(Trim(Suchtext));
  if Nadel = '' then
    Exit;
  for i := Zeilen.Count - 1 downto 0 do
  begin
    Heu := LowerCase(Zeilen[i]);
    p := Pos(Nadel, Heu);
    if p = 0 then
      Zeilen.Delete(i);
  end;
end;

procedure TextartFiltern(Spalten, Zeilen: TStrings; const Art, Suchtext: string);
var
  Spalte, i, n, Tab: Integer;
  Rest, Feld: string;
begin
  Spalte := -1;
  for i := 0 to Spalten.Count - 1 do
    if LowerCase(Trim(Spalten[i])) = 'textart' then
      Spalte := i;
  if Spalte < 0 then
  begin
    TextbausteinLesen(Suchtext, Art, Spalten, Zeilen);
    Exit;
  end;
  for i := Zeilen.Count - 1 downto 0 do
  begin
    Rest := Zeilen[i];
    Feld := '';
    for n := 0 to Spalte do
    begin
      Tab := Pos(#9, Rest);
      if Tab = 0 then
      begin
        Feld := Rest;
        Rest := '';
      end
      else
      begin
        Feld := Copy(Rest, 1, Tab - 1);
        Delete(Rest, 1, Tab);
      end;
    end;
    if (Trim(Feld) <> '') and (Feld <> Art) then
      Zeilen.Delete(i);
  end;
end;

procedure TSuchfenster.ListeLaden;
var
  Spalten, Zeilen, TeileZeile: TStringList;
  Spalte, Zeile: Integer;
  SatzE: TEinstellung;
  NeuE, SqlGing: Boolean;
  FehlerSql: string;
begin
  SatzE := Default(TEinstellung);
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  TeileZeile := TStringList.Create;
  try
    SqlGing := False;
    if EinstellungBereit(FQuelle, FBelegart, AktuellerBenutzer, SatzE, NeuE) and
       (Trim(SatzE.SqlText) <> '') and
       not SqlPasstZurQuelle(FQuelle, SatzE.SqlText) then
    begin
      SatzE.SqlText := StandardSql(FQuelle);
      EinstellungSpeichern(SatzE, FehlerSql);
    end;
    if EinstellungBereit(FQuelle, FBelegart, AktuellerBenutzer, SatzE, NeuE) and
       (Trim(SatzE.SqlText) <> '') then
    begin
      try
        PlanlosDB.AlleZeilen(SatzE.SqlText, nil, Spalten, Zeilen);
        SqlGing := True;
      except
        on E: Exception do
          ShowMessage('Die gespeicherte Abfrage gilt nicht. Es gilt die Vorgabe.' +
            LineEnding + E.Message);
      end;
    end;
    if SqlGing and (Trim(FFilter.Text) <> '') then
      ZeilenFiltern(Zeilen, FFilter.Text);
    if not SqlGing then
    begin
      if FKuerzel = 'projekt' then
        ProjektLesen(FFilter.Text, Spalten, Zeilen)
      else if FKuerzel = 'textbaustein' then
        TextbausteinLesen(FFilter.Text, FEinschraenkung, Spalten, Zeilen)
      else if FKuerzel = 'modulart' then
        ModulartLesen(FFilter.Text, Spalten, Zeilen)
      else if FKuerzel = 'benutzer' then
        BenutzerLesen(FFilter.Text, Spalten, Zeilen)
      else if Stammliste(FKuerzel) then
        StammLesen(FKuerzel, FFilter.Text, Spalten, Zeilen)
      else
        TrefferLesen(FKuerzel, FFilter.Text, Spalten, Zeilen);
    end;
    if (FKuerzel = 'textbaustein') and
       ((FEinschraenkung = 'Kopftext') or (FEinschraenkung = 'Fusstext')) then
      TextartFiltern(Spalten, Zeilen, FEinschraenkung, FFilter.Text);
    if Spalten.Count < 1 then
      Spalten.Add('id');
    FListe.ColCount := Spalten.Count;
    FListe.RowCount := Zeilen.Count + 1;
    for Spalte := 0 to Spalten.Count - 1 do
    begin
      FListe.Cells[Spalte, 0] := Spalten[Spalte];
      if Spalte = 0 then
        FListe.ColWidths[Spalte] := 50
      else
        FListe.ColWidths[Spalte] := 140;
    end;
    SetLength(FIds, Zeilen.Count);
    for Zeile := 0 to Zeilen.Count - 1 do
    begin
      Teile(Zeilen[Zeile], TeileZeile);
      if TeileZeile.Count > 0 then
        FIds[Zeile] := StrToInt64Def(TeileZeile[0], 0)
      else
        FIds[Zeile] := 0;
      for Spalte := 0 to Spalten.Count - 1 do
        if Spalte < TeileZeile.Count then
          FListe.Cells[Spalte, Zeile + 1] := TeileZeile[Spalte]
        else
          FListe.Cells[Spalte, Zeile + 1] := '';
    end;
    if Zeilen.Count = 0 then
    begin
      FListe.RowCount := 2;
      FAuswahl := 0;
    end
    else
    begin
      FListe.Row := 1;
      FAuswahl := 1;
    end;
    FSqlOrdnet := SqlGing and SqlHatOrder(SatzE.SqlText);
    if FKopfSort then
      ZeilenSortierenNach(FSortSpalte)
    else if FSqlOrdnet then
      FStatus.Caption := IntToStr(Length(FIds)) + ' Einträge · Reihenfolge aus der Abfrage'
    else if FSortManuell then
    begin
      ZeilenSortieren;
      FStatus.Caption := IntToStr(Length(FIds)) + ' Einträge · Sortierung: ' +
        SortierText;
    end
    else
      NachFeldSortieren(SatzE.Sortierung);
    KiKontextSetzen(Self, 'suche', FKuerzel + '#' + IntToStr(GewaehlteId));
    KnoepfeStellen;
  finally
    TeileZeile.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
end;

function TSuchfenster.GewaehlteId: Int64;
var
  Zeile: Integer;
begin
  Result := 0;
  Zeile := FListe.Row;
  if (Zeile < 1) or (Zeile > Length(FIds)) then
    Zeile := FAuswahl;
  if (Zeile < 1) or (Zeile > Length(FIds)) then
    Exit;
  Result := FIds[Zeile - 1];
end;

procedure TSuchfenster.WaehleId(Id: Int64);
var
  i: Integer;
begin
  for i := 0 to High(FIds) do
    if FIds[i] = Id then
    begin
      FListe.Row := i + 1;
      FAuswahl := i + 1;
      Exit;
    end;
end;

procedure TSuchfenster.UebernehmenNeueId(Id: Int64);
begin
  ListeLaden;
  WaehleId(Id);
end;

procedure TSuchfenster.SetzeFilter(const Suchtext: string);
begin
  FFilter.Text := Suchtext;
  ListeLaden;
end;

function TSuchfenster.EnthaeltText(const GesuchterText: string): Boolean;
var
  Spalte, Zeile: Integer;
begin
  Result := False;
  for Zeile := 1 to FListe.RowCount - 1 do
    for Spalte := 0 to FListe.ColCount - 1 do
      if Pos(GesuchterText, FListe.Cells[Spalte, Zeile]) > 0 then
        Exit(True);
end;

procedure TSuchfenster.KnopfKlick(Sender: TObject);
begin
  AktionAusfuehren(TButton(Sender).Hint);
end;

procedure TSuchfenster.ListeKlick(Sender: TObject);
begin
  if (FListe.Row >= 1) and (FListe.Row <= Length(FIds)) then
    FAuswahl := FListe.Row;
  KiKontextSetzen(Self, 'suche', FKuerzel + '#' + IntToStr(GewaehlteId));
  KnoepfeStellen;
end;

procedure TSuchfenster.ListeDoppel(Sender: TObject);
begin
  if FModal then
    AktionAusfuehren('uebernehmen')
  else
    AktionAusfuehren('aendern');
end;

procedure TSuchfenster.LeisteFest;
var
  ObenK: array[0..3] of TButton;
  ObenS: array[0..3] of TLabel;
  UntenK: array[0..1] of TButton;
  UntenS: array[0..1] of TLabel;
  Anzahl, Summe, Rand, Rahmen: Integer;

  procedure ObenDazu(Knopf: TButton; Schild: TLabel);
  begin
    if (Knopf = nil) or not Knopf.Visible then
    begin
      if Schild <> nil then
        Schild.Visible := False;
      Exit;
    end;
    Schild.Visible := True;
    ObenK[Anzahl] := Knopf;
    ObenS[Anzahl] := Schild;
    Inc(Anzahl);
  end;

begin
  FSortieren.Visible := False;
  FLabelSortieren.Visible := False;
  FExport.Visible := False;
  FImport.Visible := False;
  FLabelExport.Visible := False;
  FLabelImport.Visible := False;
  FAbbrechen.Visible := True;
  FAbbrechen.Caption := 'abbrechen';
  FLabelEsc.Visible := True;
  FLabelEsc.Caption := 'ESC';
  FEnde.Visible := True;
  FEnde.Caption := 'Übernehmen';
  FEnde.Hint := 'uebernehmen';
  FLabelEnde.Visible := True;
  FLabelEnde.Caption := 'Enter';
  Anzahl := 0;
  ObenDazu(FNeu, FLabelNeu);
  ObenDazu(FKopieren, FLabelKopieren);
  ObenDazu(FAendern, FLabelAendern);
  ObenDazu(FLoeschen, FLabelLoeschen);
  UntenK[0] := FAbbrechen;
  UntenS[0] := FLabelEsc;
  UntenK[1] := FEnde;
  UntenS[1] := FLabelEnde;
  FZweiZeilen := True;
  FOben.Visible := True;
  if FOben.Align <> alTop then
    FOben.Align := alTop;
  if FLeiste.Align <> alClient then
    FLeiste.Align := alClient;
  if FOben.Height < Scale96ToForm(36) then
    FOben.Height := Scale96ToForm(40);
  if Anzahl > 0 then
  begin
    KnopfgruppenRichten(FOben);
    KnopfgruppenRichten(FLeiste);
    ZweiZeilenLegen(FOben, FLeiste, Slice(ObenK, Anzahl), Slice(ObenS, Anzahl),
      UntenK, UntenS, nil, nil, nil, nil);
  end;
  FOben.BorderSpacing.Top := 0;
  FLeiste.BorderSpacing.Top := 0;
  Rand := Scale96ToForm(8);
  if FFuss.BorderSpacing.Top <> Rand then
    FFuss.BorderSpacing.Top := Rand;
  Summe := FOben.Height;
  if Summe < Scale96ToForm(36) then
    Summe := Scale96ToForm(40);
  if FFuss.Height <> FStatus.Height + Summe * 2 then
    FFuss.Height := FStatus.Height + Summe * 2;
  Rahmen := Width - ClientWidth;
  if Rahmen < 0 then
    Rahmen := 0;
  if Constraints.MinWidth < Scale96ToForm(420) + Rahmen then
    Constraints.MinWidth := Scale96ToForm(420) + Rahmen;
end;

procedure TSuchfenster.LeisteRichten(Sender: TObject);
var
  Mitte, ObenK, UntenK: array of TButton;
  MitteS, ObenS, UntenS: array of TLabel;
  i, Rest, Links, Breite, EndeBreite, Anzahl, Summe, Luecke, Rand, Spalt: Integer;
  Bedarf: array of Integer;
  Reihe, Listen, Rahmen, Mindestens: Integer;

  function TextPx(Control: TControl; const Text: string): Integer;
  var
    Bild: TBitmap;
  begin
    Bild := TBitmap.Create;
    try
      Bild.Canvas.Font := Control.Font;
      Result := Bild.Canvas.TextWidth(Text);
    finally
      Bild.Free;
    end;
  end;

  function GruppenBreite(Knopf: TButton; Schild: TLabel): Integer;
  var
    Soll, BedarfPx, SchildPx: Integer;
  begin
    Soll := Scale96ToForm(77);
    BedarfPx := TextPx(Knopf, Knopf.Caption) + Scale96ToForm(12);
    if Schild <> nil then
    begin
      SchildPx := TextPx(Schild, Schild.Caption) + Scale96ToForm(8);
      if SchildPx > BedarfPx then
        BedarfPx := SchildPx;
    end;
    if Soll < BedarfPx then
      Result := BedarfPx
    else
      Result := Soll;
  end;

  function ReiheBreite(const Knoepfe: array of TButton;
    const Schilder: array of TLabel): Integer;
  var
    n, Breit, Groesste, Letzte: Integer;
  begin
    if Length(Knoepfe) = 0 then
      Exit(0);
    Groesste := 0;
    Letzte := 0;
    for n := 0 to High(Knoepfe) do
    begin
      if n <= High(Schilder) then
        Breit := GruppenBreite(Knoepfe[n], Schilder[n])
      else
        Breit := GruppenBreite(Knoepfe[n], nil);
      if n = High(Knoepfe) then
        Letzte := Breit
      else if Breit > Groesste then
        Groesste := Breit;
    end;
    Result := Scale96ToForm(8) * 2 + Letzte;
    if High(Knoepfe) > 0 then
      Result := Result + High(Knoepfe) * (Groesste + Scale96ToForm(4));
  end;

  procedure Dazu(Knopf: TButton; Schild: TLabel);
  begin
    if (Knopf = nil) or not Knopf.Visible then
    begin
      if Schild <> nil then
        Schild.Visible := False;
      Exit;
    end;
    Schild.Visible := True;
    Anzahl := Length(Mitte);
    SetLength(Mitte, Anzahl + 1);
    SetLength(MitteS, Anzahl + 1);
    Mitte[Anzahl] := Knopf;
    MitteS[Anzahl] := Schild;
  end;

begin
  if FRichte or (FLeiste = nil) or (FEnde = nil) or (FOben = nil) then
    Exit;
  if FRichtZahl > 4 then
    Exit;
  Inc(FRichtZahl);
  FRichte := True;
  try
    if FesteListe(FKuerzel) or (FKuerzel = 'einheit') or (FKuerzel = 'artikel') or
       (FKuerzel = 'berechnungsart') or (FKuerzel = 'stuecklistengruppe') then
    begin
      LeisteFest;
      Exit;
    end;
    SetLength(Mitte, 0);
    SetLength(MitteS, 0);
    Dazu(FNeu, FLabelNeu);
    Dazu(FExport, FLabelExport);
    Dazu(FImport, FLabelImport);
    Dazu(FKopieren, FLabelKopieren);
    FSortieren.Visible := False;
    FLabelSortieren.Visible := False;
    Dazu(FAendern, FLabelAendern);
    Dazu(FLoeschen, FLabelLoeschen);
    FLabelNeu.Visible := FNeu.Visible;
    FLabelKopieren.Visible := FKopieren.Visible;
    FLabelAendern.Visible := FAendern.Visible;
    FLabelSortieren.Visible := FSortieren.Visible;
    FLabelLoeschen.Visible := FLoeschen.Visible;
    FLabelEnde.Visible := FEnde.Visible;
    Listen := FListe.BorderSpacing.Left + FListe.BorderSpacing.Right;
    for i := 0 to FListe.ColCount - 1 do
      Listen := Listen + FListe.ColWidths[i];
    if FListe.GridLineWidth > 0 then
      Listen := Listen + FListe.GridLineWidth * (FListe.ColCount + 1);
    SetLength(Bedarf, Length(Mitte) + 1);
    Summe := 0;
    for i := 0 to High(Mitte) do
    begin
      Bedarf[i] := GruppenBreite(Mitte[i], MitteS[i]);
      Summe := Summe + Bedarf[i];
    end;
    Bedarf[High(Bedarf)] := GruppenBreite(FEnde, FLabelEnde);
    Summe := Summe + Bedarf[High(Bedarf)];
    Reihe := Scale96ToForm(8) * 2 + Summe + Scale96ToForm(4) * High(Bedarf);
    FZweiZeilen := (FListe.ColCount > 0) and (Reihe > Listen) and
      (Length(Mitte) >= 1);
    if not FZweiZeilen then
    begin
      FAbbrechen.Visible := False;
      FLabelEsc.Visible := False;
      FOben.Visible := False;
      if FLeiste.Align <> alClient then
        FLeiste.Align := alClient;
      if FOben.BorderSpacing.Top <> 0 then
        FOben.BorderSpacing.Top := 0;
      EndeBreite := GruppenBreite(FEnde, FLabelEnde);
      if FEnde.Parent <> FLeiste then
        FEnde.Parent := FLeiste;
      if FLabelEnde.Parent <> FLeiste then
        FLabelEnde.Parent := FLeiste;
      TastenknopfPlatz(FEnde, FLabelEnde,
        FLeiste.ClientWidth - EndeBreite - Scale96ToForm(5), EndeBreite);
      Rest := FLeiste.ClientWidth - FEnde.Width - Scale96ToForm(10);
      if (Rest < 40) or (Length(Mitte) < 1) then
      begin
        KnopfgruppenRichten(FLeiste);
        Constraints.MinWidth := Scale96ToForm(280);
        Exit;
      end;
      if Summe - Bedarf[High(Bedarf)] > Rest then
        for i := 0 to High(Mitte) do
          Bedarf[i] := Bedarf[i] * Rest div (Summe - Bedarf[High(Bedarf)]);
      if Summe - Bedarf[High(Bedarf)] < Rest then
        Luecke := (Rest - (Summe - Bedarf[High(Bedarf)])) div Length(Mitte)
      else
        Luecke := 0;
      Links := Luecke div 2;
      for i := 0 to High(Mitte) do
      begin
        if Mitte[i].Parent <> FLeiste then
          Mitte[i].Parent := FLeiste;
        if MitteS[i].Parent <> FLeiste then
          MitteS[i].Parent := FLeiste;
        Breite := Bedarf[i];
        if Breite < Scale96ToForm(36) then
          Breite := Scale96ToForm(36);
        TastenknopfPlatz(Mitte[i], MitteS[i], Links, Breite);
        Links := Mitte[i].Left + Mitte[i].Width + Luecke;
      end;
      KnopfgruppenRichten(FLeiste);
      Rahmen := Width - ClientWidth;
      if Rahmen < 0 then
        Rahmen := 0;
      Constraints.MinWidth := Reihe + Rahmen;
      Exit;
    end;
    Anzahl := (Length(Mitte) + 2) div 2;
    if Anzahl < 1 then
      Anzahl := 1;
    if Anzahl > Length(Mitte) then
      Anzahl := Length(Mitte);
    SetLength(ObenK, Anzahl);
    SetLength(ObenS, Anzahl);
    for i := 0 to Anzahl - 1 do
    begin
      ObenK[i] := Mitte[i];
      ObenS[i] := MitteS[i];
    end;
    SetLength(UntenK, 1 + (Length(Mitte) - Anzahl) + 1);
    SetLength(UntenS, Length(UntenK));
    FAbbrechen.Visible := True;
    FLabelEsc.Visible := True;
    UntenK[0] := FAbbrechen;
    UntenS[0] := FLabelEsc;
    Spalt := 1;
    for i := Anzahl to High(Mitte) do
    begin
      UntenK[Spalt] := Mitte[i];
      UntenS[Spalt] := MitteS[i];
      Inc(Spalt);
    end;
    UntenK[High(UntenK)] := FEnde;
    UntenS[High(UntenS)] := FLabelEnde;
    FOben.Visible := True;
    if FOben.Align <> alTop then
      FOben.Align := alTop;
    if FLeiste.Align <> alClient then
      FLeiste.Align := alClient;
    if FOben.Height < Scale96ToForm(36) then
      FOben.Height := Scale96ToForm(40);
    Rand := ReiheBreite(ObenK, ObenS);
    if ReiheBreite(UntenK, UntenS) > Rand then
      Rand := ReiheBreite(UntenK, UntenS);
    Rahmen := Width - ClientWidth;
    if Rahmen < 0 then
      Rahmen := 0;
    Mindestens := Rand + Rahmen;
    if Constraints.MinWidth <> Mindestens then
      Constraints.MinWidth := Mindestens;
    KnopfgruppenRichten(FOben);
    KnopfgruppenRichten(FLeiste);
    ZweiZeilenLegen(FOben, FLeiste, ObenK, ObenS, UntenK, UntenS, nil, nil, nil, nil);
    FOben.BorderSpacing.Top := 0;
    FLeiste.BorderSpacing.Top := 0;
    Rand := Scale96ToForm(8);
    if FFuss.BorderSpacing.Top <> Rand then
      FFuss.BorderSpacing.Top := Rand;
    Summe := FOben.Height;
    if Summe < Scale96ToForm(36) then
      Summe := Scale96ToForm(40);
    if FFuss.Height <> FStatus.Height + Summe * 2 then
      FFuss.Height := FStatus.Height + Summe * 2;
  finally
    FRichte := False;
    Dec(FRichtZahl);
  end;
end;

procedure TSuchfenster.StandardBreite;
var
  Listen, Rahmen, Ziel: Integer;
  i: Integer;
begin
  if FGroesseFest or not FZweiZeilen or (FListe = nil) then
    Exit;
  Listen := FListe.BorderSpacing.Left + FListe.BorderSpacing.Right;
  for i := 0 to FListe.ColCount - 1 do
    Listen := Listen + FListe.ColWidths[i];
  if FListe.GridLineWidth > 0 then
    Listen := Listen + FListe.GridLineWidth * (FListe.ColCount + 1);
  Rahmen := Width - ClientWidth;
  if Rahmen < 0 then
    Rahmen := 0;
  Ziel := Listen + Rahmen;
  if Ziel < Constraints.MinWidth then
    Ziel := Constraints.MinWidth;
  if Width <> Ziel then
    Width := Ziel;
end;

function TSuchfenster.SpalteFuer(const Feld: string): Integer;
var
  i: Integer;
  Gesucht, Kopf: string;
begin
  Result := -1;
  Gesucht := LowerCase(Trim(Feld));
  if (Gesucht = '') or (FListe = nil) then
    Exit;
  for i := 0 to FListe.ColCount - 1 do
    if LowerCase(Trim(FListe.Cells[i, 0])) = Gesucht then
      Exit(i);
  if (Gesucht = 'name') or (Gesucht = 'nachname') or (Gesucht = 'bezeichnung') then
    for i := 0 to FListe.ColCount - 1 do
    begin
      Kopf := LowerCase(Trim(FListe.Cells[i, 0]));
      if (Kopf = 'name') or (Kopf = 'nachname') or (Kopf = 'bezeichnung') or
         (Pos('name', Kopf) > 0) then
        Exit(i);
    end;
end;

procedure TSuchfenster.NachFeldSortieren(const Feld: string);
var
  Spalte: Integer;
begin
  Spalte := SpalteFuer(Feld);
  if Spalte < 0 then
    Spalte := SpalteFuer('name');
  if Spalte < 0 then
    Spalte := 0;
  ZeilenSortierenNach(Spalte);
end;

procedure TSuchfenster.ZeilenSortierenNach(Spalte: Integer);
var
  i, j, c: Integer;
  Zelle: string;
  Id: Int64;

  function Kleiner(a, b: Integer): Boolean;
  var
    Vergleich: Integer;
  begin
    if Spalte <= 0 then
    begin
      if FIds[a - 1] < FIds[b - 1] then
        Vergleich := -1
      else if FIds[a - 1] > FIds[b - 1] then
        Vergleich := 1
      else
        Vergleich := 0;
    end
    else
      Vergleich := CompareText(FListe.Cells[Spalte, a], FListe.Cells[Spalte, b]);
    if Vergleich = 0 then
      Exit(False);
    if FSortAbwaerts then
      Result := Vergleich > 0
    else
      Result := Vergleich < 0;
  end;

begin
  if (FListe = nil) or (Length(FIds) < 2) then
    Exit;
  if Spalte >= FListe.ColCount then
    Spalte := 0;
  for i := 1 to Length(FIds) - 1 do
    for j := i + 1 to Length(FIds) do
      if Kleiner(j, i) then
      begin
        for c := 0 to FListe.ColCount - 1 do
        begin
          Zelle := FListe.Cells[c, i];
          FListe.Cells[c, i] := FListe.Cells[c, j];
          FListe.Cells[c, j] := Zelle;
        end;
        Id := FIds[i - 1];
        FIds[i - 1] := FIds[j - 1];
        FIds[j - 1] := Id;
      end;
  if Spalte <= 0 then
    FStatus.Caption := IntToStr(Length(FIds)) + ' Einträge · Sortierung: ID'
  else
    FStatus.Caption := IntToStr(Length(FIds)) + ' Einträge · Sortierung: ' +
      FListe.Cells[Spalte, 0];
  if FSortAbwaerts then
    FStatus.Caption := FStatus.Caption + ', absteigend'
  else
    FStatus.Caption := FStatus.Caption + ', aufsteigend';
end;

procedure TSuchfenster.KopfSortieren(Spalte: Integer);
begin
  if FListe = nil then
    Exit;
  if (Spalte < 0) or (Spalte >= FListe.ColCount) then
    Exit;
  if FKopfSort and (Spalte = FSortSpalte) then
    FSortAbwaerts := not FSortAbwaerts
  else
  begin
    FSortSpalte := Spalte;
    FSortAbwaerts := False;
  end;
  FKopfSort := True;
  ZeilenSortierenNach(FSortSpalte);
end;

procedure TSuchfenster.GitterRunter(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  KopfX := X;
  KopfY := Y;
end;

procedure TSuchfenster.GitterLos(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Spalte, Zeile: Integer;
begin
  if Button <> mbLeft then
    Exit;
  if (Abs(X - KopfX) > 4) or (Abs(Y - KopfY) > 4) then
    Exit;
  FListe.MouseToCell(X, Y, Spalte, Zeile);
  if Zeile = 0 then
    KopfSortieren(Spalte);
end;

procedure TSuchfenster.FokusSetzen;
var
  Wahl: string;
begin
  Wahl := ueinstellung.ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'startfokus');
  if (Wahl = 'liste') and (FListe <> nil) and FListe.Visible and
     (FListe.RowCount > FListe.FixedRows) and FListe.CanFocus then
    SicherFokus(FListe)
  else if (FFilter <> nil) and FFilter.CanFocus then
    SicherFokus(FFilter);
end;

procedure TSuchfenster.ZeilenSortieren;
var
  i, j, Spalte, Richtung, c: Integer;
  Zelle: string;
  Id: Int64;

  function Kleiner(a, b: Integer): Boolean;
  begin
    if FSortierung = 3 then
      Result := FIds[a - 1] < FIds[b - 1]
    else if Richtung < 0 then
      Result := CompareText(FListe.Cells[Spalte, a], FListe.Cells[Spalte, b]) > 0
    else
      Result := CompareText(FListe.Cells[Spalte, a], FListe.Cells[Spalte, b]) < 0;
  end;

begin
  if Length(FIds) < 2 then
    Exit;
  Richtung := 1;
  case FSortierung of
    1: begin
         Spalte := 1;
         Richtung := -1;
       end;
    2: Spalte := 2;
    3: Spalte := 0;
  else
    Spalte := 1;
  end;
  if Spalte >= FListe.ColCount then
    Spalte := 1;
  for i := 1 to Length(FIds) - 1 do
    for j := i + 1 to Length(FIds) do
      if Kleiner(j, i) then
      begin
        for c := 0 to FListe.ColCount - 1 do
        begin
          Zelle := FListe.Cells[c, i];
          FListe.Cells[c, i] := FListe.Cells[c, j];
          FListe.Cells[c, j] := Zelle;
        end;
        Id := FIds[i - 1];
        FIds[i - 1] := FIds[j - 1];
        FIds[j - 1] := Id;
      end;
end;

function TSuchfenster.SortierText: string;
var
  Spalte: Integer;
begin
  case FSortierung of
    1: Spalte := 1;
    2: Spalte := 2;
    3: Spalte := 0;
  else
    Spalte := 1;
  end;
  if (FListe = nil) or (Spalte >= FListe.ColCount) then
    Spalte := 0;
  if FListe <> nil then
    Result := FListe.Cells[Spalte, 0]
  else
    Result := '';
  if Result = '' then
    Result := 'Liste';
  if FSortierung = 1 then
    Result := Result + ', absteigend';
end;

procedure TSuchfenster.SetzeFunktionen(Neu, Kopieren, Aendern, Loeschen: Boolean);
begin
  FVorgabe := True;
  FNeuAn := Neu;
  FKopierenAn := Kopieren;
  FAendernAn := Aendern;
  FLoeschenAn := Loeschen;
  KnoepfeStellen;
end;

function TSuchfenster.VorgabeErlaubt(const Aktionsname: string): Boolean;
begin
  Result := True;
  if not FVorgabe then
    Exit;
  if Aktionsname = 'neu' then
    Result := FNeuAn
  else if Aktionsname = 'kopieren' then
    Result := FKopierenAn
  else if Aktionsname = 'aendern' then
    Result := FAendernAn
  else if Aktionsname = 'loeschen' then
    Result := FLoeschenAn;
end;

procedure TSuchfenster.KnoepfeStellen;
var
  Meldung: string;
  ZeileDa: Boolean;
begin
  if FNeu = nil then
    Exit;
  ZeileDa := GewaehlteId > 0;
  if FesteListe(FKuerzel) then
  begin
    FNeu.Visible := ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'neu') <>
      'unsichtbar';
    FNeu.Enabled := FNeu.Visible and
      (ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'neu') <> 'ausgegraut');
    FKopieren.Visible := ElementZustand(FQuelle, FBelegart, AktuellerBenutzer,
      'kopieren') <> 'unsichtbar';
    FKopieren.Enabled := ZeileDa and FKopieren.Visible and
      (ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'kopieren') <> 'ausgegraut');
    FAendern.Visible := ElementZustand(FQuelle, FBelegart, AktuellerBenutzer,
      'aendern') <> 'unsichtbar';
    FAendern.Enabled := ZeileDa and FAendern.Visible and
      (ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'aendern') <> 'ausgegraut');
    FLoeschen.Visible := ElementZustand(FQuelle, FBelegart, AktuellerBenutzer,
      'loeschen') <> 'unsichtbar';
    FLoeschen.Enabled := ZeileDa and FLoeschen.Visible and
      (ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'loeschen') <> 'ausgegraut');
    FSortieren.Visible := False;
    if FLabelSortieren <> nil then
      FLabelSortieren.Visible := False;
    Exit;
  end;
  FNeu.Visible := ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'neu') <> 'unsichtbar';
  FNeu.Enabled := VorgabeErlaubt('neu') and
    (ElementZustand(FQuelle, FBelegart, AktuellerBenutzer, 'neu') <> 'ausgegraut') and
    AktionZulaessig('maske', FKuerzel, 'neu', Meldung);
  FKopieren.Enabled := ZeileDa and VorgabeErlaubt('kopieren') and
    AktionZulaessig('maske', FKuerzel, 'kopieren', Meldung);
  FAendern.Enabled := ZeileDa and VorgabeErlaubt('aendern') and
    AktionZulaessig('maske', FKuerzel, 'aendern', Meldung);
  FLoeschen.Enabled := ZeileDa and VorgabeErlaubt('loeschen') and
    AktionZulaessig('maske', FKuerzel, 'loeschen', Meldung);
  FSortieren.Visible := False;
  if FLabelSortieren <> nil then
    FLabelSortieren.Visible := False;
  if FExport <> nil then
  begin
    FExport.Visible := FKuerzel = 'modulart';
    FImport.Visible := FKuerzel = 'modulart';
    FLabelExport.Visible := FExport.Visible;
    FLabelImport.Visible := FImport.Visible;
    FExport.Enabled := ZeileDa and AktionZulaessig('maske', FKuerzel, 'sehen', Meldung);
    FImport.Enabled := AktionZulaessig('maske', FKuerzel, 'neu', Meldung) or
      AktionZulaessig('maske', FKuerzel, 'aendern', Meldung);
  end;
end;

function BerechnungsartMaske(Id: Int64): Int64;
var
  Form: TForm;
  Name: TEdit;
  Hinweis: TLabel;
  Fehler: string;
  Neu: Int64;
begin
  Result := 0;
  Neu := Id;
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Berechnungsart';
    Form.Position := poScreenCenter;
    Form.BorderStyle := bsDialog;
    Form.Width := 420;
    Form.Height := 200;
    Hinweis := TLabel.Create(Form);
    Hinweis.Parent := Form;
    Hinweis.SetBounds(16, 8, 380, 32);
    Hinweis.AutoSize := False;
    Hinweis.WordWrap := True;
    Hinweis.Caption := QuelleHinweis(QBerechnungGruppe);
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 48, 80, 16);
      Caption := 'Name';
    end;
    Name := TEdit.Create(Form);
    Name.Parent := Form;
    Name.SetBounds(100, 44, 280, 22);
    if Id > 0 then
      Name.Text := StammBezeichnung('berechnungsart', Id);
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 120, 100, 26);
      Caption := 'abbrechen';
      Cancel := True;
      ModalResult := mrCancel;
    end;
    with TButton.Create(Form) do
    begin
      Parent := Form;
      Name := 'ButtonSpeichern';
      SetBounds(270, 120, 120, 26);
      Caption := 'speichern';
      Default := True;
      ModalResult := mrOk;
    end;
    if Form.ShowModal <> mrOk then
      Exit;
    if not BerechnungsartSchreiben(Neu, Name.Text, Fehler) then
    begin
      ShowMessage(Fehler);
      Exit;
    end;
    Result := Neu;
  finally
    Form.Free;
  end;
end;

function TSuchfenster.StammAktion(const Aktionsname: string): Boolean;
var
  Id: Int64;
  Meldung, Fehler: string;
begin
  Result := (Aktionsname = 'neu') or (Aktionsname = 'aendern') or
    (Aktionsname = 'kopieren') or (Aktionsname = 'loeschen');
  if not Result then
    Exit;
  if FKuerzel = 'benutzer' then
  begin
    ShowMessage('Diese Liste wird nur zum Aussuchen benutzt.');
    Exit;
  end;
  if FKuerzel = 'berechnungsart' then
  begin
    if not AktionZulaessig('maske', FKuerzel, Aktionsname, Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    if Aktionsname = 'neu' then
      Id := BerechnungsartMaske(0)
    else if Aktionsname = 'aendern' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      Id := BerechnungsartMaske(Id);
    end
    else if Aktionsname = 'kopieren' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      Id := BerechnungsartKopieren(Id, Fehler);
      if Id = 0 then
        ShowMessage(Fehler);
    end
    else
    begin
      Id := GewaehlteId;
      if Id = 0 then
        Exit;
      if MessageDlg('Berechnungsart Nr. ' + IntToStr(Id) + ' löschen?',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;
      if BerechnungsartLoeschen(Id, Fehler) then
        ListeLaden
      else
        ShowMessage(Fehler);
      Exit;
    end;
    if Id > 0 then
      UebernehmenNeueId(Id);
    Exit;
  end;
  if FKuerzel = 'modulart' then
  begin
    if not AktionZulaessig('maske', FKuerzel, Aktionsname, Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    if Aktionsname = 'neu' then
      Id := BelegartBearbeiten(0)
    else if Aktionsname = 'aendern' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      Id := BelegartBearbeiten(Id);
    end
    else if Aktionsname = 'kopieren' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      Id := BelegartEinstellungKopieren(Id, Fehler);
      if Id = 0 then
      begin
        ShowMessage(Fehler);
        Exit;
      end;
    end
    else
    begin
      Id := GewaehlteId;
      if Id = 0 then
        Exit;
      if MessageDlg('Belegart Nr. ' + IntToStr(Id) + ' löschen?',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;
      if BelegartEinstellungLoeschen(Id, Fehler) then
      begin
        ListeLaden;
        if Assigned(NachSchluss) then
          NachSchluss(Self);
      end
      else
        ShowMessage(Fehler);
      Exit;
    end;
    if Id > 0 then
    begin
      UebernehmenNeueId(Id);
      if Assigned(NachSchluss) then
        NachSchluss(Self);
    end;
    Exit;
  end;
  if (FKuerzel = 'projekt') or (FKuerzel = 'textbaustein') then
  begin
    if not AktionZulaessig('maske', FKuerzel, Aktionsname, Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    if Aktionsname = 'neu' then
    begin
      if FKuerzel = 'projekt' then
        Id := ProjektBearbeiten(0)
      else
        Id := TextbausteinBearbeiten(0, FEinschraenkung);
    end
    else if Aktionsname = 'aendern' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      if FKuerzel = 'projekt' then
        Id := ProjektBearbeiten(Id)
      else
        Id := TextbausteinBearbeiten(Id);
      if Id = 0 then
        Exit;
    end
    else if Aktionsname = 'kopieren' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      if FKuerzel = 'projekt' then
        Id := ProjektKopieren(Id, Fehler)
      else
        Id := TextbausteinKopieren(Id, Fehler);
      if Id = 0 then
      begin
        ShowMessage(Fehler);
        Exit;
      end;
    end
    else
    begin
      Id := GewaehlteId;
      if Id = 0 then
        Exit;
      if MessageDlg('Datensatz Nr. ' + IntToStr(Id) + ' löschen?',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;
      if FKuerzel = 'projekt' then
      begin
        if ProjektLoeschen(Id, Fehler) then
          ListeLaden
        else
          ShowMessage(Fehler);
      end
      else if TextbausteinLoeschen(Id, Fehler) then
        ListeLaden
      else
        ShowMessage(Fehler);
      Exit;
    end;
    if Id > 0 then
      UebernehmenNeueId(Id);
    Exit;
  end;
  if FKuerzel = 'stuecklistengruppe' then
  begin
    if not AktionZulaessig('maske', FKuerzel, Aktionsname, Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    if Aktionsname = 'neu' then
      Id := StueckgruppenFensterZeigen(0)
    else if Aktionsname = 'aendern' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      if StueckgruppenFensterZeigen(Id) = 0 then
        Exit;
    end
    else if Aktionsname = 'kopieren' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      Id := StueckgruppeKopieren(Id, Fehler);
      if Id = 0 then
      begin
        ShowMessage(Fehler);
        Exit;
      end;
    end
    else
    begin
      Id := GewaehlteId;
      if Id = 0 then
        Exit;
      if MessageDlg('Datensatz Nr. ' + IntToStr(Id) + ' löschen?',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;
      if not StueckgruppeLoeschen(Id, Fehler) then
        ShowMessage(Fehler)
      else
        ListeLaden;
      Exit;
    end;
    if Id > 0 then
      UebernehmenNeueId(Id);
    Exit;
  end;
  if NachschlageArt(FKuerzel) then
  begin
    if not AktionZulaessig('maske', FKuerzel, Aktionsname, Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    if Aktionsname = 'neu' then
      Id := NachschlageBearbeiten(FKuerzel, 0)
    else if Aktionsname = 'aendern' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      if NachschlageBearbeiten(FKuerzel, Id) = 0 then
        Exit;
    end
    else if Aktionsname = 'kopieren' then
    begin
      Id := GewaehlteId;
      if Id = 0 then
      begin
        ShowMessage('Bitte zuerst eine Zeile auswählen.');
        Exit;
      end;
      Id := NachschlageKopieren(Id, Fehler);
      if Id = 0 then
      begin
        ShowMessage(Fehler);
        Exit;
      end;
    end
    else
    begin
      Id := GewaehlteId;
      if Id = 0 then
        Exit;
      if MessageDlg('Datensatz Nr. ' + IntToStr(Id) + ' löschen?',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;
      if not NachschlageLoeschen(Id, Fehler) then
        ShowMessage(Fehler)
      else
        ListeLaden;
      Exit;
    end;
    if Id > 0 then
      UebernehmenNeueId(Id);
    Exit;
  end;
  if not AktionZulaessig('maske', FKuerzel, Aktionsname, Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  if Aktionsname = 'neu' then
  begin
    if FKuerzel = 'artikel' then
      Id := ArtikelBearbeiten(0)
    else
      Id := GruppeBearbeiten(0);
    if Id > 0 then
      UebernehmenNeueId(Id);
  end
  else if Aktionsname = 'aendern' then
  begin
    Id := GewaehlteId;
    if Id = 0 then
      ShowMessage('Bitte zuerst eine Zeile auswählen.')
    else if FKuerzel = 'artikel' then
    begin
      if ArtikelBearbeiten(Id) > 0 then
        UebernehmenNeueId(Id);
    end
    else if GruppeBearbeiten(Id) > 0 then
      UebernehmenNeueId(Id);
  end
  else if Aktionsname = 'kopieren' then
  begin
    Id := GewaehlteId;
    if Id = 0 then
    begin
      ShowMessage('Bitte zuerst eine Zeile auswählen.');
      Exit;
    end;
    if FKuerzel = 'artikel' then
      Id := ArtikelKopieren(Id, Fehler)
    else
      Id := GruppeKopieren(Id, Fehler);
    if Id = 0 then
      ShowMessage(Fehler)
    else
      UebernehmenNeueId(Id);
  end
  else
  begin
    Id := GewaehlteId;
    if Id = 0 then
      Exit;
    if MessageDlg('Datensatz Nr. ' + IntToStr(Id) + ' löschen?',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    if FKuerzel = 'artikel' then
    begin
      if ArtikelLoeschen(Id, Fehler) then
        ListeLaden
      else
        ShowMessage(Fehler);
    end
    else if GruppeLoeschen(Id, Fehler) then
      ListeLaden
    else
      ShowMessage(Fehler);
  end;
end;

function BelegartFrageZeigen(const Zusammenfassung, Bezeichnung, Kuerzel: string;
  Konflikt: Boolean; var NeuerName, NeuesKuerzel: string): TBelegartWahl;
var
  Form: TForm;
  Text: TLabel;
  NameFeld, KuerzelFeld: TEdit;
  Ersetzen, Kopie, Weiter, Abbruch: TButton;
begin
  Result := bwAbbrechen;
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Belegart importieren';
    Form.Position := poScreenCenter;
    Form.Width := 460;
    Form.Height := 280;
    Form.BorderStyle := bsDialog;
    Text := TLabel.Create(Form);
    Text.Parent := Form;
    Text.Left := 16;
    Text.Top := 16;
    Text.Width := 420;
    Text.Height := 80;
    Text.AutoSize := False;
    Text.WordWrap := True;
    Text.Caption := Zusammenfassung;
    if not Konflikt then
    begin
      Weiter := TButton.Create(Form);
      Weiter.Parent := Form;
      Weiter.Caption := 'importieren';
      Weiter.SetBounds(16, 200, 120, 25);
      Weiter.ModalResult := mrOk;
      Abbruch := TButton.Create(Form);
      Abbruch.Parent := Form;
      Abbruch.Caption := 'abbrechen';
      Abbruch.SetBounds(148, 200, 120, 25);
      Abbruch.ModalResult := mrCancel;
      Form.ActiveControl := Weiter;
      if Form.ShowModal = mrOk then
        Result := bwNeu;
    end
    else
    begin
      Text.Caption := Zusammenfassung + LineEnding + LineEnding +
        'Diese Belegart gibt es schon. Ersetzen behält die nächste Nummer.';
      NameFeld := TEdit.Create(Form);
      NameFeld.Parent := Form;
      NameFeld.Text := NeuerName;
      NameFeld.SetBounds(16, 120, 200, 23);
      KuerzelFeld := TEdit.Create(Form);
      KuerzelFeld.Parent := Form;
      KuerzelFeld.Text := NeuesKuerzel;
      KuerzelFeld.SetBounds(228, 120, 200, 23);
      Ersetzen := TButton.Create(Form);
      Ersetzen.Parent := Form;
      Ersetzen.Caption := 'ersetzen';
      Ersetzen.SetBounds(16, 200, 120, 25);
      Ersetzen.ModalResult := mrOk;
      Kopie := TButton.Create(Form);
      Kopie.Parent := Form;
      Kopie.Caption := 'als Kopie anlegen';
      Kopie.SetBounds(148, 200, 150, 25);
      Kopie.ModalResult := mrYes;
      Abbruch := TButton.Create(Form);
      Abbruch.Parent := Form;
      Abbruch.Caption := 'abbrechen';
      Abbruch.SetBounds(310, 200, 120, 25);
      Abbruch.ModalResult := mrCancel;
      Form.ActiveControl := Ersetzen;
      case Form.ShowModal of
        mrOk: Result := bwErsetzen;
        mrYes:
          begin
            NeuerName := Trim(NameFeld.Text);
            NeuesKuerzel := Trim(KuerzelFeld.Text);
            Result := bwKopie;
          end;
      end;
    end;
  finally
    Form.Free;
  end;
end;

procedure TSuchfenster.BelegartExportKlick;
var
  Dialog: TSaveDialog;
  Parameter: TStringList;
  Fehler, Kuerzel: string;
begin
  if GewaehlteId <= 0 then
  begin
    ShowMessage('Bitte zuerst eine Belegart auswählen.');
    Exit;
  end;
  Parameter := TStringList.Create;
  Dialog := TSaveDialog.Create(Self);
  try
    Parameter.Values['id'] := IntToStr(GewaehlteId);
    Kuerzel := PlanlosDB.SkalarMit('SELECT kuerzel FROM modulart WHERE id = :id', Parameter);
    Dialog.Title := 'Belegart exportieren';
    Dialog.Filter := 'Belegart (*.planlos-belegart)|*.planlos-belegart|Alle Dateien|*.*';
    Dialog.FileName := Kuerzel + '.planlos-belegart';
    Dialog.DefaultExt := 'planlos-belegart';
    Dialog.Options := Dialog.Options + [ofOverwritePrompt];
    if not Dialog.Execute then
      Exit;
    if BelegartExportieren(GewaehlteId, Dialog.FileName, Fehler) then
      ShowMessage('Die Belegart liegt in der Datei ' + ExtractFileName(Dialog.FileName) + '.')
    else
      ShowMessage(Fehler);
  finally
    Dialog.Free;
    Parameter.Free;
  end;
end;

procedure TSuchfenster.BelegartImportKlick;
var
  Dialog: TOpenDialog;
  Fehler: string;
begin
  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Title := 'Belegart importieren';
    Dialog.Filter := 'Belegart (*.planlos-belegart)|*.planlos-belegart|Alle Dateien|*.*';
    if not Dialog.Execute then
      Exit;
    if BelegartImportieren(Dialog.FileName, @BelegartFrageZeigen, Fehler) then
    begin
      ListeLaden;
      if Assigned(NachSchluss) then
        NachSchluss(Self);
      ShowMessage('Die Belegart wurde übernommen.');
    end
    else if Fehler <> 'Der Import wurde abgebrochen.' then
      ShowMessage(Fehler);
  finally
    Dialog.Free;
  end;
end;

procedure TSuchfenster.AktionAusfuehren(const Aktionsname: string);
var
  Id: Int64;
  Meldung: string;
begin
  if not VorgabeErlaubt(Aktionsname) then
  begin
    ShowMessage('Diese Funktion ist in diesem Fenster ausgeschaltet.');
    Exit;
  end;
  if Stammliste(FKuerzel) and StammAktion(Aktionsname) then
    Exit;
  if Aktionsname = 'hilfe' then
    ShowMessage(
      'Suche in der Maske ' + FBezeichnung + '.' + LineEnding +
      'Dies ist dasselbe Fenster für Kunde, Lieferant, Kontakt und Mitarbeiter.' +
      LineEnding + 'Die Maske filtert die Adressart und blendet die Spalten.' +
      LineEnding + 'F2 legt einen neuen Satz an. Ein Klick auf den Spaltenkopf sortiert.' +
      LineEnding + 'Ein Doppelklick übernimmt die Zeile, F10 schließt.')
  else if Aktionsname = 'neu' then
  begin
    if not AktionZulaessig('maske', FKuerzel, 'neu', Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    Id := AdresseEingeben(FKuerzel, 0);
    if Id > 0 then
      UebernehmenNeueId(Id);
  end
  else if Aktionsname = 'kopieren' then
  begin
    if not AktionZulaessig('maske', FKuerzel, 'kopieren', Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    Id := GewaehlteId;
    if Id = 0 then
    begin
      ShowMessage('Bitte zuerst eine Zeile auswählen.');
      Exit;
    end;
    Id := AdresseKopieren(FKuerzel, Id, Meldung);
    if Id = 0 then
      ShowMessage(Meldung)
    else
      UebernehmenNeueId(Id);
  end
  else if Aktionsname = 'aendern' then
  begin
    if not AktionZulaessig('maske', FKuerzel, 'aendern', Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    Id := GewaehlteId;
    if Id = 0 then
      ShowMessage('Bitte zuerst eine Zeile auswählen.')
    else
    begin
      Id := AdresseEingeben(FKuerzel, Id);
      if Id > 0 then
        UebernehmenNeueId(Id);
    end;
  end
    else if Aktionsname = 'sortieren' then
  begin
    if FSqlOrdnet then
      ShowMessage('Die Reihenfolge steht in der Abfrage (ORDER BY).')
    else
    begin
      FSortManuell := True;
      FSortierung := (FSortierung + 1) mod 4;
      ListeLaden;
    end;
  end
  else if Aktionsname = 'loeschen' then
  begin
    if not AktionZulaessig('maske', FKuerzel, 'loeschen', Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
    Id := GewaehlteId;
    if Id = 0 then
      Exit;
    if Id = AngemeldeterMitarbeiter then
    begin
      ShowMessage('Der angemeldete Mitarbeiter kann nicht gelöscht werden.');
      Exit;
    end;
    if MessageDlg('Datensatz Nr. ' + IntToStr(Id) + ' löschen?',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    if AdresseLoeschen(FKuerzel, Id) then
      ListeLaden
    else
      ShowMessage('Der Datensatz konnte nicht gelöscht werden.');
  end
  else if Aktionsname = 'uebernehmen' then
  begin
    Id := GewaehlteId;
    if Id = 0 then
    begin
      ShowMessage('Bitte zuerst eine Zeile auswählen.');
      Exit;
    end;
    FStatus.Caption := 'Ausgewählt: Nr. ' + IntToStr(Id);
    if FModal then
      ModalResult := mrOk;
  end
  else if Aktionsname = 'schliessen' then
  begin
    if FModal then
      ModalResult := mrCancel
    else
      Close;
  end
  else if Aktionsname = 'exportieren' then
    BelegartExportKlick
  else if Aktionsname = 'importieren' then
    BelegartImportKlick;
end;

procedure TSuchfenster.TasteGedrueckt(Sender: TObject; Ebene, Taste: Integer);
var
  Aktionsname: string;
  Erlaubt: Boolean;
begin
  if not TasteFinden(FTastenInfo, Ebene, Taste, Aktionsname, Erlaubt) then
    Exit;
  if Erlaubt then
    AktionAusfuehren(Aktionsname);
end;

procedure TSuchfenster.FilterTaste(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    ListeLaden;
    Key := 0;
  end;
end;

procedure TSuchfenster.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (FFilter <> nil) and FFilter.Focused and (Key = VK_RETURN) then
    Exit;
  if Key = VK_ESCAPE then
  begin
    AktionAusfuehren('schliessen');
    Key := 0;
    Exit;
  end;
  if (Key = VK_RETURN) and (FModal or FesteListe(FKuerzel)) then
  begin
    AktionAusfuehren('uebernehmen');
    Key := 0;
    Exit;
  end;
  if (Key = VK_F3) and (FExport <> nil) and FExport.Visible then
  begin
    AktionAusfuehren('exportieren');
    Key := 0;
    Exit;
  end;
  if (Key = VK_F4) and (FImport <> nil) and FImport.Visible then
  begin
    AktionAusfuehren('importieren');
    Key := 0;
    Exit;
  end;
  if Key = VK_F10 then
  begin
    if FModal then
      AktionAusfuehren('uebernehmen')
    else
      AktionAusfuehren('schliessen');
    Key := 0;
    Exit;
  end;
  if Key = VK_F12 then
  begin
    Key := 0;
    Exit;
  end;
  if (Key >= VK_F1) and (Key <= VK_F12) then
  begin
    AlleLeistenNachziehen;
    TasteGedrueckt(Self, AktuelleEbene, Key - VK_F1 + 1);
    Key := 0;
  end;
end;

end.
