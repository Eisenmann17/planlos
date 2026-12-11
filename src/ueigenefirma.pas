unit ueigenefirma;

{ Der eine Datensatz der eigenen Firma. Gehört nicht zum Belegart-Export.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

type
  TEigeneFirma = record
    Firmenname: string;
    Inhaber: string;
    Strasse: string;
    Plz: string;
    Ort: string;
    Land: string;
    Steuernummer: string;
    UstId: string;
    Telefon: string;
    Email: string;
    Iban: string;
    Bic: string;
    Bank: string;
  end;

function EigeneFirmaLaden(out Firma: TEigeneFirma): Boolean;
function EigeneFirmaSpeichern(const Firma: TEigeneFirma; out Fehler: string): Boolean;

implementation

uses
  udatenbank;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function EigeneFirmaLaden(out Firma: TEigeneFirma): Boolean;
var
  Zeile: TStringList;
begin
  Firma := Default(TEigeneFirma);
  Firma.Land := 'DE';
  Result := False;
  if not Bereit then
    Exit;
  Zeile := TStringList.Create;
  try
    PlanlosDB.ErsteZeile(
      'SELECT firmenname, inhaber, strasse, plz, ort, land, steuernummer, ust_id, ' +
      'telefon, email, iban, bic, bank FROM eigene_firma WHERE id = 1', nil, Zeile);
    if Zeile.Count = 0 then
      Exit;
    Firma.Firmenname := Zeile.Values['firmenname'];
    Firma.Inhaber := Zeile.Values['inhaber'];
    Firma.Strasse := Zeile.Values['strasse'];
    Firma.Plz := Zeile.Values['plz'];
    Firma.Ort := Zeile.Values['ort'];
    Firma.Land := Zeile.Values['land'];
    if Firma.Land = '' then
      Firma.Land := 'DE';
    Firma.Steuernummer := Zeile.Values['steuernummer'];
    Firma.UstId := Zeile.Values['ust_id'];
    Firma.Telefon := Zeile.Values['telefon'];
    Firma.Email := Zeile.Values['email'];
    Firma.Iban := Zeile.Values['iban'];
    Firma.Bic := Zeile.Values['bic'];
    Firma.Bank := Zeile.Values['bank'];
    Result := True;
  finally
    Zeile.Free;
  end;
end;

function EigeneFirmaSpeichern(const Firma: TEigeneFirma; out Fehler: string): Boolean;
var
  Parameter: TStringList;
  Land: string;
begin
  Fehler := '';
  Result := False;
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  Land := UpperCase(Trim(Firma.Land));
  if Land = '' then
    Land := 'DE';
  Parameter := TStringList.Create;
  try
    Parameter.Values['name'] := Trim(Firma.Firmenname);
    Parameter.Values['inhaber'] := Trim(Firma.Inhaber);
    Parameter.Values['strasse'] := Trim(Firma.Strasse);
    Parameter.Values['plz'] := Trim(Firma.Plz);
    Parameter.Values['ort'] := Trim(Firma.Ort);
    Parameter.Values['land'] := Land;
    Parameter.Values['steuer'] := Trim(Firma.Steuernummer);
    Parameter.Values['ust'] := Trim(Firma.UstId);
    Parameter.Values['telefon'] := Trim(Firma.Telefon);
    Parameter.Values['email'] := Trim(Firma.Email);
    Parameter.Values['iban'] := Trim(Firma.Iban);
    Parameter.Values['bic'] := Trim(Firma.Bic);
    Parameter.Values['bank'] := Trim(Firma.Bank);
    if PlanlosDB.Ausfuehren(
      'UPDATE eigene_firma SET firmenname = :name, inhaber = :inhaber, ' +
      'strasse = :strasse, plz = :plz, ort = :ort, land = :land, ' +
      'steuernummer = :steuer, ust_id = :ust, telefon = :telefon, email = :email, ' +
      'iban = :iban, bic = :bic, bank = :bank WHERE id = 1', Parameter) < 1 then
    begin
      PlanlosDB.Ausfuehren(
        'INSERT INTO eigene_firma (id, firmenname, inhaber, strasse, plz, ort, land, ' +
        'steuernummer, ust_id, telefon, email, iban, bic, bank) VALUES (1, :name, ' +
        ':inhaber, :strasse, :plz, :ort, :land, :steuer, :ust, :telefon, :email, ' +
        ':iban, :bic, :bank)', Parameter);
    end;
    Result := True;
  finally
    Parameter.Free;
  end;
end;

end.
