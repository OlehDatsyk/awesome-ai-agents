#!/bin/bash
# Awesome AI Agents - Startup (macOS)
# Double-click this file to run. If macOS blocks it the first time,
# right-click -> Open -> confirm Open (see INSTRUCTION.md, Troubleshooting).

set -u
cd "$(dirname "$0")"

echo "================================================================="
echo "  Awesome AI Agents - Startup (macOS) (Was made by Oleh Datsyk)"
echo "================================================================="
echo

pause_and_exit() {
    echo
    read -n 1 -s -r -p "Press any key to close this window..."
    echo
    exit 1
}

# ----------------------------------------------------------------
# 1. Verify Python is installed
# ----------------------------------------------------------------
echo "[1/6] Checking for Python..."
PYTHON_BIN=""
if command -v python3 >/dev/null 2>&1; then
    PYTHON_BIN="python3"
elif command -v python >/dev/null 2>&1; then
    PYTHON_BIN="python"
fi

if [ -z "$PYTHON_BIN" ]; then
    echo
    echo "[ERROR] Python was not found on your system."
    echo "Please install Python from https://www.python.org/downloads/"
    pause_and_exit
fi
"$PYTHON_BIN" --version
echo "Python found ($PYTHON_BIN)."
echo

# ----------------------------------------------------------------
# 2. Create a virtual environment if necessary
# ----------------------------------------------------------------
echo "[2/6] Checking for virtual environment..."
if [ ! -f ".venv/bin/activate" ]; then
    echo "No virtual environment found. Creating one now in .venv ..."
    "$PYTHON_BIN" -m venv .venv
    if [ $? -ne 0 ]; then
        echo
        echo "[ERROR] Failed to create the virtual environment."
        pause_and_exit
    fi
    echo "Virtual environment created."
else
    echo "Virtual environment already exists."
fi
echo

# ----------------------------------------------------------------
# 3. Activate it
# ----------------------------------------------------------------
echo "[3/6] Activating virtual environment..."
# shellcheck disable=SC1091
source ".venv/bin/activate"
if [ $? -ne 0 ]; then
    echo
    echo "[ERROR] Failed to activate the virtual environment."
    pause_and_exit
fi
echo "Virtual environment activated."
echo

# ----------------------------------------------------------------
# 4. Install missing dependencies
# ----------------------------------------------------------------
echo "[4/6] Checking dependencies..."
if ! python -c "import anthropic" >/dev/null 2>&1; then
    echo "Installing required package: anthropic ..."
    pip install anthropic
    if [ $? -ne 0 ]; then
        echo
        echo "[ERROR] Failed to install dependencies. Check your internet connection."
        pause_and_exit
    fi
else
    echo "Dependencies already installed."
fi
echo

# ----------------------------------------------------------------
# 5. Verify the .env file and load ANTHROPIC_API_KEY
# ----------------------------------------------------------------
echo "[5/6] Checking for .env file..."
if [ ! -f ".env" ]; then
    echo
    echo "[WARNING] No .env file found in the project root."
    echo "The example app needs an ANTHROPIC_API_KEY to talk to Claude."
    echo
    echo "Create a file named \".env\" in this folder containing one line:"
    echo "    ANTHROPIC_API_KEY=your_actual_key_here"
    echo
    echo "See INSTRUCTION.md, section 8-9, for full details."
    pause_and_exit
fi

# Load ANTHROPIC_API_KEY out of .env (simple KEY=VALUE parser, ignores blank/comment lines)
FOUND_KEY=""
while IFS='=' read -r key value; do
    case "$key" in
        \#*|"") continue ;;
    esac
    if [ "$key" = "ANTHROPIC_API_KEY" ]; then
        export ANTHROPIC_API_KEY="$value"
        FOUND_KEY="1"
    fi
done < ".env"

if [ -z "$FOUND_KEY" ]; then
    echo
    echo "[WARNING] .env file found, but no ANTHROPIC_API_KEY entry was found inside it."
    echo "Add a line like: ANTHROPIC_API_KEY=your_actual_key_here"
    pause_and_exit
fi
echo ".env file found and API key loaded."
echo

# ----------------------------------------------------------------
# 6. Launch the application
# ----------------------------------------------------------------
echo "[6/6] Launching the example agent (examples/run_example.py)..."
echo "------------------------------------------------------------"
echo
cd examples || pause_and_exit
python run_example.py
APP_EXIT_CODE=$?
cd ..

echo
echo "------------------------------------------------------------"
if [ "$APP_EXIT_CODE" -ne 0 ]; then
    echo "[ERROR] The application exited with an error (code $APP_EXIT_CODE)."
    echo "Check the messages above, and see INSTRUCTION.md section 13, Troubleshooting."
else
    echo "The application closed normally."
fi
echo
read -n 1 -s -r -p "Press any key to close this window..."
echo
