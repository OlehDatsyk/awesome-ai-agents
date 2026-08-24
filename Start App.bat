@echo off
setlocal enabledelayedexpansion
title Awesome AI Agents - Startup
cd /d "%~dp0"

echo ===================================================================
echo   Awesome AI Agents - Startup (Windows) (Was made by Oleh Datsyk)
echo ===================================================================
echo.

REM ----------------------------------------------------------------
REM 1. Verify Python is installed
REM ----------------------------------------------------------------
echo [1/6] Checking for Python...
where python >nul 2>&1
if errorlevel 1 (
    echo.
    echo [ERROR] Python was not found on your system, or it is not on PATH.
    echo Please install Python from https://www.python.org/downloads/
    echo IMPORTANT: during setup, tick "Add python.exe to PATH".
    echo.
    pause
    exit /b 1
)
python --version
echo Python found.
echo.

REM ----------------------------------------------------------------
REM 2. Create a virtual environment if necessary
REM ----------------------------------------------------------------
echo [2/6] Checking for virtual environment...
if not exist ".venv\Scripts\activate.bat" (
    echo No virtual environment found. Creating one now in .venv ...
    python -m venv .venv
    if errorlevel 1 (
        echo.
        echo [ERROR] Failed to create the virtual environment.
        pause
        exit /b 1
    )
    echo Virtual environment created.
) else (
    echo Virtual environment already exists.
)
echo.

REM ----------------------------------------------------------------
REM 3. Activate it
REM ----------------------------------------------------------------
echo [3/6] Activating virtual environment...
call ".venv\Scripts\activate.bat"
if errorlevel 1 (
    echo.
    echo [ERROR] Failed to activate the virtual environment.
    pause
    exit /b 1
)
echo Virtual environment activated.
echo.

REM ----------------------------------------------------------------
REM 4. Install missing dependencies
REM ----------------------------------------------------------------
echo [4/6] Checking dependencies...
python -c "import anthropic" >nul 2>&1
if errorlevel 1 (
    echo Installing required package: anthropic ...
    pip install anthropic
    if errorlevel 1 (
        echo.
        echo [ERROR] Failed to install dependencies. Check your internet connection.
        pause
        exit /b 1
    )
) else (
    echo Dependencies already installed.
)
echo.

REM ----------------------------------------------------------------
REM 5. Verify the .env file and load ANTHROPIC_API_KEY
REM ----------------------------------------------------------------
echo [5/6] Checking for .env file...
if not exist ".env" (
    echo.
    echo [WARNING] No .env file found in the project root.
    echo The example app needs an ANTHROPIC_API_KEY to talk to Claude.
    echo.
    echo Create a file named ".env" in this folder containing one line:
    echo     ANTHROPIC_API_KEY=your_actual_key_here
    echo.
    echo See INSTRUCTION.md, section 8-9, for full details.
    echo.
    pause
    exit /b 1
)

REM Load ANTHROPIC_API_KEY out of .env into this session (simple KEY=VALUE parser)
set "FOUND_KEY="
for /f "usebackq tokens=1,* delims==" %%A in (".env") do (
    if /I "%%A"=="ANTHROPIC_API_KEY" (
        set "ANTHROPIC_API_KEY=%%B"
        set "FOUND_KEY=1"
    )
)

if not defined FOUND_KEY (
    echo.
    echo [WARNING] .env file found, but no ANTHROPIC_API_KEY entry was found inside it.
    echo Add a line like: ANTHROPIC_API_KEY=your_actual_key_here
    echo.
    pause
    exit /b 1
)
echo .env file found and API key loaded.
echo.

REM ----------------------------------------------------------------
REM 6. Launch the application
REM ----------------------------------------------------------------
echo [6/6] Launching the example agent (examples\run_example.py)...
echo ------------------------------------------------------------
echo.
cd examples
python run_example.py
set "APP_EXIT_CODE=%errorlevel%"
cd ..

echo.
echo ------------------------------------------------------------
if not "%APP_EXIT_CODE%"=="0" (
    echo [ERROR] The application exited with an error ^(code %APP_EXIT_CODE%^).
    echo Check the messages above, and see INSTRUCTION.md section 13, Troubleshooting.
) else (
    echo The application closed normally.
)
echo.
pause
