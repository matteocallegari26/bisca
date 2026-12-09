; Installer di Bisca (Inno Setup 6). Si compila con: build.ps1 -Installer
; L'AppId non va mai cambiato nelle versioni future.
[Setup]
AppId={{8F3C2A6E-5B1D-4E7A-9C42-B1D5A7E3F902}
AppName=Bisca
AppVersion=1.0.0
AppPublisher=Bisca
DefaultDirName={autopf}\Bisca
DefaultGroupName=Bisca
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\dist
OutputBaseFilename=BiscaSetup
SetupIconFile=..\assets\bisca.ico
UninstallDisplayIcon={app}\bisca.ico
UninstallDisplayName=Bisca
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ShowLanguageDialog=no

[Languages]
Name: "it"; MessagesFile: "compiler:Languages\Italian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\dist\Bisca\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{autoprograms}\Bisca"; Filename: "{app}\Bisca.exe"; IconFilename: "{app}\bisca.ico"
Name: "{autodesktop}\Bisca"; Filename: "{app}\Bisca.exe"; IconFilename: "{app}\bisca.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\Bisca.exe"; Description: "{cm:LaunchProgram,Bisca}"; Flags: nowait postinstall skipifsilent
