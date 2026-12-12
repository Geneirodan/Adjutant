#ifndef MyAppVersion
  #define MyAppVersion "1.0.0"
#endif

[Setup]
AppId={{B1A1D4B7-0C4F-4F4F-9B22-ADJUTANT0001}
AppName=Adjutant
AppVersion={#MyAppVersion}
AppPublisher=Adjutant
DefaultDirName={localappdata}\Adjutant
DefaultGroupName=Adjutant
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
OutputBaseFilename=Installer-x64
ArchitecturesInstallIn64BitMode=x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\Adjutant.exe

[Files]
Source: "..\dist\Adjutant.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\config.json"; DestDir: "{app}"; Flags: ignoreversion onlyifdoesntexist

[Icons]
Name: "{userprograms}\Adjutant\Adjutant"; Filename: "{app}\Adjutant.exe"; WorkingDir: "{app}"; IconFilename: "{app}\Adjutant.exe"

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "Adjutant"; ValueData: "{app}\Adjutant.exe"; Flags: uninsdeletevalue

[Run]
Filename: "{app}\Adjutant.exe"; Description: "Launch Adjutant"; Flags: nowait postinstall skipifsilent

[Code]
function InitializeUninstall(): Boolean;
var
  ConfigPath: string;
  BackupDirectory: string;
  BackupPath: string;
begin
  Result := True;
  ConfigPath := ExpandConstant('{app}\config.json');

  if FileExists(ConfigPath) then
  begin
    if MsgBox('Save Adjutant configuration before uninstalling?', mbConfirmation, MB_YESNO) = IDYES then
    begin
      BackupDirectory := ExpandConstant('{userdesktop}\Adjutant-config-backup');
      ForceDirectories(BackupDirectory);
      BackupPath := AddBackslash(BackupDirectory) + 'config.json';

      if not FileCopy(ConfigPath, BackupPath, False) then
        MsgBox('Could not save the configuration to:' + #13#10 + BackupPath, mbError, MB_OK);
    end;
  end;
end;
