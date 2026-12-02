; Unicode, so NSIS builds a Unicode installer and reads paths with any letters.
Unicode true

;NSIS Modern User Interface
;Quorum Studio Installer Script

;--------------------------------
;Include Modern UI

  !include "MUI2.nsh"
  !include "FileFunc.nsh"
;--------------------------------
;General

;--------------------------------
;What InstallerBuilder gives this script, with makensis -D options (such as
;-DVERSION=8.5.0). Each has a default, for building it by hand from this
;folder with Quorum Studio beside InstallerBuilder.
;
;  STUDIO           the Quorum Studio folder, with Run, Library, Resources...
;  JDK              the Windows JDK, installed as Java\jdk
;  LAUNCHER         QuorumStudio.exe, which Run.nsi makes
;  OUTPUT           where the installer goes
;  VERSION          the version, such as 8.5.0
;  PRODUCT_VERSION  the version with four numbers, such as 8.5.0.0
;  SIGN             a command that signs a program named after it. Given
;                   this, the uninstaller and then the installer are signed
;                   as they're made (NSIS 3.08 or later).

    !ifndef STUDIO
        !define STUDIO "..\..\..\QuorumStudio"
    !endif
    !ifndef JDK
        !define JDK "${STUDIO}\Java\jdk"
    !endif
    !ifndef LAUNCHER
        !define LAUNCHER "..\Build\Work\QuorumStudio.exe"
    !endif
    !ifndef OUTPUT
        !define OUTPUT "..\Build\Quorum-Studio-Windows.exe"
    !endif
    !ifndef VERSION
        !define VERSION "8.0.3"
    !endif
    !ifndef PRODUCT_VERSION
        !define PRODUCT_VERSION "${VERSION}.0"
    !endif
    !define REGISTRY_KEY "Software\QuorumStudio"

    VIProductVersion "${PRODUCT_VERSION}"
    VIFileVersion "${PRODUCT_VERSION}"
    VIAddVersionKey "FileVersion" "${VERSION}"
    VIAddVersionKey  "ProductVersion" "${VERSION}"
    VIAddVersionKey "ProductName" "Quorum Studio"
    VIAddVersionKey "LegalCopyright" "(C) Andreas Stefik and William Allee"
    VIAddVersionKey "FileDescription" "Quorum Studio is an integrated development environment and game editor for all users."

  Name "Quorum Studio"
  Caption "Quorum Studio ${VERSION} Installer"
  Icon "quorum.ico"
  OutFile "${OUTPUT}"

  ;The uninstaller is made inside the installer, so it's signed as it's
  ;made, and the installer once it's written. A sign that fails stops the
  ;build.
  !ifdef SIGN
    !uninstfinalize '${SIGN} "%1"' = 0
    !finalize '${SIGN} "%1"' = 0
  !endif

  ;Default installation folder
  InstallDir "$PROGRAMFILES64\QuorumStudio"
  
  ;Get installation folder from registry if available
  InstallDirRegKey HKCU ${REGISTRY_KEY} ""

  ;Request application privileges for Windows Vista
  RequestExecutionLevel admin

;--------------------------------
;Variables

  Var StartMenuFolder

;--------------------------------
;Interface Settings

  !define MUI_ABORTWARNING

;--------------------------------
;Pages

  !insertmacro MUI_PAGE_LICENSE "License.txt"
  !insertmacro MUI_PAGE_COMPONENTS
  !insertmacro MUI_PAGE_DIRECTORY
  
  ;Start Menu Folder Page Configuration
  !define MUI_STARTMENUPAGE_DEFAULTFOLDER "Quorum Studio"
  !define MUI_STARTMENUPAGE_REGISTRY_ROOT "HKCU" 
  !define MUI_STARTMENUPAGE_REGISTRY_KEY ${REGISTRY_KEY}
  !define MUI_STARTMENUPAGE_REGISTRY_VALUENAME "Start Menu Folder"

  !insertmacro MUI_PAGE_STARTMENU Application $StartMenuFolder
  
  !insertmacro MUI_PAGE_INSTFILES
  
  !insertmacro MUI_UNPAGE_CONFIRM
  !insertmacro MUI_UNPAGE_INSTFILES

;--------------------------------
;Languages
 
  !insertmacro MUI_LANGUAGE "English"

;--------------------------------
;Installer Sections

XPStyle on

Function .onInit
	# the plugins dir is automatically deleted when the installer exits
	InitPluginsDir
	File /oname=$PLUGINSDIR\Quorum.bmp "${STUDIO}\Resources\Graphics\Interface\Quorum.bmp"

	splash::show 1000 $PLUGINSDIR\Quorum

	Pop $0 ; $0 has '1' if the user closed the splash screen early,
			; '0' if everything closed normally, and '-1' if some error occurred.
FunctionEnd

