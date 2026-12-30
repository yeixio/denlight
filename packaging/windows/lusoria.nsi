; The Lusoria installer for Windows. scripts/package-windows.sh builds it:
;   makensis -DVERSION=0.1.8 -DNUMVER=0.1.8.0 -DARCH=x64 -DSTAGE=<folder> -DOUTFILE=<exe> [-DSIGN=<command>] lusoria.nsi
; STAGE holds lusoria.exe, lusoria-tray.exe, ffmpeg\, games\ and LICENSE.txt.
;
; Flags: /S installs without questions, /update (with /S) starts Lusoria
; again afterwards, which is how the tray app updates itself.

Unicode true
ManifestDPIAware true
ManifestSupportedOS Win10
RequestExecutionLevel admin
SetCompressor /SOLID lzma

!include MUI2.nsh
!include LogicLib.nsh
!include x64.nsh
!include WinVer.nsh
!include FileFunc.nsh

!define NAME "Lusoria"
!define PUBLISHER "Yeix"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Lusoria"
!define FIREWALL_RULE "Lusoria"

; Each signs what makensis writes, when signing is set up (scripts/sign-windows.sh).
!ifdef SIGN
  !finalize '${SIGN} "%1"'
  !uninstfinalize '${SIGN} "%1"'
!endif

Name "${NAME}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\Lusoria"
InstallDirRegKey HKLM "${UNINSTALL_KEY}" "InstallLocation"
BrandingText "Lusoria ${VERSION}"

VIProductVersion "${NUMVER}"
VIAddVersionKey "ProductName" "Lusoria"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "Lusoria ${VERSION} setup"
VIAddVersionKey "CompanyName" "${PUBLISHER}"
VIAddVersionKey "LegalCopyright" "AGPL-3.0-or-later"

!define MUI_ICON "lusoria.ico"
!define MUI_UNICON "lusoria.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TEXT "This installs Lusoria ${VERSION}, the media server for your movies, shows, music and audiobooks.$\r$\n$\r$\nIt runs in the background from an icon next to the clock, and you use it from your browser and the Lusoria apps."
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "Start Lusoria"
!define MUI_FINISHPAGE_RUN_FUNCTION StartLusoria

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Function .onInit
  ${IfNot} ${AtLeastWin10}
    MessageBox MB_ICONSTOP "Lusoria needs Windows 10 or newer." /SD IDOK
    Abort
  ${EndIf}
!if ${ARCH} == "arm64"
  ${IfNot} ${IsNativeARM64}
    MessageBox MB_ICONSTOP "This is Lusoria for Arm PCs. Download the x64 installer for this PC." /SD IDOK
    Abort
  ${EndIf}
!else
  ; Arm PCs run x64 programs too, but get the faster arm64 installer from the site.
  ${IfNot} ${IsNativeAMD64}
  ${AndIfNot} ${IsNativeARM64}
    MessageBox MB_ICONSTOP "Lusoria needs 64-bit Windows." /SD IDOK
    Abort
  ${EndIf}
!endif
  SetRegView 64
FunctionEnd

; The tray app starts through Explorer so it runs as the signed-in user, not
; as the administrator who installed it: the server then sees that user's
; mapped drives and network share passwords.
Function StartLusoria
  Exec '"$WINDIR\explorer.exe" "$INSTDIR\lusoria-tray.exe"'
FunctionEnd

