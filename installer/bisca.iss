; Installer di Bisca (Inno Setup 6). Si compila con: build.ps1 -Installer
;
; Se Bisca è già installata, questo stesso installer la AGGIORNA: trova la
; cartella di prima, chiude il gioco, sostituisce i file e basta. Non passa
; dalla disinstallazione. Salvataggi, record e opzioni stanno in
; %APPDATA%\Bisca e qui non vengono mai toccati.
;
; L'AppId non va mai cambiato nelle versioni future: è ciò che riconosce
; l'installazione da aggiornare.
; La versione la passa build.ps1, che la legge da src\version.lua.
#ifndef MyVersion
  #error Compilare con build.ps1 -Installer
#endif

[Setup]
AppId={{8F3C2A6E-5B1D-4E7A-9C42-B1D5A7E3F902}
AppName=Bisca
AppVersion={#MyVersion}
VersionInfoVersion={#MyVersion}
AppPublisher=Bisca
DefaultDirName={autopf}\Bisca
DefaultGroupName=Bisca
DisableProgramGroupPage=yes
DisableDirPage=auto
UsePreviousAppDir=yes
UsePreviousTasks=yes
UsePreviousPrivileges=yes
CloseApplications=yes
RestartApplications=no
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\dist
OutputBaseFilename=BiscaSetup
SetupIconFile=..\assets\bisca.ico
UninstallDisplayIcon={app}\bisca.ico
; a fine installazione Windows rilegge le icone: aggiornando dalla 1.0 o dalla
; 1.1 altrimenti ricorda quella vecchia dell'eseguibile
ChangesAssociations=yes
UninstallDisplayName=Bisca
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ShowLanguageDialog=no

[Languages]
Name: "it"; MessagesFile: "compiler:Languages\Italian.isl"

[CustomMessages]
it.UpdateCaption=Aggiornamento di Bisca
it.UpdateReady=Bisca è già installata: verranno aggiornati solo i file del gioco.
it.UpdateFrom=Versione installata:
it.UpdateTo=Nuova versione:
it.UpdateFolder=Cartella:
it.UpdateSaves=Partita in corso, record e opzioni restano come sono.
it.UpdateButton=&Aggiorna
it.UpdateDone=Bisca è aggiornata

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\dist\Bisca\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{autoprograms}\Bisca"; Filename: "{app}\Bisca.exe"; IconFilename: "{app}\bisca.ico"; AppUserModelID: "Bisca.Bisca"
Name: "{autodesktop}\Bisca"; Filename: "{app}\Bisca.exe"; IconFilename: "{app}\bisca.ico"; AppUserModelID: "Bisca.Bisca"; Tasks: desktopicon

[Run]
Filename: "{app}\Bisca.exe"; Description: "{cm:LaunchProgram,Bisca}"; Flags: nowait postinstall skipifsilent

[Code]
const
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{8F3C2A6E-5B1D-4E7A-9C42-B1D5A7E3F902}_is1';

{ Vero se Bisca è già installata per lo stesso tipo di utente (solo io / tutti). }
function IsUpdate: Boolean;
begin
  Result := RegKeyExists(HKA, UninstallKey);
end;

function OldVersion: String;
begin
  if not RegQueryStringValue(HKA, UninstallKey, 'DisplayVersion', Result) then
    Result := '-';
end;

{ In un aggiornamento le scelte sono già state fatte la prima volta. }
function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := IsUpdate and ((PageID = wpSelectDir) or (PageID = wpSelectTasks));
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
begin
  if IsUpdate then
    Result := ExpandConstant('{cm:UpdateFrom}') + NewLine + Space + OldVersion + NewLine + NewLine +
      ExpandConstant('{cm:UpdateTo}') + NewLine + Space + '{#MyVersion}' + NewLine + NewLine +
      ExpandConstant('{cm:UpdateFolder}') + NewLine + Space + WizardDirValue + NewLine + NewLine +
      ExpandConstant('{cm:UpdateSaves}')
  else
  begin
    Result := MemoDirInfo;
    if MemoTasksInfo <> '' then
      Result := Result + NewLine + NewLine + MemoTasksInfo;
  end;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if not IsUpdate then
    Exit;
  if CurPageID = wpReady then
  begin
    WizardForm.PageNameLabel.Caption := ExpandConstant('{cm:UpdateCaption}');
    WizardForm.ReadyLabel.Caption := ExpandConstant('{cm:UpdateReady}');
    WizardForm.NextButton.Caption := ExpandConstant('{cm:UpdateButton}');
  end;
  if CurPageID = wpFinished then
    WizardForm.FinishedHeadingLabel.Caption := ExpandConstant('{cm:UpdateDone}');
end;
