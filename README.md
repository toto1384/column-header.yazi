# column-header.yazi

A Finder-style column header for [Yazi](https://github.com/sxyazi/yazi): labels over the file list, the sorted column marked, and click a label to sort by it.

```
~/Downloads        Name                        Size  Date Modified ▼
                   .DS_Store                     6K  16.12.2026 21:36
                   Resume.pdf                 35.9K  15.12.2026 17:59
                   Recording.mp4               2.8M  12.12.2026 11:27
```

- **Name / Size / Date Modified** sit over their columns. The plugin measures what Yazi draws before the file name (icon, padding, line numbers from other plugins), so the labels stay aligned with your setup.
- The **sorted column** is bold with **▲** (ascending) or **▼** (descending).
- **Click a label to sort** by it; click again to reverse. The first click uses Finder's direction: names A→Z, newest first, largest first.
- A matching linemode, **`finder`**: size, then the modified date (`17.12.2026 14:18` by default).
- Works with [tree.yazi](https://github.com/jadonwb/tree.yazi): in tree mode it shows the tree's own sort.

## Install

```sh
ya pkg add toto1384/column-header
```

`~/.config/yazi/init.lua`:

```lua
require("column-header"):setup()
```

`~/.config/yazi/yazi.toml`, to show size and date next to each file:

```toml
[mgr]
linemode = "finder"
```

The Size label shows with the `finder` and `size` linemodes, the date label with `finder`, `mtime` and `btime`. Clicking needs mouse events on (the default): `mouse_events = ["click", "scroll"]`.

## Options

```lua
require("column-header"):setup({
	-- Sort used when you click Name: "natural" (file2 before file10) or "alphabetical".
	name_sort = "natural",
	-- First-click direction per column (true = descending).
	first_reverse = { name = false, size = true, mtime = true },
	-- Date format of the `finder` linemode; t has year, month, day, hour, minute (local time).
	date = function(t) return string.format("%02d.%02d.%d %02d:%02d", t.day, t.month, t.year, t.hour, t.minute) end,
	-- Width of the size field in the `finder` linemode.
	size_width = 7,
})
```

US-style dates, for example:

```lua
date = function(t) return string.format("%02d/%02d/%d %02d:%02d", t.month, t.day, t.year, t.hour, t.minute) end,
```

## Notes

- The header replaces Yazi's default header line: the current path moves to the left (parent) column, and the selection / yank counter stays on the right.
- Tested on Yazi 26.9.1 nightly (December 2026).

## License

MIT
