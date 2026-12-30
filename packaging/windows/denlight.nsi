; The Denlight installer for Windows. scripts/package-windows.sh builds it:
;   makensis -DVERSION=0.1.8 -DNUMVER=0.1.8.0 -DARCH=x64 -DSTAGE=<folder> -DOUTFILE=<exe> [-DSIGN=<command>] denlight.nsi
; STAGE holds denlight.exe, denlight-tray.exe, ffmpeg\, games\ and LICENSE.txt.
;
; Flags: /S installs without questions, /update (with /S) starts Denlight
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

!define NAME "Denlight"
!define PUBLISHER "Yeix"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Denlight"
!define FIREWALL_RULE "Denlight"

; Each signs what makensis writes, when signing is set up (scripts/sign-windows.sh).
!ifdef SIGN
  !finalize '${SIGN} "%1"'
  !uninstfinalize '${SIGN} "%1"'
!endif

Name "${NAME}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\Denlight"
InstallDirRegKey HKLM "${UNINSTALL_KEY}" "InstallLocation"
BrandingText "Denlight ${VERSION}"

VIProductVersion "${NUMVER}"
VIAddVersionKey "ProductName" "Denlight"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "Denlight ${VERSION} setup"
VIAddVersionKey "CompanyName" "${PUBLISHER}"
VIAddVersionKey "LegalCopyright" "AGPL-3.0-or-later"

!define MUI_ICON "denlight.ico"
!define MUI_UNICON "denlight.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TEXT "This installs Denlight ${VERSION}, the media server for your movies, shows, music and audiobooks.$\r$\n$\r$\nIt runs in the background from an icon next to the clock, and you use it from your browser and the Denlight apps."
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "Start Denlight"
!define MUI_FINISHPAGE_RUN_FUNCTION StartDenlight

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Function .onInit
  ${IfNot} ${AtLeastWin10}
    MessageBox MB_ICONSTOP "Denlight needs Windows 10 or newer." /SD IDOK
    Abort
  ${EndIf}
!if ${ARCH} == "arm64"
  ${IfNot} ${IsNativeARM64}
    MessageBox MB_ICONSTOP "This is Denlight for Arm PCs. Download the x64 installer for this PC." /SD IDOK
    Abort
  ${EndIf}
!else
  ; Arm PCs run x64 programs too, but get the faster arm64 installer from the site.
  ${IfNot} ${IsNativeAMD64}
  ${AndIfNot} ${IsNativeARM64}
    MessageBox MB_ICONSTOP "Denlight needs 64-bit Windows." /SD IDOK
    Abort
  ${EndIf}
!endif
  SetRegView 64
FunctionEnd

; The tray app starts through Explorer so it runs as the signed-in user, not
; as the administrator who installed it: the server then sees that user's
; mapped drives and network share passwords.
Function StartDenlight
  Exec '"$WINDIR\explorer.exe" "$INSTDIR\denlight-tray.exe"'
FunctionEnd

; Quitting the tray app stops the server too (it closes the server's stdin).
!macro StopDenlight
  nsExec::Exec 'taskkill /IM denlight-tray.exe /F'
  Sleep 3000
  nsExec::Exec 'taskkill /IM denlight.exe /F'
  Sleep 500
!macroend

; The project was called Matinee before. An install from then is replaced:
; its programs, shortcut, sign-in start and firewall rule go, and its data
; folder is moved by the tray app on its first start (cmd/denlight-tray).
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

Section "Denlight"
  SetShellVarContext all
  !insertmacro StopDenlight
  !insertmacro RemoveMatinee

  SetOutPath "$INSTDIR"
  ; ffmpeg\ is replaced whole, so libraries from an older FFmpeg don't linger.
  RMDir /r "$INSTDIR\ffmpeg"
  RMDir /r "$INSTDIR\games"
  File /r "${STAGE}\*.*"
  WriteUninstaller "$INSTDIR\uninstall.exe"

  CreateShortcut "$SMPROGRAMS\Denlight.lnk" "$INSTDIR\denlight-tray.exe" "" "$INSTDIR\denlight-tray.exe" 0 SW_SHOWNORMAL "" "Start Denlight"

  ; Phones, TVs and other computers at home reach the server on private
  ; networks. Public networks (a café's Wi-Fi) stay closed.
  nsExec::Exec 'netsh advfirewall firewall delete rule name="${FIREWALL_RULE}"'
  nsExec::ExecToLog 'netsh advfirewall firewall add rule name="${FIREWALL_RULE}" description="Denlight media server" dir=in action=allow program="$INSTDIR\denlight.exe" enable=yes profile=private,domain'

  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayName" "Denlight"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "Publisher" "${PUBLISHER}"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\denlight-tray.exe"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "URLInfoAbout" "https://denlight.yeix.io"
  WriteRegStr HKLM "${UNINSTALL_KEY}" "HelpLink" "https://denlight.yeix.io/docs/getting-started/windows/"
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
    Call StartDenlight
  ${EndIf}
FunctionEnd

Function un.onInit
  SetRegView 64
FunctionEnd

Section "Uninstall"
  SetShellVarContext all
  !insertmacro StopDenlight

  nsExec::Exec 'netsh advfirewall firewall delete rule name="${FIREWALL_RULE}"'
  Delete "$SMPROGRAMS\Denlight.lnk"
  DeleteRegKey HKLM "${UNINSTALL_KEY}"
  ; Starting at sign-in is set per user; this removes it for whoever uninstalls.
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Denlight"

  RMDir /r "$INSTDIR\ffmpeg"
  RMDir /r "$INSTDIR\games"
  Delete "$INSTDIR\denlight.exe"
  Delete "$INSTDIR\denlight-tray.exe"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"

  ; The library (watch history, accounts, settings) stays unless asked, so
  ; reinstalling picks up where it left off.
  SetShellVarContext current
  ${If} ${FileExists} "$LOCALAPPDATA\Denlight\*.*"
    MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Also delete your Denlight library, accounts and settings in $LOCALAPPDATA\Denlight?$\r$\n$\r$\nYour media files aren't touched either way." /SD IDNO IDNO keep
    RMDir /r "$LOCALAPPDATA\Denlight"
    keep:
  ${EndIf}
SectionEnd
