@echo off
setlocal
set "VER=1.4"
title Little Blaster %VER% - Build APK
echo ================================================
echo   Little Blaster - Android APK builder
echo   First run downloads ~1 GB of tools (one time only)
echo ================================================
echo.

set "TOOLS=C:\AndroidBuild"
set "SRC=%~dp0"
set "WORK=%TOOLS%\BlasterApp"
set "JDK=%TOOLS%\jdk"
set "SDK=%TOOLS%\sdk"
set "GRADLE_USER_HOME=%TOOLS%\gradle-home"
set "ANDROID_USER_HOME=%TOOLS%\android-home"
if not exist "%TOOLS%" mkdir "%TOOLS%" || goto :fail

echo [1/5] Java 17...
set "JDK="
for /d %%D in ("%TOOLS%\jdk\*" "%TOOLS%\jdk_tmp\*") do if exist "%%D\bin\java.exe" set "JDK=%%D"
if not defined JDK (
  if not exist "%TOOLS%\jdk.zip" curl -L --fail --ssl-no-revoke --retry 3 -o "%TOOLS%\jdk.zip" "https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jdk/hotspot/normal/eclipse" || goto :fail
  if not exist "%TOOLS%\jdk" mkdir "%TOOLS%\jdk"
  tar -xf "%TOOLS%\jdk.zip" -C "%TOOLS%\jdk" || (del "%TOOLS%\jdk.zip" & goto :fail)
  for /d %%D in ("%TOOLS%\jdk\*") do if exist "%%D\bin\java.exe" set "JDK=%%D"
)
if not defined JDK goto :fail
echo     Java found: %JDK%
set "JAVA_HOME=%JDK%"
set "PATH=%JDK%\bin;%PATH%"

echo [2/5] Android command-line tools...
set "SDKM=%SDK%\cmdline-tools\cmdline-tools\bin\sdkmanager.bat"
if exist "%SDK%\cmdline-tools\latest\bin\sdkmanager.bat" set "SDKM=%SDK%\cmdline-tools\latest\bin\sdkmanager.bat"
if not exist "%SDKM%" (
  if not exist "%TOOLS%\clt.zip" curl -L --fail --ssl-no-revoke --retry 3 -o "%TOOLS%\clt.zip" "https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip" || goto :fail
  if not exist "%SDK%\cmdline-tools" mkdir "%SDK%\cmdline-tools"
  tar -xf "%TOOLS%\clt.zip" -C "%SDK%\cmdline-tools" || (del "%TOOLS%\clt.zip" & goto :fail)
)
if not exist "%SDKM%" goto :fail
set "ANDROID_HOME=%SDK%"
set "ANDROID_SDK_ROOT=%SDK%"

echo [3/5] Android SDK packages (accepting licenses)...
if not exist "%SDK%\platforms\android-35\android.jar" (
  (for /l %%i in (1,1,40) do @echo y) | call "%SDKM%" --sdk_root="%SDK%" --licenses >nul
  call "%SDKM%" --sdk_root="%SDK%" "platforms;android-35" "build-tools;34.0.0" || goto :fail
)

echo [4/5] Copying project to %WORK% ...
robocopy "%SRC%." "%WORK%" /E /XD build .gradle /XF *.apk Build-APK.bat /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :fail
> "%WORK%\local.properties" echo sdk.dir=%SDK:\=\\%

echo [5/5] Building APK (first time takes a few minutes)...
cd /d "%WORK%"
call gradlew.bat assembleDebug --no-daemon || goto :fail
copy /y "%WORK%\app\build\outputs\apk\debug\app-debug.apk" "%SRC%LittleBlaster-%VER%.apk" >nul || goto :fail

echo.
echo ================================================
echo   DONE!  APK is ready:
echo   %SRC%LittleBlaster-%VER%.apk
echo ================================================
explorer /select,"%SRC%LittleBlaster-%VER%.apk"
pause
exit /b 0

:fail
echo.
echo ************************************************
echo   Something went wrong.
echo   Take a screenshot of this window and send it to Claude.
echo ************************************************
pause
exit /b 1
