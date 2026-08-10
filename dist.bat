@echo off

setlocal enabledelayedexpansion

rem ---------------------------------------------------------------------------
rem Locate cmake. Only the Visual Studio installer's copy is present on some
rem machines, and that is not on PATH.
rem ---------------------------------------------------------------------------
set "CMAKE="
where cmake >nul 2>&1 && set "CMAKE=cmake"
if not defined CMAKE if exist "%ProgramFiles%\CMake\bin\cmake.exe" set "CMAKE=%ProgramFiles%\CMake\bin\cmake.exe"
if not defined CMAKE if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe" set "CMAKE=%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
if not defined CMAKE if exist "%ProgramFiles%\Microsoft Visual Studio\2022\Community\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe" set "CMAKE=%ProgramFiles%\Microsoft Visual Studio\2022\Community\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
if not defined CMAKE (
    echo ERROR: cmake was not found. Install it from https://cmake.org/download/
    exit /b 1
)

rem ---------------------------------------------------------------------------
rem Locate 7-Zip. The installer does not add itself to PATH.
rem ---------------------------------------------------------------------------
set "SEVENZIP="
where 7z >nul 2>&1 && set "SEVENZIP=7z"
if not defined SEVENZIP if exist "%ProgramFiles%\7-Zip\7z.exe" set "SEVENZIP=%ProgramFiles%\7-Zip\7z.exe"
if not defined SEVENZIP if exist "%ProgramFiles(x86)%\7-Zip\7z.exe" set "SEVENZIP=%ProgramFiles(x86)%\7-Zip\7z.exe"
if not defined SEVENZIP (
    echo ERROR: 7z was not found. Install 7-Zip from https://www.7-zip.org/
    exit /b 1
)

rem ---------------------------------------------------------------------------
rem Configure. No -G is passed, so CMake selects the newest Visual Studio it
rem finds, which keeps this working across VS versions. Set GENERATOR to pin one.
rem TOOLSET defaults to v142 to match past releases; if that component is not
rem installed the configure is retried with the generator's default toolset.
rem ---------------------------------------------------------------------------
if not defined TOOLSET set "TOOLSET=v142"

set "GENARG="
if defined GENERATOR set "GENARG=-G "%GENERATOR%""

if exist build\CMakeCache.txt del /q build\CMakeCache.txt

echo Configuring with toolset %TOOLSET% ...
"%CMAKE%" -B build %GENARG% -A x64 -T %TOOLSET% -DRELEASE_USE_STATIC_CRT=OFF -DRELEASE_USE_LTO=ON .
if errorlevel 1 (
    echo.
    echo Toolset %TOOLSET% is unavailable, retrying with the default toolset.
    echo Install "MSVC v142 build tools" in the Visual Studio installer to match past releases.
    echo.
    if exist build\CMakeCache.txt del /q build\CMakeCache.txt
    "%CMAKE%" -B build %GENARG% -A x64 -DRELEASE_USE_STATIC_CRT=OFF -DRELEASE_USE_LTO=ON .
    if errorlevel 1 (
        echo ERROR: cmake configure failed.
        exit /b 1
    )
)

"%CMAKE%" --build build --config Release
if errorlevel 1 (
    echo ERROR: build failed.
    exit /b 1
)

rem ---------------------------------------------------------------------------
rem Package. The staging folders and archives are removed first: 7z adds to an
rem existing archive rather than replacing it, so without this a rerun would
rem carry over files that are no longer produced.
rem ---------------------------------------------------------------------------
IF NOT EXIST dist mkdir dist
if exist dist\Boss rmdir /s /q dist\Boss
if exist dist\Minimap rmdir /s /q dist\Minimap
if exist dist\Boss.zip del /q dist\Boss.zip
if exist dist\Minimap.zip del /q dist\Minimap.zip
mkdir dist\Boss
mkdir dist\Minimap

pushd dist\Boss
copy /y ..\..\build\bin\EROverlay.dll .
IF NOT EXIST overlays mkdir overlays
copy /y ..\..\build\bin\overlays\Boss.dll overlays\
rem The bundled README lists injector.exe as one of the install methods.
copy /y ..\..\build\bin\injector.exe .
copy /y ..\..\src\boss\README.md .
copy /y ..\..\LICENSE .
IF NOT EXIST configs mkdir configs
copy /y ..\..\configs\boss.ini configs\
copy /y ..\..\configs\common.ini configs\
copy /y ..\..\configs\input.ini configs\
copy /y ..\..\configs\style.ini configs\
IF NOT EXIST data mkdir data
xcopy /y /e ..\..\src\boss\data\* data\
rem The data generator scripts are development only.
if exist data\gen rmdir /s /q data\gen
"%SEVENZIP%" a -tzip -r -mx=9 ..\Boss.zip
popd

pushd dist\Minimap
copy /y ..\..\build\bin\EROverlay.dll .
IF NOT EXIST overlays mkdir overlays
copy /y ..\..\build\bin\overlays\Minimap.dll overlays\
copy /y ..\..\src\minimap\README.md .
copy /y ..\..\LICENSE .
IF NOT EXIST configs mkdir configs
copy /y ..\..\configs\minimap.ini configs\
IF NOT EXIST data mkdir data
xcopy /y /e ..\..\src\minimap\data\* data\
"%SEVENZIP%" a -tzip -r -mx=9 ..\Minimap.zip
popd

echo.
echo Done:
if exist dist\Boss.zip echo   dist\Boss.zip
if exist dist\Minimap.zip echo   dist\Minimap.zip

endlocal
