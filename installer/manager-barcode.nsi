; Manager Barcode installer (NSIS 3, per-user, no admin needed)
; Two channels: test and main. Build with:
;   makensis /DCHANNEL=test /DVERSION=26.12.25 manager-barcode.nsi
; The app files must be in ..\payload (flat), the launcher files in ..\launcher,
; and installer\manifest.txt must list the top-level file names of ..\payload.

Unicode true
!include "MUI2.nsh"

!ifndef CHANNEL
  !define CHANNEL "main"
!endif
!ifndef VERSION
  !define VERSION "0.0.0"
!endif

!if "${CHANNEL}" == "test"
  !define APPNAME "Manager Barcode (تجربة)"
  !define APPID "ManagerBarcodeTest"
  !define SHORTCUT "Manager Barcode (تجربة)"
  !define INSTALLDIR "$LOCALAPPDATA\Programs\ManagerBarcode-Test"
!else
  !define APPNAME "Manager Barcode"
  !define APPID "ManagerBarcode"
  !define SHORTCUT "Manager Barcode"
  !define INSTALLDIR "$LOCALAPPDATA\Programs\ManagerBarcode"
!endif

Name "${APPNAME}"
OutFile "dist\Manager-Barcode-Setup.exe"
InstallDir "${INSTALLDIR}"
InstallDirRegKey HKCU "Software\${APPID}" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
Icon "..\assets\manager.ico"
UninstallIcon "..\assets\manager.ico"
ShowInstDetails show
ShowUninstDetails show
BrandingText "${APPNAME} ${VERSION}"

!define MUI_WELCOMEPAGE_TITLE "${APPNAME}"
!define MUI_WELCOMEPAGE_TEXT "البرنامج هيتثبت على الجهاز ده.$\r$\n$\r$\nبياناتك بتتخزن في Documents\Manager.io (بره مجلد البرنامج)، فالتحديث أو إلغاء التثبيت مش بيأثر عليها.$\r$\n$\r$\nالتحديثات بتنزل لوحدها لما تفتح البرنامج."
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\ManagerBarcode.cmd"
!define MUI_FINISHPAGE_RUN_TEXT "افتح Manager Barcode دلوقتي"
!define MUI_FINISHPAGE_SHOWREADME "$INSTDIR\README-AR.txt"
!define MUI_FINISHPAGE_SHOWREADME_TEXT "اقرا تعليمات الاستخدام"
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Arabic"

Section "Install"
  SetOutPath "$INSTDIR"
  File "..\launcher\ManagerBarcode.cmd"
  File "..\launcher\updater.ps1"
  File "..\assets\manager.ico"
  File "README-AR.txt"
  File "manifest.txt"

  FileOpen $0 "$INSTDIR\channel.txt" w
  FileWrite $0 "${CHANNEL}"
  FileClose $0

  FileOpen $0 "$INSTDIR\version.json" w
  FileWrite $0 '{"version":"${VERSION}","channel":"${CHANNEL}"}'
  FileClose $0

  SetOutPath "$INSTDIR\app"
  File /r "..\payload\*"

  CreateDirectory "$SMPROGRAMS\${SHORTCUT}"
  CreateShortCut "$SMPROGRAMS\${SHORTCUT}\${SHORTCUT}.lnk" "$INSTDIR\ManagerBarcode.cmd" "" "$INSTDIR\manager.ico" 0
  CreateShortCut "$SMPROGRAMS\${SHORTCUT}\Uninstall ${SHORTCUT}.lnk" "$INSTDIR\Uninstall.exe"
  CreateShortCut "$DESKTOP\${SHORTCUT}.lnk" "$INSTDIR\ManagerBarcode.cmd" "" "$INSTDIR\manager.ico" 0

  WriteUninstaller "$INSTDIR\Uninstall.exe"

  WriteRegStr HKCU "Software\${APPID}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\${APPID}" "Version" "${VERSION}"
  WriteRegStr HKCU "Software\${APPID}" "Channel" "${CHANNEL}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "DisplayName" "${APPNAME}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "DisplayIcon" "$INSTDIR\manager.ico"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "Publisher" "Alaakady"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  Delete "$DESKTOP\${SHORTCUT}.lnk"
  Delete "$SMPROGRAMS\${SHORTCUT}\${SHORTCUT}.lnk"
  Delete "$SMPROGRAMS\${SHORTCUT}\Uninstall ${SHORTCUT}.lnk"
  RMDir "$SMPROGRAMS\${SHORTCUT}"

  RMDir /r "$INSTDIR\app"
  RMDir /r "$INSTDIR\app.old"
  RMDir /r "$INSTDIR\app.new"
  RMDir /r "$INSTDIR\logs"
  Delete "$INSTDIR\ManagerBarcode.cmd"
  Delete "$INSTDIR\updater.ps1"
  Delete "$INSTDIR\manager.ico"
  Delete "$INSTDIR\README-AR.txt"
  Delete "$INSTDIR\manifest.txt"
  Delete "$INSTDIR\channel.txt"
  Delete "$INSTDIR\version.json"
  Delete "$INSTDIR\Uninstall.exe"

  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}"
  DeleteRegKey HKCU "Software\${APPID}"
  RMDir "$INSTDIR"
SectionEnd
