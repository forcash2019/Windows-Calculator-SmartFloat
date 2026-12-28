**English** | [Русский](README.ru.md)

<p align="center"><img width="187" height="72" alt="image" src="https://github.com/user-attachments/assets/00f6fec2-c469-4189-af7f-fc5c386d1817" /></p>


# 🧮 Calc paste helper (SmartFloat Edition)

A tiny utility (~13 KB) that fixes a long-standing issue with the standard Windows 10/11 calculator regarding decimal numbers and the clipboard.

## 🚀 What does it do?

1. **Smart Paste (`Ctrl + V`):**
Allows you to paste decimal numbers using a dot as a separator (e.g., `12345.6789`) into the calculator. It automatically converts the dot to your system’s decimal separator (e.g., a comma) on the fly.

2. **SmartFloat Copy Mode (`Ctrl + C`):**
* Removes all system-inserted spaces used as thousands separators (e.g., turns `1 234 567,89` into a continuous string of digits). 
* Automatically converts the decimal comma to a dot (`1234567.89`) — making the number ready for immediate use in code, SQL queries, terminal commands, Python scripts, or configuration files.

3. **100% Isolation:**
It functions **only** within the standard Windows calculator window. Your clipboard remains completely unaffected when using other applications.

---

## 💻 Compatibility
* Windows 7, Windows 8, Windows 10, Windows 11 (x86 / x64)
* Supports all system languages ​​(Russian, English, German, etc.)
* Does not require administrator privileges.
* Consumes 0% CPU and ~2 MB of RAM.

---

## 📦 Installation

### Option 1: Download the ready-to-use EXE (The easy way)
Go to the **[Releases](../../releases)** section and download `CalcPaste.exe`. Run the file — it will appear in the system tray, next to the clock.

### Option 2: One-click build from source
1. Download the `build.bat` file from the repository.
2. Double-click to run it.
3. Windows will automatically build an `.exe` file using its built-in .NET compiler and launch the program immediately.
