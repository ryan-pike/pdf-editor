@echo off
setlocal EnableDelayedExpansion
set "outdir=%~dp1"
:: Check if files were dropped
if "%~1"=="" (
    echo Drag and drop PDF files onto this script.
    pause
    exit /b
)

echo =====================================================
echo PDFs Received:
echo =====================================================

:: Build a numbered list of all dropped PDFs
set i=0
for %%F in (%*) do (
    set /a i+=1
    set file[!i!]=%%~fF
    echo !i!: %%~nxF
)

set total=%i%

echo =====================================================
echo Total files: %total%
echo.

:: *** IMPORTANT ***
:: Force a pause BEFORE asking for input
:: Some terminals skip the prompt if not given a moment to flush
echo Press ENTER to continue...
pause >nul

:: Ask for custom order
echo Enter the order you want to merge the PDFs in.
echo Example: 3 1 2
echo Or press 0 to keep the current order exactly as listed.
set /p order="Order: "

:: If the user presses 0, auto-generate order 1 2 3 ... %total%
if "%order%"=="0" (
    set order=
    for /L %%i in (1,1,%total%) do (
        set order=!order! %%i
    )
)

:: Ask for output filename
echo.
set /p output="Enter output filename (e.g., result.pdf): "

echo.
echo Merging order: %order%
echo Output file: %output%
echo.

:: Build file list in chosen order
set files=
for %%N in (%order%) do (
    set files=!files! "!file[%%N]!"
)

:: Calculate initial file sizes 

set "size_old=0"
for %%A in (%files%) do (
	for %%B in ("%%~A") do (
		set /a size_old+=%%~zB
)
)

echo.
echo Choose compression level:
echo 0 = None (no compression)
echo 1 = screen  (smallest size, lowest quality)
echo 2 = ebook   (good balance)
echo 3 = printer (higher quality)
echo 4 = default (normal)
set /p level="Enter 0-4: "

if "%level%"=="0" (
    set compress=
) 
if "%level%"=="1" set compress=-dPDFSETTINGS=/screen
if "%level%"=="2" set compress=-dPDFSETTINGS=/ebook
if "%level%"=="3" set compress=-dPDFSETTINGS=/printer
if "%level%"=="4" set compress=-dPDFSETTINGS=/default

echo Using compression: %compress%
:: Run Ghostscript
gswin64c -dBATCH -dNOPAUSE -dSAFER -dQUIET -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dAutoRotatePages=/None %compress% -sOutputFile="%output%" %files%

echo.
echo Done! Created "%output%"
set "filepath=%outdir%%output%"
:: Preview 
echo Preview in Edge? 
echo 0 = No
echo 1 = Yes 
set /p level="Enter 0-1:"

if "%level%" =="1" (
start "" msedge "%filepath%"
)

:: --- Compute Savings ----
for %%X in ("%output%") do set "size_new=%%~zX"
set /a saved=(size_old / 1000000) - (size_new / 1000000)
set /a percent=(saved *100) / (size_old / 1000000)

echo. 
echo Compression Results:
echo Original Size: %size_old% b
echo New Size %size_new% b
echo Saved: %saved% mb -- (%percent%%% smaller)
echo.

pause
