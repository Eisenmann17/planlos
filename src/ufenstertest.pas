unit ufenstertest;

{ Fenster-Selbsttest. Öffnet die wichtigen Fenster nur zum Ansehen,
  prüft Lage, Überlappung, Schriftfarbe und die vereinbarten Leisten
  und schreibt nichts in die Datenbank.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

procedure FensterTestDurchfuehren;

implementation

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Buttons, ExtCtrls, Graphics,
  ComCtrls, Dialogs,
  udatenbank, ubenutzer, ueinstellung, ufensterdaten, ufensterprobe, ufenster,
  uki, umaske, usuche, ueingabe, uartikelfenster, uartikelgruppe,
  unachschlagefenster, ubeleg, ubelegfenster, ustuecklistefenster, uartikelwahl,
  upostfachfenster, ukifenster, ueinstellfenster, ufenstereinstellung,
  ufensterliste, umodulartfenster;

const
  Toleranz = 2;

type
  TFensterArt = (faNormal, faListe, faEinstellung);

var
  BerichtFund: TStringList;
  BerichtOk: TStringList;
  AktuellerName: string;
  AktuelleArt: TFensterArt;
  Geprueft: Integer;
  OhneBefund: Integer;
  FundZahl: Integer;
  FensterFund: Integer;

function FarbeVon(Farbe: TColor; Vorgabe: TColor): TColor;
begin
  if (Farbe = clDefault) or (Farbe = clNone) then
    Result := ColorToRGB(Vorgabe)
  else
    Result := ColorToRGB(Farbe);
end;

function HintergrundVon(Kontrolle: TControl): TColor;
var
  Lauf: TWinControl;
begin
  if Kontrolle is TLabel then
  begin
    if not TLabel(Kontrolle).Transparent then
      Exit(FarbeVon(TLabel(Kontrolle).Color, clBtnFace));
  end
  else if Kontrolle is TWinControl then
    Exit(FarbeVon(TWinControl(Kontrolle).Color, clBtnFace));
  Lauf := Kontrolle.Parent;
  while Lauf <> nil do
  begin
    if Lauf.Color <> clDefault then
      Exit(FarbeVon(Lauf.Color, clBtnFace));
    Lauf := Lauf.Parent;
  end;
  Result := ColorToRGB(clBtnFace);
end;

function SchriftVon(Kontrolle: TControl): TColor;
begin
  if Kontrolle is TLabel then
  begin
    if TLabel(Kontrolle).ParentFont and (Kontrolle.Parent <> nil) then
      Result := FarbeVon(Kontrolle.Parent.Font.Color, clWindowText)
    else
      Result := FarbeVon(TLabel(Kontrolle).Font.Color, clWindowText);
  end
  else
    Result := FarbeVon(Kontrolle.Font.Color, clWindowText);
end;

function SichtbarDa(Kontrolle: TControl): Boolean;
var
  Lauf: TControl;
begin
  Result := False;
  if Kontrolle = nil then
    Exit;
  Lauf := Kontrolle;
  while Lauf <> nil do
  begin
    if not Lauf.Visible then
      Exit;
    if (Lauf is TTabSheet) and (TTabSheet(Lauf).PageControl <> nil) and
       (TTabSheet(Lauf).PageControl.ActivePage <> Lauf) then
      Exit;
    Lauf := Lauf.Parent;
  end;
  Result := True;
end;

function IstKnopf(Kontrolle: TControl): Boolean;
begin
  Result := (Kontrolle is TButton) or (Kontrolle is TBitBtn) or
    (Kontrolle is TSpeedButton);
end;

function IstFeld(Kontrolle: TControl): Boolean;
begin
  Result := (Kontrolle is TEdit) or (Kontrolle is TMemo) or
    (Kontrolle is TComboBox);
end;

function InRollbereich(Kontrolle: TControl): Boolean;
var
  Lauf: TWinControl;
begin
  Lauf := Kontrolle.Parent;
  while Lauf <> nil do
  begin
    if Lauf is TScrollingWinControl then
      Exit(True);
    Lauf := Lauf.Parent;
  end;
  Result := False;
end;

function NameVon(Kontrolle: TControl): string;
begin
  if Kontrolle.Name <> '' then
    Result := Kontrolle.Name
  else if Kontrolle is TButton then
    Result := 'Knopf ' + TButton(Kontrolle).Caption
  else if Kontrolle is TLabel then
    Result := 'Schild ' + TLabel(Kontrolle).Caption
  else
    Result := Kontrolle.ClassName;
end;

procedure Fund(const Text: string);
begin
  BerichtFund.Add('  - ' + Text);
  Inc(FensterFund);
  Inc(FundZahl);
end;

procedure KinderSammeln(Eltern: TWinControl; Ziel: TList);
var
  i: Integer;
begin
  for i := 0 to Eltern.ControlCount - 1 do
  begin
    Ziel.Add(Eltern.Controls[i]);
    if Eltern.Controls[i] is TWinControl then
      KinderSammeln(TWinControl(Eltern.Controls[i]), Ziel);
  end;
end;

procedure SchnittPruefen(Formular: TCustomForm; Kontrolle: TControl);
var
  P: TPoint;
  Rechts, Unten: Integer;
begin
  if not SichtbarDa(Kontrolle) then
    Exit;
  if not (IstKnopf(Kontrolle) or IstFeld(Kontrolle)) then
    Exit;
  if InRollbereich(Kontrolle) then
    Exit;
  if Kontrolle.Parent <> nil then
  begin
    if Kontrolle.Left + Kontrolle.Width > Kontrolle.Parent.ClientWidth + Toleranz then
      Fund(NameVon(Kontrolle) + ' ragt rechts über den Behälter hinaus.');
    if Kontrolle.Top + Kontrolle.Height > Kontrolle.Parent.ClientHeight + Toleranz then
      Fund(NameVon(Kontrolle) + ' ragt unten über den Behälter hinaus.');
    if Kontrolle.Left < -Toleranz then
      Fund(NameVon(Kontrolle) + ' ragt links über den Behälter hinaus.');
    if Kontrolle.Top < -Toleranz then
      Fund(NameVon(Kontrolle) + ' ragt oben über den Behälter hinaus.');
  end;
  P := Kontrolle.Parent.ClientToScreen(Point(Kontrolle.Left, Kontrolle.Top));
  P := Formular.ScreenToClient(P);
  Rechts := P.X + Kontrolle.Width;
  Unten := P.Y + Kontrolle.Height;
  if Rechts > Formular.ClientWidth + Toleranz then
    Fund(NameVon(Kontrolle) + ' ragt rechts über das Fenster hinaus.');
  if Unten > Formular.ClientHeight + Toleranz then
    Fund(NameVon(Kontrolle) + ' ragt unten über das Fenster hinaus.');
end;

procedure UeberlappPruefen(A, B: TControl);
var
  Links, Rechts, Oben, Unten, Breite, Hoehe: Integer;
begin
  if (A.Parent <> B.Parent) or (A = B) then
    Exit;
  if not SichtbarDa(A) or not SichtbarDa(B) then
    Exit;
  if not ((IstKnopf(A) and IstKnopf(B)) or ((A is TLabel) and (B is TLabel))) then
    Exit;
  Links := A.Left;
  if B.Left > Links then
    Links := B.Left;
  Rechts := A.Left + A.Width;
  if B.Left + B.Width < Rechts then
    Rechts := B.Left + B.Width;
  Oben := A.Top;
  if B.Top > Oben then
    Oben := B.Top;
  Unten := A.Top + A.Height;
  if B.Top + B.Height < Unten then
    Unten := B.Top + B.Height;
  Breite := Rechts - Links;
  Hoehe := Unten - Oben;
  if (Breite > Toleranz) and (Hoehe > Toleranz) then
    Fund(NameVon(A) + ' überlappt ' + NameVon(B) + '.');
end;

procedure FarbePruefen(Kontrolle: TControl);
var
  Schrift, Grund: TColor;
begin
  if not (Kontrolle is TLabel) or not SichtbarDa(Kontrolle) then
    Exit;
  if Trim(TLabel(Kontrolle).Caption) = '' then
    Exit;
  Schrift := SchriftVon(Kontrolle);
  Grund := HintergrundVon(Kontrolle);
  if Schrift = Grund then
    Fund(NameVon(Kontrolle) + ' hat dieselbe Schriftfarbe wie der Hintergrund.');
end;

function KnopfMit(Liste: TList; const Text: string): TButton;
var
  i: Integer;
  Knopf: TButton;
begin
  Result := nil;
  for i := 0 to Liste.Count - 1 do
    if TObject(Liste[i]) is TButton then
    begin
      Knopf := TButton(Liste[i]);
      if SichtbarDa(Knopf) and (CompareText(Trim(Knopf.Caption), Text) = 0) then
        Exit(Knopf);
    end;
end;

function SchildMit(Liste: TList; const Text: string): TLabel;
var
  i: Integer;
  Schild: TLabel;
begin
  Result := nil;
  for i := 0 to Liste.Count - 1 do
    if TObject(Liste[i]) is TLabel then
    begin
      Schild := TLabel(Liste[i]);
      if SichtbarDa(Schild) and (CompareText(Trim(Schild.Caption), Text) = 0) then
        Exit(Schild);
    end;
end;

function ImFenster(Formular: TCustomForm; Kontrolle: TControl): Boolean;
var
  P: TPoint;
begin
  Result := False;
  if (Kontrolle = nil) or (Kontrolle.Parent = nil) then
    Exit;
  P := Kontrolle.Parent.ClientToScreen(Point(Kontrolle.Left, Kontrolle.Top));
  P := Formular.ScreenToClient(P);
  Result := (P.X >= -Toleranz) and (P.Y >= -Toleranz) and
    (P.X + Kontrolle.Width <= Formular.ClientWidth + Toleranz) and
    (P.Y + Kontrolle.Height <= Formular.ClientHeight + Toleranz);
end;

procedure EinstellRegel(Formular: TCustomForm; Liste: TList);
var
  Abbrechen, Speichern: TButton;
  Esc, F10: TLabel;

  procedure Paar(Knopf: TButton; Schild: TLabel; const KnopfText, SchildText: string;
    LinksSeite: Boolean);
  begin
    if Knopf = nil then
    begin
      Fund('Der Knopf ' + KnopfText + ' fehlt.');
      Exit;
    end;
    if Schild = nil then
    begin
      Fund('Das Schild ' + SchildText + ' fehlt.');
      Exit;
    end;
    if not ImFenster(Formular, Knopf) then
      Fund('Der Knopf ' + KnopfText + ' liegt nicht im sichtbaren Bereich.');
    if not ImFenster(Formular, Schild) then
      Fund('Das Schild ' + SchildText + ' liegt nicht im sichtbaren Bereich.');
    if Schild.Top + Schild.Height > Knopf.Top + Toleranz then
      Fund('Das Schild ' + SchildText + ' steht nicht über ' + KnopfText + '.');
    if SchriftVon(Schild) = HintergrundVon(Schild) then
      Fund('Das Schild ' + SchildText + ' ist farblich nicht lesbar.');
    if LinksSeite and (Knopf.Left > Formular.ClientWidth div 2) then
      Fund('Der Knopf abbrechen steht nicht unten links.');
    if (not LinksSeite) and (Knopf.Left + Knopf.Width < Formular.ClientWidth div 2) then
      Fund('Der Knopf speichern steht nicht unten rechts.');
  end;

begin
  Abbrechen := KnopfMit(Liste, 'abbrechen');
  Speichern := KnopfMit(Liste, 'speichern');
  Esc := SchildMit(Liste, 'ESC');
  F10 := SchildMit(Liste, 'F10');
  Paar(Abbrechen, Esc, 'abbrechen', 'ESC', True);
  Paar(Speichern, F10, 'speichern', 'F10', False);
end;

procedure ListenRegel(Liste: TList);
var
  Loeschen, Abbrechen: TButton;
  F8: TLabel;
begin
  Loeschen := KnopfMit(Liste, 'löschen');
  if Loeschen = nil then
    Loeschen := KnopfMit(Liste, 'Löschen');
  Abbrechen := KnopfMit(Liste, 'abbrechen');
  F8 := SchildMit(Liste, 'F8');
  if Loeschen = nil then
  begin
    Fund('Der Knopf löschen fehlt.');
    Exit;
  end;
  if F8 = nil then
    Fund('Das Schild F8 zu löschen fehlt.');
  if Abbrechen <> nil then
  begin
    if Loeschen.ClientToScreen(Point(0, 0)).Y >=
       Abbrechen.ClientToScreen(Point(0, 0)).Y - Toleranz then
      Fund('löschen steht nicht in der oberen Reihe.');
  end;
end;

procedure MikrofonRegel(Liste: TList);
var
  i: Integer;
  HatZeile, HatMikro: Boolean;
  Feld: TEdit;
begin
  HatZeile := False;
  HatMikro := False;
  for i := 0 to Liste.Count - 1 do
  begin
    if TObject(Liste[i]) is TButton then
      if SichtbarDa(TButton(Liste[i])) and
         (TButton(Liste[i]).Name = 'ButtonKi') then
        HatMikro := True;
    if TObject(Liste[i]) is TEdit then
    begin
      Feld := TEdit(Liste[i]);
      if SichtbarDa(Feld) and not Feld.ReadOnly then
        HatZeile := True;
    end;
  end;
  if HatMikro and not HatZeile then
    Fund('Ein Mikrofon-Knopf sitzt in einem Fenster ohne Eingabezeile.');
end;

procedure FensterPruefen(Formular: TCustomForm);
var
  Liste: TList;
  i, j, Vorher, MerkSeite, Andere: Integer;
  Seite: TPageControl;
begin
  if Formular = nil then
    Exit;
  Vorher := FensterFund;
  Liste := TList.Create;
  try
    Seite := nil;
    for i := 0 to Formular.ComponentCount - 1 do
      if Formular.Components[i] is TPageControl then
      begin
        Seite := TPageControl(Formular.Components[i]);
        Break;
      end;
    if Seite <> nil then
    begin
      MerkSeite := Seite.ActivePageIndex;
      for i := 0 to Seite.PageCount - 1 do
      begin
        if Seite.Pages[i].TabVisible then
        begin
          Seite.ActivePageIndex := i;
          Application.ProcessMessages;
          Liste.Clear;
          KinderSammeln(Formular, Liste);
          for j := 0 to Liste.Count - 1 do
          begin
            SchnittPruefen(Formular, TControl(Liste[j]));
            FarbePruefen(TControl(Liste[j]));
          end;
          for j := 0 to Liste.Count - 2 do
            for Andere := j + 1 to Liste.Count - 1 do
              UeberlappPruefen(TControl(Liste[j]), TControl(Liste[Andere]));
        end;
      end;
      if (MerkSeite >= 0) and (MerkSeite < Seite.PageCount) then
        Seite.ActivePageIndex := MerkSeite;
      Application.ProcessMessages;
    end;
    Liste.Clear;
    KinderSammeln(Formular, Liste);
    if Seite = nil then
    begin
      for i := 0 to Liste.Count - 1 do
      begin
        SchnittPruefen(Formular, TControl(Liste[i]));
        FarbePruefen(TControl(Liste[i]));
      end;
      for i := 0 to Liste.Count - 2 do
        for j := i + 1 to Liste.Count - 1 do
          UeberlappPruefen(TControl(Liste[i]), TControl(Liste[j]));
    end;
    if AktuelleArt = faEinstellung then
      EinstellRegel(Formular, Liste);
    if AktuelleArt = faListe then
      ListenRegel(Liste);
    MikrofonRegel(Liste);
  finally
    Liste.Free;
  end;
  Inc(Geprueft);
  if FensterFund = Vorher then
  begin
    Inc(OhneBefund);
    BerichtOk.Add('  - ' + AktuellerName);
  end;
end;

procedure Blick(Formular: TCustomForm);
begin
  FensterPruefen(Formular);
end;

procedure FensterStart(const Name: string; Art: TFensterArt);
begin
  AktuellerName := Name;
  AktuelleArt := Art;
  FensterFund := 0;
  BerichtFund.Add(Name);
end;

procedure FensterEnde;
begin
  if (FensterFund = 0) and (BerichtFund.Count > 0) and
     (BerichtFund[BerichtFund.Count - 1] = AktuellerName) then
    BerichtFund.Delete(BerichtFund.Count - 1);
end;

procedure NichtGeoeffnet(const Grund: string);
begin
  Fund(Grund);
  Inc(Geprueft);
end;

function EinstellungDa(Quelle: Integer): Boolean;
var
  Satz: TEinstellung;
begin
  Result := EinstellungLesen(Quelle, BelegartHaupt, AktuellerBenutzer, Satz);
end;

procedure ListeOeffnen(const Name, Kuerzel: string; Quelle: Integer);
var
  Fenster: TSuchfenster;
  Info: TMaskenInfo;
  i: Integer;
begin
  FensterStart(Name, faListe);
  if not MaskeLaden(Kuerzel, Info) then
  begin
    NichtGeoeffnet('Die Maske ' + Kuerzel + ' ist nicht angelegt.');
    FensterEnde;
    Exit;
  end;
  if not EinstellungDa(Quelle) then
  begin
    NichtGeoeffnet('Die Listeneinstellung fehlt. Das Fenster wurde nicht geöffnet.');
    FensterEnde;
    Exit;
  end;
  Fenster := TSuchfenster.Create(Application);
  if not Fenster.Oeffne(Kuerzel, Quelle, BelegartHaupt) then
  begin
    Fenster.Free;
    NichtGeoeffnet('Das Fenster ließ sich nicht öffnen.');
    FensterEnde;
    Exit;
  end;
  Fenster.Show;
  for i := 1 to 6 do
    Application.ProcessMessages;
  try
    FensterPruefen(Fenster);
  finally
    Application.RemoveAsyncCalls(Fenster);
    Fenster.Close;
    Application.ProcessMessages;
  end;
  FensterEnde;
end;

function HauptFormular: TForm;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Screen.FormCount - 1 do
    if Screen.Forms[i].ClassName = 'THauptfenster' then
      Exit(Screen.Forms[i]);
end;

procedure HauptPruefen;
var
  Haupt: TForm;
  Seite: TPageControl;
  Alt, i, n: Integer;
begin
  FensterStart('Hauptfenster', faNormal);
  Haupt := HauptFormular;
  if Haupt = nil then
  begin
    NichtGeoeffnet('Das Hauptfenster fehlt.');
    FensterEnde;
    Exit;
  end;
  Seite := nil;
  for n := 0 to Haupt.ComponentCount - 1 do
    if Haupt.Components[n] is TPageControl then
    begin
      Seite := TPageControl(Haupt.Components[n]);
      Break;
    end;
  if Seite <> nil then
  begin
    Alt := Seite.ActivePageIndex;
    for i := 0 to Seite.PageCount - 1 do
    begin
      Seite.ActivePageIndex := i;
      Application.ProcessMessages;
    end;
    Seite.ActivePageIndex := Alt;
  end;
  FensterPruefen(Haupt);
  FensterEnde;
end;

function BerichtText: string;
var
  Text: TStringList;
begin
  Text := TStringList.Create;
  try
    Text.Add('Fenster-Selbsttest');
    Text.Add('Version: ' + KiProgrammVersion);
    Text.Add('Geprüfte Fenster: ' + IntToStr(Geprueft));
    Text.Add('Ohne Befund: ' + IntToStr(OhneBefund));
    Text.Add('Auffälligkeiten: ' + IntToStr(FundZahl));
    Text.Add('');
    if FundZahl = 0 then
      Text.Add('Keine Auffälligkeit gefunden.')
    else
    begin
      Text.Add('Auffälligkeiten');
      Text.AddStrings(BerichtFund);
    end;
    if BerichtOk.Count > 0 then
    begin
      Text.Add('');
      Text.Add('Ohne Befund');
      Text.AddStrings(BerichtOk);
    end;
    Result := Text.Text;
  finally
    Text.Free;
  end;
end;

procedure FensterTestDurchfuehren;
var
  Satz: TEinstellung;
  FensterSatz: TFensterSatz;
  Art: TBelegart;
  Id: Int64;
  Gruppe: string;
  Links, Oben: Integer;
begin
  if not DarfRollenPflegen then
  begin
    ShowMessage('Den Fenster-Selbsttest startet nur die Rolle Admin.');
    Exit;
  end;
  BerichtFund := TStringList.Create;
  BerichtOk := TStringList.Create;
  Geprueft := 0;
  OhneBefund := 0;
  FundZahl := 0;
  FensterFund := 0;
  FensterTestBlick := @Blick;
  FensterTestLaeuft := True;
  Screen.Cursor := crHourGlass;
  try
    HauptPruefen;

    ListeOeffnen('Kunden', 'kunde', QKundeHaupt);
    ListeOeffnen('Lieferanten', 'lieferant', QLieferantHaupt);
    ListeOeffnen('Kontakte', 'kontakt', QKontaktHaupt);
    ListeOeffnen('Mitarbeiter', 'mitarbeiter', QMitarbeiterHaupt);
    ListeOeffnen('Projekte', 'projekt', QProjektHaupt);
    ListeOeffnen('Gruppierung', 'gruppierung', QGruppierungHaupt);
    ListeOeffnen('Textbausteine', 'textbaustein', QTextbausteinHaupt);
    ListeOeffnen('Artikel', 'artikel', QArtikelHaupt);
    ListeOeffnen('Artikelgruppen', 'artikelgruppe', QArtikelgruppeHaupt);
    ListeOeffnen('Kategorien', 'kategorie', QKategorieHaupt);
    ListeOeffnen('Einheiten', 'einheit', QEinheitHaupt);
    ListeOeffnen('Berechnungsart', 'berechnungsart', QBerechnungGruppe);
    ListeOeffnen('Stücklistengruppen', 'stuecklistengruppe', QStueckgruppeHaupt);

    FensterStart('Benutzer', faListe);
    if EinstellungDa(QBenutzerText) then
      ListenWahl('benutzer', True, Id, QBenutzerText, BelegartHaupt)
    else
      NichtGeoeffnet('Die Listeneinstellung fehlt. Das Fenster wurde nicht geöffnet.');
    FensterEnde;

    FensterStart('Artikel aussuchen', faListe);
    ArtikelWaehlen(Id);
    FensterEnde;

    FensterStart('Stückliste aussuchen', faListe);
    StuecklisteStammZeigen;
    FensterEnde;

    FensterStart('Adresse', faNormal);
    AdresseEingeben('kunde', 0);
    FensterEnde;

    FensterStart('Artikel ändern', faNormal);
    ArtikelBearbeiten(0);
    FensterEnde;

    FensterStart('Einheit', faNormal);
    NachschlageBearbeiten('einheit', 0);
    FensterEnde;

    FensterStart('Artikelgruppe ändern', faNormal);
    GruppeBearbeiten(0);
    FensterEnde;

    FensterStart('Belegfenster', faNormal);
    if BelegartLaden('angebot', Art) then
      BelegBearbeiten('angebot', 0)
    else
      NichtGeoeffnet('Die Belegart Angebot fehlt.');
    FensterEnde;

    FensterStart('Stücklistenfenster', faNormal);
    StuecklisteBearbeiten(0, '');
    FensterEnde;

    FensterStart('Postfach', faNormal);
    PostfachZeigen;
    FensterEnde;

    FensterStart('KI-Zugang', faNormal);
    KiZugangZeigen;
    FensterEnde;

    FensterStart('KI-Antwortfenster', faNormal);
    TextfensterZeigen('KI-Antwort', 'Selbsttest', 40, 40);
    FensterEnde;

    FensterStart('Einstellungen für Kundenliste', faEinstellung);
    if EinstellungLesen(QKundeHaupt, BelegartHaupt, AktuellerBenutzer, Satz) then
      ueinstellfenster.EinstellungenZeigen(Satz, True)
    else
      NichtGeoeffnet('Die Listeneinstellung fehlt.');
    FensterEnde;

    FensterStart('Einstellungen für Allgemein', faEinstellung);
    AllgemeinZeigen;
    FensterEnde;

    FensterStart('Einstellungen für Eingabefenster', faEinstellung);
    FensterSatz := Default(TFensterSatz);
    if not FensterLesen('eingabe', 'kunde', FensterSatz) then
      if not FensterLesen('Eingabefenster', '', FensterSatz) then
      begin
        FensterSatz.Fenster := 'eingabe';
        FensterSatz.Kontext := 'kunde';
      end;
    ufenstereinstellung.EinstellungenZeigen('Einstellungen für Eingabefenster',
      FensterSatz, True, nil, nil);
    FensterEnde;

    FensterStart('Fenstereinstellungen', faEinstellung);
    SichtEinstellungZeigen('beleg', 'angebot');
    FensterEnde;

    FensterStart('Fenstereinstellung eines Fensters', faEinstellung);
    if not FensterLesen('artikel', '', FensterSatz) then
    begin
      FensterSatz := Default(TFensterSatz);
      FensterSatz.Fenster := 'artikel';
    end;
    FensterEinstellungZeigen(FensterSatz, True, nil);
    FensterEnde;

    FensterStart('Fensterliste', faNormal);
    FensterlisteZeigen;
    FensterEnde;

    FensterStart('Stücklistengruppe-Einstellungen', faEinstellung);
    Gruppe := '';
    if PlanlosDB <> nil then
      Gruppe := Trim(PlanlosDB.Skalar(
        'SELECT bezeichnung FROM stuecklistengruppe ORDER BY bezeichnung LIMIT 1'));
    if Gruppe = '' then
      NichtGeoeffnet('Es gibt keine Stücklistengruppe zum Ansehen.')
    else
      StueckgruppeBearbeiten(Gruppe);
    FensterEnde;

    FensterStart('Belegart-Einstellungen', faEinstellung);
    if BelegartLaden('angebot', Art) and (Art.Id > 0) then
      BelegartBearbeiten(Art.Id)
    else
      NichtGeoeffnet('Die Belegart Angebot fehlt.');
    FensterEnde;
  finally
    FensterTestLaeuft := False;
    FensterTestBlick := nil;
    Screen.Cursor := crDefault;
  end;
  Links := 80;
  Oben := 60;
  if HauptFormular <> nil then
  begin
    Links := HauptFormular.Left + 40;
    Oben := HauptFormular.Top + 40;
  end;
  TextfensterZeigen('Fenster-Selbsttest', BerichtText, Links, Oben);
  BerichtFund.Free;
  BerichtOk.Free;
end;

end.
