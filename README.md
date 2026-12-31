# Fast Explorer

A file explorer for Windows that finds any file by name while you type, out of millions. It looks and
works like the File Explorer you know, and is written in [Blood](https://blood-lang.org), a new and still
experimental language from Anomaly.

![Search results for "shell32 dll" on all drives, found in 0.7 ms](docs/search.png)

## What it does

- **Search by name on every key press**, on all drives or in one folder. Several words can come in
  any order, `"quoted text"` is one word, and `*` and `?` match whole names (`*.pdf`).
- **Quick search** opens over any program with Alt+Space. It finds apps, files, folders and Windows
  settings, and answers questions such as `10 dollars in rupees`. See below.
- **Search inside files** in the open folder. Results appear as they are found.
- **Browse** with tabs, a folder tree, a path you can click on or type in, and sorting.
- **Copy, cut, paste, rename, delete and undo**, with the usual Windows progress and conflict
  windows and the Recycle Bin. Copy and paste also work to and from File Explorer.
- **The normal right-click menu**, with the entries other programs add to it.

New, renamed and deleted files show up in searches within a second. The window is light or dark, as
Windows is set or as you choose under **… > Look**.

## Quick search

![Quick search open with the word "notepad" typed in](docs/quick.png)

Press **Alt+Space** and type. The best match is marked, and Enter opens it.

- Apps come first, then files and folders you are likely to mean. Those deep inside Windows, program
  folders or caches come last.
- `vsc` finds Visual Studio Code: the first letters of a name's words are enough for apps.
- What you open often moves up, and the last things you opened are there before you type.

It also answers questions while you type them. Enter copies the answer.

![Quick search answering "250 dollars in rupees", "10 km to miles", "20% off 1499" and "time in tokyo"](docs/answers.png)

| Ask for | For example |
|---|---|
| Money | `10 usd to inr`, `2 lakh rupees in dollars`, or just `10 dollars` |
| Units | `10 km to miles`, `5 ft 6 in to cm`, `72 f in c`, `100 gaj in sq ft`, or just `10 kg` |
| Sums | `12*(3+4)`, `500 + 10%`, `20% off 1499`, `50 is what % of 200`, `sqrt 2`, `sin 30°`, `1.5 crore / 12` |
| Dates | `days until 25 dec`, `30 days from today`, `days between 1 jan and 15 feb`, `what day is 15 aug 2027` |
| Time elsewhere | `time in tokyo`, `5pm est in ist` |

- An amount of money without a second currency is shown in the money of your country and a few others.
  The country comes from the region in Windows' settings, or from the time zone when the region is the
  United States.
- `github.com` opens the site. `define`, `weather in`, `youtube`, `wiki`, `map of` and `translate`
  with something after them open the right page in your browser, and the last row searches the web for
  anything else.
- `lock`, `sleep`, `sign out`, `restart`, `shut down` and `empty recycle bin` do just that. All but the
  first two ask first.

The shortcut works while an explorer window is open. To have it all the time, turn on **… > Keep quick
search ready in the background**. Fast Explorer then starts with Windows and stays next to the clock
when you close its window. It uses about 110 MB of memory there and next to no processor time.

Alt+Space normally opens the menu of the window in front, which it can't do while quick search has the
shortcut. When another program already has Alt+Space, quick search takes Ctrl+Alt+Space, or else
Ctrl+Shift+Space. The **…** menu shows which one works.

## Speed

Measured on an Intel i7-4770 (2013) with 12 GB of memory and an SSD, with 2 million files and folders
on two drives. Search times run from the key press until the results are drawn.

| What | Goal | Measured |
|---|---|---|
| Key press to results drawn, 95% of key presses | under 16 ms | 15 ms |
| Key press to results drawn, middle value | | 9 ms |
| Start to the first folder on screen | under 0.5 s | 0.3 s |
| New or renamed file can be found | under 1 s | 0.2 to 0.4 s |
| Memory used by the index | under 250 MB | 165 MB for the whole program |
| First index of both drives | under 15 s | **99 s, missed** |

The key press times are from a quiet PC. In later runs with other programs open, 95% of key presses
took 18 to 28 ms. Quick search has only been timed that way: 6 to 13 ms for the middle value, and 18
to 35 ms for 95% of key presses.

The first index takes long because the complete file tables have to be read from the disk. It is made
once, in the background. After that the indexer carries on from where it stopped. The 99 s are from an
earlier version of the reader; the current one skips unused parts and has not been timed yet.

`fx.exe --bench-ui result.txt` measures the first three on your PC. It opens a window, types into
its search box for a few seconds and closes it again. Keep the window uncovered while it runs.

Searching inside files is limited by the disk and the virus scanner. 16,478 source files took about
22 s the first time and 0.7 s once Windows had them in memory.

## Install

You need Windows 10 or 11, 64-bit, and a processor with AVX2 (most since 2013).

1. Build both programs, see below.
2. Run `powershell -ExecutionPolicy Bypass -File tools\install.ps1` and accept the administrator
   prompt.
3. Open **Fast Explorer** from the Start menu.

The script installs the programs in `C:\Program Files\Fast Explorer` and adds a scheduled task that
keeps the index up to date from when you sign in. `tools\uninstall.ps1` removes all of it again. One
thing stays: the Windows change journal, if it was off for a drive before.

Without the index the explorer still works. Searches then go through the folders one by one.

## Keys

| Key | |
|---|---|
| Ctrl+F, Ctrl+E or F3 | Search |
| Ctrl+L, Alt+D or F4 | Address bar |
| Down or Enter in the search box | Go to the results |
| Esc | Leave the search |
| Ctrl+T, Ctrl+W | New tab, close tab |
| Ctrl+Tab, Ctrl+1 to 9 | Switch tabs |
| Alt+Left or Backspace, Alt+Right, Alt+Up | Back, forward, up |
| Ctrl+C, Ctrl+X, Ctrl+V, Ctrl+Z | Copy, cut, paste, undo |
| F2, Delete, Shift+Delete | Rename, delete, delete for good |
| Ctrl+Shift+N | New folder |
| Alt+Enter | Properties |
| Ctrl+H | Show or hide hidden files |
| F5 | Refresh |

In quick search:

| Key | |
|---|---|
| Up, Down, Page Up, Page Down | Mark another row |
| Enter | Open it, or copy the answer |
| Ctrl+Enter | Show it in its folder |
| Ctrl+C | Copy its path, address or answer |
| Delete, before anything is typed | Take it off the list of things you opened |
| Esc, or Alt+Space again | Close |

## How it works

There are two programs, so that the window, and every file you open from it, never runs as
administrator.

- **`fx-indexer.exe`** runs in the background as administrator. It reads the file table of each NTFS
  drive directly, writes all names in sorted order to an index file, and then follows the Windows
  change journal. It takes no commands from other programs. Only administrators can change its files.
- **`fx.exe`** is the window. It maps the index into memory, applies the latest changes, and searches
  with all processor cores, comparing 32 letters at a time. A small table of the letters in each name
  lets it skip most names without reading them. Folders are always read live from the disk.

**Privacy:** the index holds the names, sizes and dates of all files, also of those in folders you
can't open. It doesn't hold their contents. Only the account that installed it and administrators
can read it. Quick search keeps a list of the last 200 things you opened with it in
`%LOCALAPPDATA%\Fast Explorer\recent.txt`, which you can delete.

Fast Explorer goes online for one thing: when you ask about money and the exchange rates it has are more
than 12 hours old, it downloads the day's list. What you typed is not part of that. The list comes from the
public-domain [currency-api](https://github.com/fawazahmed0/exchange-api), or from the European Central
Bank when that can't be reached, and is kept in `rates.txt` in the same folder. They are the
day's general rates, not what a bank will charge you. Web searches are sent only when you press Enter on them, by
your browser.

| Folder | |
|---|---|
| `index/` | File table, index format, changes and search. No Windows calls, so its tests run anywhere. |
| `model/` | Folder rows, sorting, paths, the answers of quick search and what was opened before |
| `winapi/` | Windows declarations both programs use |
| `indexer/` | `fx-indexer.exe` |
| `app/` | `fx.exe` |
| `bench/` | Search timing on made-up or real names |

## Build

You need Blood 0.0.28, LLVM 21.1.8, and the Visual Studio 2022 C++ tools with a Windows SDK. Set
`BLOOD_CC` to LLVM's `clang.exe`. Blood changes a lot between versions, so other versions probably
won't build this.

```
blood test index
blood test model
blood build --release app.main -o dist/fx.exe
blood build --release indexer.main -o dist/fx-indexer.exe
```

## Not there yet

- Drag and drop, thumbnails and a preview pane.
- Instant search on network, exFAT and FAT32 drives. Browsing works there, and searches go through
  the folders instead.
- Searching inside Word, Excel and PDF files. Only plain text is searched, in files up to 256 MB.
