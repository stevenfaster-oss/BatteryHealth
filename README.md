# Battery Health Tool

![Platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6)
![Language](https://img.shields.io/badge/made%20with-Batch%20%2B%20PowerShell-4EAA25)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

**English** | [فارسی](README.fa.md)

A single-file Windows script that shows how healthy your laptop battery really is, in seconds. It reads the battery's design capacity and its current full-charge capacity straight from Windows, calculates the wear level, rates the battery, and keeps a history so you can see how fast it ages.

No installation. No dependencies. Nothing is sent over the internet.

<!-- Add a screenshot here once you have one:
![Screenshot](docs/screenshot.png)
-->

## Features

- **Auto-detect**: reads design and full-charge capacity from Windows. No Administrator rights needed in most cases.
- **Manual mode**: type the two values yourself. Accepts `47000`, `47,000` and `47000 mWh`, and validates the input.
- **Official Windows battery report**: generates the HTML report from `powercfg` and opens it in your browser.
- **Live status**: charge level, charging state and estimated remaining runtime.
- **History and trend**: save results to a CSV file and see how much health changed since your first record.
- **Clear result screen**: health percentage, capacity lost in mWh, charge cycles, a colored progress bar, a five-level rating and a short recommendation.
- **Battery care tips** built in.
- **Safe input handling**: protects against empty input, non-numeric input, swapped values, division by zero and large-number overflow.

## Quick start

### Run online (one command)

Replace `stevenfaster-oss` and `[Battery Health](https://github.com/stevenfaster-oss/BatteryHealth)` with the real names.

**PowerShell**

```powershell
irm https://github.com/stevenfaster-oss/BatteryHealth/batteryreport.bat -OutFile "$env:TEMP\BatteryHealth.bat"; & "$env:TEMP\BatteryHealth.bat"
```

**Command Prompt (cmd)**

```bat
curl -sL -o "%TEMP%\BatteryHealth.bat" https://github.com/stevenfaster-oss/BatteryHealth/batteryreport.bat && "%TEMP%\BatteryHealth.bat"
```

> The script has to be saved as a file first. It reads its own embedded PowerShell code, so it cannot be piped straight into a shell.
>
> Tip: for a stable link, use a release tag instead of `main`, for example `.../v2.0/BatteryHealth.bat`.

> Note: when you run it this way, the history file is created in the temporary folder, which Windows may clean up later. If you want a lasting history, download the script to a permanent folder (for example `C:\Tools`) and run it from there.

### Run locally

1. Open `BatteryHealth.bat` in this repository and click **Raw**, then save the file (or clone the repo).
2. Double-click the file.

If Windows SmartScreen shows a warning for a downloaded file, choose **More info** then **Run anyway**. Files downloaded with the `curl` or `irm` commands above do not trigger this prompt.

## Menu

| Option | What it does |
| --- | --- |
| `1` Auto-detect battery health | Reads the values from Windows and shows the full result |
| `2` Enter capacities manually | Use this if auto-detect does not work on your PC |
| `3` Generate Windows battery report | Creates `battery-report.html` and opens it |
| `4` Live battery status | Charge %, state and estimated runtime |
| `5` History and trend | Table of saved results, change since first record, clear history |
| `6` Battery care tips | Practical habits that slow down battery wear |
| `0` Exit | |

## How it works

```
Health % = Full charge capacity / Design capacity x 100
```

**Auto-detect** tries two sources, in this order:

1. `powercfg /batteryreport /xml`, the same data as the official Windows report. This works without Administrator rights.
2. WMI (`root\wmi`) as a fallback. On some systems this needs Administrator rights.

If your laptop has more than one battery, their capacities are added together.

**Rating**

| Health | Status | Meaning |
| --- | --- | --- |
| 90% and above | Excellent | Like new |
| 80% to 89.99% | Good | Healthy |
| 60% to 79.99% | Moderate | Noticeable wear |
| 35% to 59.99% | Poor | Heavily worn, plan a replacement |
| Below 35% | Bad | End of life |

A health value above 100% is possible on a brand-new battery. The progress bar is capped at 100%.

## Sample output

```
============================================================
   BATTERY HEALTH TOOL  v2.0
============================================================

  RESULT
  ------------------------------------------------------------

  Design capacity       :  47000 mWh
  Full charge capacity  :  41230 mWh
  Capacity lost         :  5770 mWh  (12.28%)
  Charge cycles         :  214

  Battery health        :  87.72%
  Status                :  GOOD

  ##################################------ 87%

  Your battery is healthy. Keep avoiding heat and deep discharges.

  Example: a battery that lasted 5 h when new lasts about 4 h 23 min now.
```

## Files the script creates

| File | Where | Purpose |
| --- | --- | --- |
| `battery_log.csv` | Next to the script | History. Created only when you choose to save. Columns: `DateTime, Design_mWh, Full_mWh, Health_percent, Status, Cycles`. Opens in Excel. |
| `battery-report.html` | Next to the script (or the temp folder if that is not writable) | Output of menu option 3 |
| `bhtool-report.xml` | Temp folder | Short-lived file used by auto-detect, deleted right away |

## Requirements

- Windows 10 or 11 with the built-in Windows PowerShell 5.1
- A laptop or tablet with a battery. On a desktop PC without a battery, only manual mode makes sense.
- For colors: Windows Terminal, or the Windows 10 and 11 console. If colors are not available, the script falls back to a plain `#` and `-` progress bar.

## Troubleshooting

**"Could not read battery data automatically"**
The screen shows a reason. Common causes are a PC without a battery, or a battery driver that does not report capacity data. Use option `3` to open the Windows report, then enter the numbers with option `2`.

**Strange characters like `[92m` on screen**
Your console does not support ANSI colors. Run the script in Windows Terminal, or on Windows 10 or newer.

**The script breaks after uploading it to Git**
Batch files need Windows (CRLF) line endings. Add a `.gitattributes` file to the repo with this line:

```
*.bat -text
```

**The interface is in English. Why?**
The classic Windows console cannot display Persian and other right-to-left text correctly, so the tool stays in English. A Persian README is available: [README.fa.md](README.fa.md).

## Privacy and safety

- The script works entirely on your PC. It makes no network requests.
- It only reads battery information, and it writes only the files listed above.
- Running code from the internet always deserves a look first. The whole tool is one readable file, so please review `BatteryHealth.bat` before running it.

## Notes for contributors

- Keep the file ASCII-only and CRLF-terminated.
- The embedded PowerShell code lives at the end of the file, after the `#PS-BEGIN` marker. Keep that section last. The batch part exits before reaching it.
- Windows batch has no floating point, so percentages are computed with integers (value x 100) and large numbers are scaled down to avoid 32-bit overflow.

## License

MIT. Add a `LICENSE` file to the repository, or change this line to the license you prefer.
