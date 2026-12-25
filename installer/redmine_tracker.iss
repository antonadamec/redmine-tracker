; Inštalátor pre jedného používateľa, nepotrebuje práva správcu.
; iscc /DAppVersion=0.0.1 /DSource=<priečinok s redmine_tracker.exe> redmine_tracker.iss

#define AppName "Redmine Tracker"
#define AppExe "redmine_tracker.exe"

[Setup]
; AppId sa nesmie zmeniť, podľa neho sa nová verzia nainštaluje cez starú.
AppId={{B19C43BE-D850-4D3E-98D0-4FD6E2CBBDA8}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=antonadamec
AppPublisherURL=https://github.com/antonadamec/redmine-tracker
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
OutputDir=..\build\installer
OutputBaseFilename=RedmineTracker-{#AppVersion}-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; Zatvorenie okna appku len skryje, preto ju treba pri aktualizácii ukončiť.
; Bežiaci časovač to prežije, je uložený na disku.
CloseApplications=force

[Languages]
Name: "sk"; MessagesFile: "compiler:Languages\Slovak.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[InstallDelete]
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Registry]
; Spustenie po štarte zapína appka, odinštalovanie ho po nej uprace.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueName: "redmine_tracker"; ValueType: none; Flags: uninsdeletevalue dontcreatekey

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/f /im {#AppExe}"; Flags: runhidden; RunOnceId: "stop"
