; Script generado con Inno Setup
; Script Kiddies Modpack Installer para Minecraft 26.3

#define MyAppName "Script Kiddies Modpack"
#ifndef MyAppVersion
  #define MyAppVersion "1.0"
#endif
#define MyAppPublisher "Script Kiddies"
#define MyAppURL "https://scriptkiddies.netlify.app"
#define MyAppExeName "minecraft.exe"

[Setup]
; NOTA: El valor de AppId identifica de manera única esta aplicación.
; No uses el mismo valor de AppId en otros instaladores.
AppId={{E8F4A2D1-5B3C-4E9A-8F7D-1A2B3C4D5E6F}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}
DefaultDirName={userappdata}\.minecraft\mods
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
LicenseFile=
InfoBeforeFile=
OutputDir=build
OutputBaseFilename=ScriptKiddies-modpack-installer
SetupIconFile=server-icon.ico
Compression=lzma
SolidCompression=yes
WizardStyle=modern
DisableProgramGroupPage=yes
DisableDirPage=no
PrivilegesRequired=lowest
UninstallDisplayIcon={uninstallexe}
UninstallFilesDir={localappdata}\ScriptKiddies\Uninstall
ShowLanguageDialog=yes
DisableWelcomePage=no

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Messages]
; The version shows in the title bar and on the welcome page.
spanish.SetupWindowTitle=Instalar - %1 {#MyAppVersion}
english.SetupWindowTitle=Setup - %1 {#MyAppVersion}
spanish.WelcomeLabel1=Bienvenido al instalador de [name/ver]
english.WelcomeLabel1=Welcome to the [name/ver] installer
spanish.WelcomeLabel2=Instala los mods del modpack para Minecraft 26.3.%n%nAsegúrate de tener Fabric Loader instalado antes de continuar.
english.WelcomeLabel2=Installs the modpack's mods for Minecraft 26.3.%n%nMake sure you have Fabric Loader installed before continuing.

[CustomMessages]
spanish.ModsFound=En la carpeta de mods ya hay %1 archivos .jar:%n%2%n%n¿Quieres borrarlos antes de instalar? Es lo recomendado: las versiones antiguas pueden dar problemas.%n%nSí: se borran todos, también los que hayas añadido tú.%nNo: se conservan. Solo se quitan los que puso este instalador la última vez.
english.ModsFound=The mods folder already has %1 .jar files:%n%2%n%nDo you want to delete them before installing? It is recommended: old versions can cause problems.%n%nYes: all of them are deleted, including any you added yourself.%nNo: they are kept. Only the ones this installer added last time are removed.
spanish.ModsInUse=No se ha podido borrar %1.%n%nCierra Minecraft y vuelve a intentarlo.
english.ModsInUse=%1 could not be deleted.%n%nClose Minecraft and try again.
spanish.CopyFailed=No se han podido copiar los mods.%n%nDescarga el .zip desde {#MyAppURL} y descomprímelo en la carpeta de mods.
english.CopyFailed=The mods could not be copied.%n%nDownload the .zip from {#MyAppURL} and unzip it into the mods folder.

[Files]
Source: "build\ScriptKiddies-modpack.zip"; DestDir: "{tmp}"; Flags: ignoreversion deleteafterinstall

[Dirs]
Name: "{userappdata}\.minecraft\mods"; Permissions: users-full

[Code]
var
  DeleteAllMods: Boolean;

function ModsListFile: String;
begin
  Result := ExpandConstant('{localappdata}\ScriptKiddies\Uninstall\installed_files.txt');
end;

// Los .jar de la carpeta, sin entrar en subcarpetas. Nunca se borra otro tipo de archivo.
function FindMods(Folder: String): TStringList;
var
  Found: TFindRec;
begin
  Result := TStringList.Create;
  if FindFirst(AddBackslash(Folder) + '*.jar', Found) then
  begin
    try
      repeat
        if Found.Attributes and FILE_ATTRIBUTE_DIRECTORY = 0 then
          Result.Add(Found.Name);
      until not FindNext(Found);
    finally
      FindClose(Found);
    end;
  end;
end;

// Pregunta qué hacer con los mods que ya hay. Devuelve False si se cancela.
function AskAboutMods: Boolean;
var
  Mods: TStringList;
  Names: String;
  I: Integer;
begin
  Result := True;
  DeleteAllMods := False;
  Mods := FindMods(ExpandConstant('{app}'));
  try
    if Mods.Count = 0 then
      Exit;
    for I := 0 to Mods.Count - 1 do
    begin
      if I = 5 then
      begin
        Names := Names + #13#10 + '...';
        Break;
      end;
      Names := Names + #13#10 + '- ' + Mods[I];
    end;
    case SuppressibleMsgBox(FmtMessage(CustomMessage('ModsFound'), [IntToStr(Mods.Count), Names]),
                            mbConfirmation, MB_YESNOCANCEL, IDNO) of
      IDYES: DeleteAllMods := True;
      IDCANCEL: Result := False;
    end;
  finally
    Mods.Free;
  end;
end;

// Quita los mods antiguos antes de copiar los nuevos. Si alguno está en uso, no se instala nada.
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Mods: TStringList;
  Listed: TArrayOfString;
  Path: String;
  I: Integer;
begin
  Result := '';
  if DeleteAllMods then
    Mods := FindMods(ExpandConstant('{app}'))
  else
  begin
    Mods := TStringList.Create;
    if LoadStringsFromFile(ModsListFile, Listed) then
      for I := 0 to GetArrayLength(Listed) - 1 do
        if CompareText(ExtractFileExt(Listed[I]), '.jar') = 0 then
          Mods.Add(ExtractFileName(Listed[I]));
  end;
  try
    for I := 0 to Mods.Count - 1 do
    begin
      Path := AddBackslash(ExpandConstant('{app}')) + Mods[I];
      if FileExists(Path) and not DeleteFile(Path) then
      begin
        Result := FmtMessage(CustomMessage('ModsInUse'), [Mods[I]]);
        Exit;
      end;
    end;
  finally
    Mods.Free;
  end;
  // La lista se escribe de nuevo con los mods de esta versión.
  DeleteFile(ModsListFile);
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ZipFile: String;
  DestFolder: String;
  TempExtractFolder: String;
  ResultCode: Integer;
  InstalledFilesList: String;
  UninstallDir: String;
begin
  if CurStep = ssPostInstall then
  begin
    // Descomprimir el archivo ZIP
    ZipFile := ExpandConstant('{tmp}\ScriptKiddies-modpack.zip');
    DestFolder := ExpandConstant('{app}');
    TempExtractFolder := ExpandConstant('{tmp}\modpack_extract');
    UninstallDir := ExpandConstant('{localappdata}\ScriptKiddies\Uninstall');
    InstalledFilesList := UninstallDir + '\installed_files.txt';
    
    // Crear directorio del desinstalador si no existe
    if not DirExists(UninstallDir) then
      CreateDir(UninstallDir);
    
    // Usar PowerShell para descomprimir y copiar solo archivos .jar
    if FileExists(ZipFile) then
    begin
      // Primero extraer a carpeta temporal y crear lista de archivos instalados
      Exec('powershell.exe', 
        '-NoProfile -Command "& {' +
        'Expand-Archive -Path ''' + ZipFile + ''' -DestinationPath ''' + TempExtractFolder + ''' -Force; ' +
        '$files = Get-ChildItem -Path ''' + TempExtractFolder + ''' -Filter *.jar -Recurse; ' +
        '$files | ForEach-Object { ' +
        '  Copy-Item $_.FullName -Destination ''' + DestFolder + ''' -Force; ' +
        '  $_.Name | Out-File -FilePath ''' + InstalledFilesList + ''' -Append -Encoding UTF8 ' +
        '}; ' +
        'Remove-Item -Path ''' + TempExtractFolder + ''' -Recurse -Force' +
        '}"',
        '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    end;

    // PowerShell apunta cada mod que copia: sin lista, no se ha copiado ninguno.
    if not FileExists(InstalledFilesList) then
      SuppressibleMsgBox(CustomMessage('CopyFailed'), mbError, MB_OK, IDOK);
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  DestFolder: String;
  InstalledFilesList: String;
  UninstallDir: String;
  ResultCode: Integer;
begin
  if CurUninstallStep = usUninstall then
  begin
    DestFolder := ExpandConstant('{app}');
    UninstallDir := ExpandConstant('{localappdata}\ScriptKiddies\Uninstall');
    InstalledFilesList := UninstallDir + '\installed_files.txt';
    
    // Eliminar los archivos .jar usando PowerShell
    if FileExists(InstalledFilesList) then
    begin
      Exec('powershell.exe',
        '-NoProfile -Command "& {' +
        'if (Test-Path ''' + InstalledFilesList + ''') { ' +
        '  Get-Content ''' + InstalledFilesList + ''' | ForEach-Object { ' +
        '    $filePath = Join-Path ''' + DestFolder + ''' $_; ' +
        '    if (Test-Path $filePath) { Remove-Item $filePath -Force } ' +
        '  }; ' +
        '  Remove-Item ''' + InstalledFilesList + ''' -Force ' +
        '}' +
        '}"',
        '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    end
    else
    begin
      // Si no existe la lista, eliminar todos los .jar (método alternativo)
      Exec('powershell.exe',
        '-NoProfile -Command "& {' +
        'Get-ChildItem -Path ''' + DestFolder + ''' -Filter *.jar | Remove-Item -Force' +
        '}"',
        '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    end;
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  MinecraftDir: String;
  FabricCheck: String;
begin
  Result := True;
  
  // Verificar en la página de selección de directorio
  if CurPageID = wpSelectDir then
  begin
    MinecraftDir := ExpandConstant('{userappdata}\.minecraft');
    
    // Verificar si existe la carpeta de Minecraft
    if not DirExists(MinecraftDir) then
    begin
      if MsgBox('No se ha detectado Minecraft instalado. ¿Deseas continuar de todos modos?', 
                mbConfirmation, MB_YESNO) = IDNO then
      begin
        Result := False;
      end;
    end;
  end;

  if CurPageID = wpReady then
    Result := AskAboutMods;
end;

[Icons]
Name: "{group}\Carpeta de Mods"; Filename: "{app}"
Name: "{group}\Desinstalar {#MyAppName}"; Filename: "{uninstallexe}"

[UninstallDelete]
Type: files; Name: "{app}\*.jar"

[Run]
Filename: "{app}"; Description: "Abrir carpeta de instalación"; Flags: postinstall shellexec skipifsilent
