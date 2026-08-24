# Getting Started with Awesome AI Agents (Complete Beginner's Guide)

This guide assumes you have **never** used Python, Git, VS Code, a terminal, or an API before. Follow every step in order and you'll have this project running.

## What This Project Actually Is

Before you install anything, it helps to know what you're working with. `awesome-ai-agents` is a **collection of design documents** (Markdown files) describing 15 different AI agent templates - a personal assistant, a coding agent, a research agent, and so on. Each one is a *specification* (prompts, tools, architecture) you can build from, not a ready-made app with a button you click to run it.

There is **one runnable piece of code** included, in the `examples/` folder: a tiny "todo assistant" (`run_example.py`) that shows the personal-assistant template working end-to-end. This guide gets that example running, and shows you how to read/use the rest.

---

## 1. Installing Python

1. Go to [python.org/downloads](https://www.python.org/downloads/).
2. Click the big "Download Python" button (get version 3.10 or newer).
3. Run the installer.
   - **Windows:** On the first screen, tick the box **"Add python.exe to PATH"** before clicking Install. This step is easy to miss and causes most beginner problems.
   - **Mac:** Run the downloaded `.pkg` file and click through the installer.
4. Verify it worked. Open a terminal (see step 3 below for how) and type:
   ```
   python --version
   ```
   On Mac, if that fails, try:
   ```
   python3 --version
   ```
   You should see something like `Python 3.12.4`.

## 2. Installing Git

1. Go to [git-scm.com/downloads](https://git-scm.com/downloads).
2. Download and run the installer for your OS.
3. On Windows, the default options in the installer are fine - just keep clicking "Next".
4. Verify it worked by opening a terminal and typing:
   ```
   git --version
   ```

## 3. Installing Visual Studio Code

1. Go to [code.visualstudio.com](https://code.visualstudio.com/).
2. Download and install it for your OS (default options are fine).
3. **Opening a terminal inside VS Code** (you'll use this a lot): once VS Code is open, go to the top menu -> `Terminal` -> `New Terminal`. A command-line panel opens at the bottom - this is where you'll type all the commands in this guide.

### Required VS Code Extensions

Open the Extensions panel (the four-squares icon on the left sidebar, or `Ctrl+Shift+X` / `Cmd+Shift+X`) and install:

- **Python** (by Microsoft) - enables running/debugging Python files and gives you IntelliSense.
- **Pylance** (by Microsoft) - usually installs automatically with the Python extension; gives better code hints.
- **Markdown All in One** - makes the many README.md files in this repo easier to read/navigate, with a table of contents and preview.

## 4. Opening the Project

1. Unzip `awesome-ai-agents.zip` to a folder you'll remember, e.g. `Documents\awesome-ai-agents` (Windows) or `~/Documents/awesome-ai-agents` (Mac).
2. In VS Code: `File` -> `Open Folder...` -> select the unzipped `awesome-ai-agents` folder.
3. You should see the folder tree on the left with `README.md`, `examples/`, `personal-assistant/`, and so on.

## 5. Creating a Virtual Environment

A virtual environment is an isolated, private copy of Python for this project only, so installing packages here never affects other projects on your computer.

Open a terminal in VS Code (see step 3) and make sure you're in the project's root folder, then run:

**Windows:**
```
python -m venv .venv
```

**Mac:**
```
python3 -m venv .venv
```

This creates a new hidden folder called `.venv` inside the project.

## 6. Activating the Virtual Environment

You must do this every time you open a new terminal to work on this project.

**Windows (Command Prompt or PowerShell):**
```
.venv\Scripts\activate
```

**Mac (or Linux, using zsh/bash):**
```
source .venv/bin/activate
```

If it worked, you'll see `(.venv)` appear at the start of your terminal prompt line.

> **Windows PowerShell "running scripts is disabled" error?** See Troubleshooting below.

## 7. Installing Dependencies

This project has no `requirements.txt` file (see `PROJECT_REVIEW.md` for why that's worth adding). The one example script needs a single package, the official Anthropic Python SDK. With your virtual environment activated, run:

```
pip install anthropic
```

## 8. Creating the .env File

The example script needs your Anthropic API key, supplied as an environment variable rather than typed into the code (so it never gets accidentally shared or committed to Git).

1. Get an API key from the [Anthropic Console](https://console.anthropic.com/) (Settings -> API Keys).
2. In the project's root folder, create a new file named exactly `.env`.
3. Put this single line inside it, replacing the placeholder with your real key:
   ```
   ANTHROPIC_API_KEY=your_actual_key_here
   ```
4. **Never share this file or paste your key into chat, screenshots, or a public GitHub repo.**

> Note: the current example script (`examples/run_example.py`) reads the key from your terminal's environment, not automatically from a `.env` file. The simplest beginner-friendly way to make that happen is to set it directly in your terminal session before running the app - the startup scripts included with this project (`Start App.bat` / `Start App (Mac).command`) do this for you automatically by reading your `.env` file.

## 9. Configuring Your API Key

This project uses the **Anthropic API** (Claude). You need an API key to run the example:

1. Sign up / log in at [console.anthropic.com](https://console.anthropic.com/).
2. Add billing details (the API is pay-as-you-go; running the example a few times costs a very small fraction of a dollar).
3. Create a key under **API Keys** and copy it into your `.env` file as shown above.

## 10. Running the Application

The easiest way: double-click the startup script for your operating system.

- **Windows:** double-click `Start App.bat`.
- **Mac:** double-click `Start App (Mac).command` (first time only, see Troubleshooting if it refuses to open).

Alternatively, to run it manually from the terminal (with your virtual environment activated):

```
cd examples
python run_example.py
```

## 11. Testing the Application

Once running, you'll see:

```
Todo assistant ready. Type 'quit' to exit.

You:
```

Try typing:
```
Add "buy milk" to my todo list
```
Then:
```
What's on my todo list?
```
Then:
```
quit
```
to exit. If you get a response back listing your todo, everything is working correctly.

## 12. Using Every Feature

- **`examples/run_example.py`** - the interactive todo assistant described above; the only feature you directly "run."
- **The 15 agent template READMEs** (`personal-assistant/`, `coding-agent/`, `research-agent/`, etc.) - these are not code you run; they're specifications to read and reuse. Each one documents a system prompt, developer prompt, tool schemas, and an example conversation you can copy as a starting point if you're building your own agent.
- **`examples/agent_loop.py`, `tool_registry.py`, `memory.py`** - these are the reusable building blocks `run_example.py` imports. Open them in VS Code to see how a minimal agent loop, tool dispatch, and memory system are implemented, and reuse/extend them for your own project.
- **Root `README.md`** - a broader guide to agent concepts (planning, reasoning, memory, ReAct, MCP, production architecture) that applies across every template.

## 13. Troubleshooting

| Problem | Fix |
|---|---|
| `'python' is not recognized as an internal or external command` (Windows) | Python wasn't added to PATH. Reinstall Python and tick "Add python.exe to PATH". |
| `python: command not found` (Mac) | Use `python3` instead of `python` everywhere. |
| PowerShell says running scripts is disabled | Open PowerShell as Administrator and run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`, then try activating again. |
| Mac says the `.command` file "cannot be opened because it is from an unidentified developer" | Right-click the file -> `Open` -> confirm `Open` in the dialog. You only need to do this once. |
| `ModuleNotFoundError: No module named 'anthropic'` | Your virtual environment isn't activated, or you skipped step 7. Activate it, then run `pip install anthropic`. |
| `AuthenticationError` or `401` when running the example | Your API key is missing, wrong, or has no billing set up. Re-check your `.env` file and your Anthropic Console billing settings. |
| Nothing happens when double-clicking the `.bat`/`.command` file | Right-click and choose "Run as Administrator" (Windows) or check Terminal app permissions (Mac). You can also run the script from inside a terminal to see the error text directly. |

## 14. FAQ

**Do I need to pay for anything?**
VS Code, Python, and Git are all free. The Anthropic API is pay-as-you-go - you only pay for what you use, and testing the example costs a very small amount.

**Can I run this without an API key?**
You can read all the documentation without one, but the interactive example in `examples/` needs a valid Anthropic API key to actually talk to Claude.

**Do I need to know how to code?**
No, to read the templates. Yes, if you want to modify `run_example.py` or build your own agent from one of the templates.

**Is my data private?**
The example stores your todo list locally in a `todos.json` file inside `examples/`. Nothing else is stored, and no data is sent anywhere except to the Anthropic API when the assistant is thinking.

## 15. Common Mistakes

- Forgetting to activate the virtual environment before installing packages or running the script (you'll get `ModuleNotFoundError`).
- Committing your `.env` file (with your real API key inside it) to Git or GitHub. Always double-check before pushing.
- Running `pip install` outside the virtual environment, which pollutes your global Python installation.
- Expecting the whole repository to be "one app you launch" - it's mostly documentation plus one small example.

## 16. Security Recommendations

- Never commit your `.env` file or paste your API key anywhere public. Add `.env` to a `.gitignore` file before pushing this project to GitHub (see `PROJECT_REVIEW.md`).
- Rotate your API key immediately in the Anthropic Console if you ever accidentally expose it.
- Set a spending limit on your Anthropic account while experimenting, so a bug (like an infinite loop) can't run up a large bill.
- Review any tool a template grants an agent (e.g. `delete_todo`) before deploying it for real use - several templates intentionally require explicit confirmation for destructive actions; keep that pattern if you extend them.

## 17. Next Learning Steps

1. Read the root `README.md` sections on the agent loop, memory, and tool use - they explain the concepts every template in this repo relies on.
2. Pick one template (e.g. `coding-agent/README.md`) and try implementing its tools yourself, using `examples/` as a skeleton.
3. Look up the [Anthropic API documentation](https://docs.claude.com) to learn about streaming responses, extended thinking, and more advanced tool use.
4. Learn basic Git commands (`git init`, `git add`, `git commit`, `git push`) so you can save your own changes and eventually publish your version to GitHub.