Section "Core" SecDummy

  SetOutPath "$INSTDIR"
  
  ;Delete the old version's folders so files a newer Studio no longer has
  ;don't stay behind (an old Android template file, an old jar or native,
  ;an older JDK's files). Each is copied in again below.
  RMDir /r $INSTDIR\Library
  RMDir /r $INSTDIR\External
  RMDir /r $INSTDIR\Resources
  RMDir /r $INSTDIR\Templates
  RMDir /r $INSTDIR\libraries
  RMDir /r $INSTDIR\jni
  RMDir /r $INSTDIR\Java
  ;if they have the jdk8 jre, kill it, if you have to
  RMDir /r $INSTDIR\jre
  
  ;Studio's files. A missing one stops the build, rather than making an
  ;installer without it. Each folder is copied as folder\*.* into its own
  ;place: File /r "folder\Library" would also take every folder named
  ;Library anywhere under that folder (such as one in a Mac build).
  File "${LAUNCHER}"
  File quorum.ico
  File /r "${STUDIO}\Run\*.*"
  SetOutPath "$INSTDIR\External"
  File /r "${STUDIO}\External\*.*"
  SetOutPath "$INSTDIR\Library"
  File /r "${STUDIO}\Library\*.*"
  SetOutPath "$INSTDIR\Resources"
  File /r "${STUDIO}\Resources\*.*"
  SetOutPath "$INSTDIR\Templates"
  File /r "${STUDIO}\Templates\*.*"

  ;The Windows JDK, as Java\jdk, where the launcher looks for it.
  SetOutPath "$INSTDIR\Java\jdk"
  File /r "${JDK}\*.*"
  SetOutPath "$INSTDIR"

  ;Store installation folder
  WriteRegStr HKCU ${REGISTRY_KEY} "" $INSTDIR

  ; Quorum Project file Association
    WriteRegStr HKCR ".qp" "" "QuorumStudio.Project"
    WriteRegStr HKCR "QuorumStudio.Project" "" "Quorum Studio Project File"
    WriteRegStr HKCR "QuorumStudio.Project\shell" "" "Play"
    WriteRegStr HKCR "QuorumStudio.Project\shell\Play\command" "" '"$INSTDIR\QuorumStudio.exe" "%1"' 
    WriteRegStr HKCR "QuorumStudio.Project\DefaultIcon" "" "$INSTDIR\quorum.ico"
    Call RefreshShellIcons



  ;${registerExtension} "$INSTDIR\QuorumStudio.exe" ".qp" "Quorum Project File"

  ;Create uninstaller
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  
  
  ;;${unregisterExtension} ".qp" "Quorum Project File"

  !insertmacro MUI_STARTMENU_WRITE_BEGIN Application
    
    ;Create shortcuts
    CreateDirectory "$SMPROGRAMS\$StartMenuFolder"
    CreateShortCut "$SMPROGRAMS\$StartMenuFolder\Quorum Studio.lnk" "$INSTDIR\QuorumStudio.exe" "" "$INSTDIR\quorum.ico"
    CreateShortcut "$SMPROGRAMS\$StartMenuFolder\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
  
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\QuorumStudio" \
                 "DisplayName" "Quorum Studio"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\QuorumStudio" \
                 "UninstallString" "$\"$INSTDIR\uninstall.exe$\""
  !insertmacro MUI_STARTMENU_WRITE_END

SectionEnd



;--------------------------------
;Descriptions

    ;!define MUI_FINISHPAGE_RUN "$INSTDIR\QuorumStudio.exe"
    ;!insertmacro MUI_PAGE_FINISH

  ;Language strings
  LangString DESC_SecDummy ${LANG_ENGLISH} "Introduction."

  ;Assign language strings to sections
  !insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
    !insertmacro MUI_DESCRIPTION_TEXT ${SecDummy} $(DESC_SecDummy)
  !insertmacro MUI_FUNCTION_DESCRIPTION_END
  
;--------------------------------
;Uninstaller Section

Section "Uninstall"

  ;ADD YOUR OWN FILES HERE...

  Delete "$INSTDIR\Uninstall.exe"

  RMDir /r "$INSTDIR"
  RMDir /r "$APPDATA\Quorum Studio"

  !insertmacro MUI_STARTMENU_GETFOLDER Application $StartMenuFolder
    
  Delete "$SMPROGRAMS\$StartMenuFolder\Quorum Studio.lnk"
  Delete "$SMPROGRAMS\$StartMenuFolder\Uninstall.lnk"
  RMDir "$SMPROGRAMS\$StartMenuFolder"

  DeleteRegKey HKCR "QuorumStudio.Project"
  DeleteRegKey HKCR "QuorumStudio.Project\shell\Play\command"
  ;Call RefreshShellIcons


  DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\QuorumStudio"
  
  DeleteRegKey /ifempty HKCU ${REGISTRY_KEY}

SectionEnd

Function RefreshShellIcons
  !define SHCNE_ASSOCCHANGED 0x08000000
  !define SHCNF_IDLIST 0
  System::Call 'shell32.dll::SHChangeNotify(i, i, i, i) v (${SHCNE_ASSOCCHANGED}, ${SHCNF_IDLIST}, 0, 0)'
FunctionEnd
