program leisten_spalt_pruefen;

{ Prüft nach dem Anzeigen, dass zwischen Beschriftung und Knopf
  wirklich Leistenfläche frei bleibt.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Graphics, SysUtils, ufenster;

type
  TMaler = class
    procedure Malen(Sender: TObject);
  end;

procedure TMaler.Malen(Sender: TObject);
begin
  if Sender is TPanel then
    with TPanel(Sender) do
    begin
      Canvas.Brush.Color := RGBToColor(0, 130, 132);
      Canvas.FillRect(ClientRect);
    end;
end;

function Paar(Leiste: TWinControl; const Name: string; Links, Breite: Integer;
  Rechts: Boolean): TButton;
var
  Schild: TLabel;
begin
  Schild := TLabel.Create(Leiste);
  Schild.Parent := Leiste;
  Schild.AutoSize := False;
  Schild.Caption := Name;
  Schild.SetBounds(Links, 0, Breite, 14);
  if Rechts then
    Schild.Anchors := [akTop, akRight];
  Result := TButton.Create(Leiste);
  Result.Parent := Leiste;
  Result.Caption := 'knopf';
  Result.SetBounds(Links, 16, Breite, 22);
  if Rechts then
    Result.Anchors := [akTop, akRight];
end;

var
  Form: TForm;
  Leiste: TPanel;
  Maler: TMaler;
  Bild: TBitmap;
  Png: TPortableNetworkGraphic;
  Datei: string;
  i: Integer;
begin
  Application.Initialize;
  Application.Scaled := True;
  Form := TForm.CreateNew(nil);
  Maler := TMaler.Create;
  try
    Form.Width := 420;
    Form.Height := 220;
    Form.Caption := 'Spaltprüfung';
    Leiste := TPanel.Create(Form);
    Leiste.Parent := Form;
    Leiste.Align := alBottom;
    Leiste.BevelOuter := bvNone;
    Leiste.Height := 40;
    Leiste.OnPaint := @Maler.Malen;
    TastenleisteKennzeichnen(Leiste);
    Paar(Leiste, 'ESC', 8, 84, False);
    Paar(Leiste, 'F4', 112, 84, False);
    Paar(Leiste, 'Return', 220, 92, True);
    KnopfgruppenRichten(Leiste);
    Form.Show;
    Application.ProcessMessages;
    Form.Width := 560;
    Application.ProcessMessages;
    KnopfgruppenRichten(Leiste);
    Application.ProcessMessages;
    for i := 0 to Leiste.ControlCount - 1 do
      if Leiste.Controls[i] is TButton then
        WriteLn(Format('Knopf %s Top=%d Height=%d Left=%d Width=%d',
          [TButton(Leiste.Controls[i]).Caption, TButton(Leiste.Controls[i]).Top,
           TButton(Leiste.Controls[i]).Height, TButton(Leiste.Controls[i]).Left,
           TButton(Leiste.Controls[i]).Width]))
      else if Leiste.Controls[i] is TLabel then
        WriteLn(Format('Schild %s Top=%d Height=%d Left=%d Width=%d',
          [TLabel(Leiste.Controls[i]).Caption, TLabel(Leiste.Controls[i]).Top,
           TLabel(Leiste.Controls[i]).Height, TLabel(Leiste.Controls[i]).Left,
           TLabel(Leiste.Controls[i]).Width]));
    WriteLn('Spalt ok: ', LeistenSpaltOk(Leiste));
    { Das Anzeigen setzt das gemalte Leistenbild zurück, wenn keins
      gespeichert ist. Für das Prüfbild kommt es danach wieder hin,
      damit der Spalt die Leiste zeigt. }
    Leiste.OnPaint := @Maler.Malen;
    Leiste.Invalidate;
    Application.ProcessMessages;
    Datei := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
      'leisten-spalt.png';
    Bild := Form.GetFormImage;
    Png := TPortableNetworkGraphic.Create;
    try
      Png.Assign(Bild);
      Png.SaveToFile(Datei);
      WriteLn('Bild: ', Datei);
    finally
      Png.Free;
      Bild.Free;
    end;
    if not LeistenSpaltOk(Leiste) then
    begin
      WriteLn('Der Spalt zwischen Beschriftung und Knopf fehlt.');
      Halt(1);
    end;
    WriteLn('OK');
  finally
    Form.Free;
    Maler.Free;
  end;
end.
