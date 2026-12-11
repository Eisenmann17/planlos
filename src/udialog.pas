unit udialog;

{ Deutsche Titel und Knöpfe für die Meldungen der LCL,
  und eine Bestätigung, die den ganzen Satz zeigt.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

function Bestaetigen(const Text: string): Boolean;

implementation

uses
  Forms, Controls, StdCtrls, Graphics, LCLStrConsts, LCLType, LCLIntf;

function Kennung(const Name: AnsiString): string;
var
  Punkt: Integer;
begin
  Punkt := LastDelimiter('.', string(Name));
  Result := LowerCase(Copy(string(Name), Punkt + 1, MaxInt));
end;

function DeutscheZeichenkette(Name, Value: AnsiString; Hash: Longint;
  arg: pointer): AnsiString;
begin
  Result := '';
  { Leere oder fremde Einträge bleiben. Hash -1 kommt nicht vor. }
  if (arg <> nil) or (Hash = -1) or (Value = '') then
    Exit;
  if Kennung(Name) = 'rsmbyes' then
    Result := '&Ja'
  else if Kennung(Name) = 'rsmbno' then
    Result := '&Nein'
  else if Kennung(Name) = 'rsmbcancel' then
    Result := '&Abbrechen'
  else if Kennung(Name) = 'rsmtconfirmation' then
    Result := 'Bestätigung'
  else if Kennung(Name) = 'rsmtinformation' then
    Result := 'Hinweis'
  else if Kennung(Name) = 'rsmterror' then
    Result := 'Fehler'
  else if Kennung(Name) = 'rsmtwarning' then
    Result := 'Warnung';
end;

procedure DialogeAufDeutsch;
begin
  if (rsMbYes = '') or (rsMbNo = '') or (rsMbCancel = '') or
     (rsMtConfirmation = '') or (rsMtInformation = '') or
     (rsMtError = '') or (rsMtWarning = '') then
    Exit;
  SetUnitResourceStrings('LCLSTRCONSTS', @DeutscheZeichenkette, nil);
end;

type
  TBestaetigung = class(TForm)
  private
    Beschriftung: TLabel;
    KnopfJa: TButton;
    KnopfNein: TButton;
    FSatz: string;
    procedure Zeigen(Sender: TObject);
  public
    procedure Einrichten(const Satz: string);
  end;

procedure TBestaetigung.Einrichten(const Satz: string);
begin
  FSatz := Satz;
  Caption := 'Bestätigung';
  BorderStyle := bsDialog;
  Position := poDesigned;
  PopupMode := pmAuto;
  BorderIcons := [biSystemMenu];
  OnShow := @Zeigen;

  Beschriftung := TLabel.Create(Self);
  Beschriftung.Parent := Self;
  Beschriftung.AutoSize := False;
  Beschriftung.WordWrap := False;
  Beschriftung.ShowAccelChar := False;
  Beschriftung.Caption := Satz;

  KnopfJa := TButton.Create(Self);
  KnopfJa.Parent := Self;
  KnopfJa.Caption := 'Ja';
  KnopfJa.ModalResult := mrYes;
  KnopfJa.Default := True;

  KnopfNein := TButton.Create(Self);
  KnopfNein.Parent := Self;
  KnopfNein.Caption := 'Nein';
  KnopfNein.ModalResult := mrNo;
  KnopfNein.Cancel := True;
  ActiveControl := KnopfJa;
end;

procedure TBestaetigung.Zeigen(Sender: TObject);
var
  Rand, Abstand, TextBreite, TextHoehe, KnopfB, KnopfH, Oben, Nutzbar: Integer;
  Rechteck: TRect;
  Bereich: TRect;
begin
  Canvas.Font.Assign(Font);
  Rand := Scale96ToFont(16);
  Abstand := Scale96ToFont(12);
  TextBreite := Canvas.TextWidth(FSatz) + Scale96ToFont(28);
  TextHoehe := Canvas.TextHeight('Ag') + Scale96ToFont(6);
  Nutzbar := Monitor.WorkareaRect.Width - Scale96ToFont(48);
  if Nutzbar < Scale96ToFont(240) then
    Nutzbar := Scale96ToFont(240);
  if TextBreite + 2 * Rand > Nutzbar then
  begin
    Beschriftung.WordWrap := True;
    TextBreite := Nutzbar - 2 * Rand;
    Rechteck := Rect(0, 0, TextBreite, Monitor.WorkareaRect.Height);
    DrawText(Canvas.Handle, PChar(FSatz), Length(FSatz), Rechteck,
      DT_WORDBREAK or DT_CALCRECT or DT_NOPREFIX);
    TextBreite := Rechteck.Right + Scale96ToFont(12);
    TextHoehe := Rechteck.Bottom + Scale96ToFont(8);
    if TextHoehe < Canvas.TextHeight('Ag') then
      TextHoehe := Canvas.TextHeight('Ag') + Scale96ToFont(6);
  end;
  Beschriftung.SetBounds(Rand, Rand, TextBreite, TextHoehe);

  Canvas.Font.Assign(KnopfJa.Font);
  KnopfB := Canvas.TextWidth(KnopfNein.Caption);
  if Canvas.TextWidth(KnopfJa.Caption) > KnopfB then
    KnopfB := Canvas.TextWidth(KnopfJa.Caption);
  KnopfB := KnopfB + Scale96ToFont(36);
  if KnopfB < Scale96ToFont(75) then
    KnopfB := Scale96ToFont(75);
  KnopfH := Scale96ToFont(26);

  ClientWidth := TextBreite + 2 * Rand;
  if ClientWidth < 2 * KnopfB + 2 * Rand + Abstand then
    ClientWidth := 2 * KnopfB + 2 * Rand + Abstand;
  ClientHeight := Rand + TextHoehe + Abstand + KnopfH + Rand;
  Oben := ClientHeight - Rand - KnopfH;
  KnopfNein.SetBounds(ClientWidth - Rand - KnopfB, Oben, KnopfB, KnopfH);
  KnopfJa.SetBounds(KnopfNein.Left - Abstand - KnopfB, Oben, KnopfB, KnopfH);

  Bereich := Monitor.WorkareaRect;
  Left := Bereich.Left + (Bereich.Width - Width) div 2;
  Top := Bereich.Top + (Bereich.Height - Height) div 2;
end;

function Bestaetigen(const Text: string): Boolean;
var
  Fenster: TBestaetigung;
begin
  Fenster := TBestaetigung.CreateNew(nil);
  try
    Fenster.Einrichten(Text);
    Result := Fenster.ShowModal = mrYes;
  finally
    Fenster.Free;
  end;
end;

initialization
  DialogeAufDeutsch;

end.