; Quitting the tray app stops the server too (it closes the server's stdin).
!macro StopLusoria
  nsExec::Exec 'taskkill /IM lusoria-tray.exe /F'
  Sleep 3000
  nsExec::Exec 'taskkill /IM lusoria.exe /F'
  Sleep 500
!macroend

; The project was called Matinee before. An install from then is replaced:
; its programs, shortcut, sign-in start and firewall rule go, and its data
; folder is moved by the tray app on its first start (cmd/lusoria-tray).
!define OLD_UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Matinee"
!macro RemoveMatinee
  nsExec::Exec 'taskkill /IM matinee-tray.exe /F'
  Sleep 2000
  nsExec::Exec 'taskkill /IM matinee.exe /F'
  ReadRegStr $0 HKLM "${OLD_UNINSTALL_KEY}" "InstallLocation"
  ${If} $0 != ""
    RMDir /r "$0\ffmpeg"
    RMDir /r "$0\games"
    Delete "$0\matinee.exe"
    Delete "$0\matinee-tray.exe"
    Delete "$0\LICENSE.txt"
    Delete "$0\uninstall.exe"
    RMDir "$0"
  ${EndIf}
  Delete "$SMPROGRAMS\Matinee.lnk"
  DeleteRegKey HKLM "${OLD_UNINSTALL_KEY}"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Matinee"
  nsExec::Exec 'netsh advfirewall firewall delete rule name="Matinee"'
!macroend

Section "Lusoria"
  SetShellVarContext all
  !insertmacro StopLusoria
  !insertmacro RemoveMatinee

  SetOutPath "$INSTDIR"
  ; ffmpeg\ is replaced whole, so libraries from an older FFmpeg don't linger.
  RMDir /r "$INSTDIR\ffmpeg"
  RMDir /r "$INSTDIR\games"
  File /r "${STAGE}\*.*"
  WriteUninstaller "$INSTDIR\uninstall.exe"

  CreateShortcut "$SMPROGRAMS\Lusoria.lnk" "$INSTDIR\lusoria-tray.exe" "" "$INSTDIR\lusoria-tray.exe" 0 SW_SHOWNORMAL "" "Start Lusoria"

  ; Phones, TVs and other computers at home reach the server on private
  ; networks. Public networks (a café's Wi-Fi) stay closed.
  nsExec::Exec 'netsh advfirewall firewall delete rule name="${FIREWALL_RULE}"'
  nsExec::ExecToLog 'netsh advfirewall firewall add rule name="${FIREWALL_RULE}" description="Lusoria media server" dir=in action=allow program="$INSTDIR\lusoria.exe" enable=yes profile=private,domain'

  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayName" "Lusoria"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "Publisher" "${PUBLISHER}"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\lusoria-tray.exe"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "URLInfoAbout" "https://lusoria.yeix.io"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "HelpLink" "https://lusoria.yeix.io/docs/getting-started/windows/"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKLM "${UNINSTALL_KEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKLM "${UNINSTALL_KEY}" "EstimatedSize" $0
SectionEnd

Function .onInstSuccess
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/update" $1
  ${IfNot} ${Errors}
    Call StartLusoria
  ${EndIf}
FunctionEnd

Function un.onInit
  SetRegView 64
FunctionEnd

Section "Uninstall"
  SetShellVarContext all
  !insertmacro StopLusoria

  nsExec::Exec 'netsh advfirewall firewall delete rule name="${FIREWALL_RULE}"'
  Delete "$SMPROGRAMS\Lusoria.lnk"
  DeleteRegKey HKLM "${UNINSTALL_KEY}"
  ; Starting at sign-in is set per user; this removes it for whoever uninstalls.
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Lusoria"

  RMDir /r "$INSTDIR\ffmpeg"
  RMDir /r "$INSTDIR\games"
  Delete "$INSTDIR\lusoria.exe"
  Delete "$INSTDIR\lusoria-tray.exe"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"

  ; The library (watch history, accounts, settings) stays unless asked, so
  ; reinstalling picks up where it left off.
  SetShellVarContext current
  ${If} ${FileExists} "$LOCALAPPDATA\Lusoria\*.*"
    MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Also delete your Lusoria library, accounts and settings in $LOCALAPPDATA\Lusoria?$\r$\n$\r$\nYour media files aren't touched either way." /SD IDNO IDNO keep
    RMDir /r "$LOCALAPPDATA\Lusoria"
    keep:
  ${EndIf}
SectionEnd
