#define AppName "Warframe Tab Notifier"
#define AppVersion "1.0.0"
#define AppPublisher "RaidBuilder"
#define AppExeName "warframe_tab_notifier.exe"

[Setup]
AppId={{E6A0B2E8-6D2E-4A56-9D7F-9C5A1B2D9A1A}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
OutputDir=installer_out
OutputBaseFilename=Setup_{#AppName}_{#AppVersion}
Compression=lzma
SolidCompression=yes
WizardStyle=modern

; Optional: add an icon to the installer itself
; SetupIconFile=windows\runner\resources\app_icon.ico

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop icon"; GroupDescription: "Additional icons:"; Flags: unchecked

[Files]
; IMPORTANT: points to Flutter's Release folder
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent
