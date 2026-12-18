--- @since 26.9.1
-- Finder-style column header for Yazi: "Name  Size  Date Modified" over the file
-- list, the sorted column in bold with ▲/▼, and click a label to sort by it
-- (click again to reverse). Ships a matching linemode, `finder` (size + date).

local M = {}

local NAME_SORTS = { alphabetical = true, natural = true, extension = true, random = true }

local opts = {
	-- Sort used when the Name label is clicked: "natural" (file2 < file10) or "alphabetical".
	name_sort = "natural",
	-- First-click direction per column, like Finder: names A→Z, newest and largest first.
	first_reverse = { name = false, size = true, mtime = true },
	-- How the `finder` linemode prints dates; receives { year, month, day, hour, minute }.
	date = function(t) return string.format("%02d.%02d.%d %02d:%02d", t.day, t.month, t.year, t.hour, t.minute) end,
	size_width = 7,
}

-- Date parts in local time from a Time userdata (newer Yazi) or a Unix timestamp.
local function date_parts(t)
	if type(t) == "userdata" then
		return { year = t.year, month = t.month, day = t.day, hour = t.hour, minute = t.minute }
	end
	local d = os.date("*t", math.floor(t))
	return { year = d.year, month = d.month, day = d.day, hour = d.hour, minute = d.min }
end

local function date_width()
	return ui.width(opts.date { year = 2000, month = 12, day = 31, hour = 23, minute = 59 })
end

local function linemode_finder(self)
	local t = self._file.stat and self._file.stat.mtime or self._file.cha and self._file.cha.mtime
	local date = t and opts.date(date_parts(t)) or ""
	return string.format("%" .. opts.size_width .. "s  %s", self:size(), date)
end

-- The sort in effect. tree.yazi pins Yazi's own sort to "none" in tree mode and
-- keeps the real one per tab; read it from there when it's loaded.
local function current_sort(tab)
	local p = tab.pref
	if p.sort_by ~= "none" then
		return p.sort_by, p.sort_reverse
	end
	local tree = package.loaded["tree"]
	local id = tab.id
	id = tonumber(type(id) == "userdata" and id.value or id)
	local t = type(tree) == "table" and tree.tabs and tree.tabs[id]
	if t and t.sort_saved then
		return t.sort_saved.by, t.sort_saved.reverse
	end
	return p.sort_by, p.sort_reverse
end

-- Same split as Tab:layout(), so labels sit over the current column.
local function columns(area)
	local r = rt.mgr.ratio
	local all = r[1] + r[2] + r[3]
	local c = ui.Layout()
		:direction(ui.Layout.HORIZONTAL)
		:constraints({ ui.Constraint.Ratio(r[1], all), ui.Constraint.Ratio(r[2], all), ui.Constraint.Ratio(r[3], all) })
		:split(area)
	return c[1], c[2]:pad(ui.Pad.x(1))
end

-- Width of everything Entity draws before the file name (padding, icon, and any
-- user-added children such as line numbers), measured on a real file. In search
-- views "prefix" (the file's folder) is part of the name, so stop there too.
local function name_offset(file)
	if not file then
		return 3
	end
	local e, w = Entity:new(file), 0
	for _, c in ipairs(Entity._children) do
		if c[1] == "prefix" or c[1] == "highlights" then
			break
		end
		local fn = type(c[1]) == "string" and e[c[1]] or c[1]
		local ok, v = pcall(fn, e)
		if ok and v then
			w = w + ui.width(v)
		end
	end
	return w
end

-- Label zones inside the current column (x offsets from its left edge).
local function zones(cur, file)
	local date_x = cur.w - 1 - date_width()
	local size_x = date_x - 2 - opts.size_width
	return name_offset(file), size_x, date_x
end

local function label(text, sorted, reverse)
	if not sorted then
		return ui.Span(text):style(ui.Style():dim())
	end
	return ui.Span(text .. (reverse and " ▼" or " ▲")):style(ui.Style():bold())
end

local function header_redraw(self)
	local right = self:children_redraw(self.RIGHT)
	self._right_width = right:width()
	local parent, cur = columns(self._area)
	local out = { ui.Line(right):area(self._area):align(ui.Align.RIGHT) }

	local cwd_area = parent.w >= 12 and parent or self._area
	-- Search views (`s`, or other search plugins) have a virtual URL; show the folder searched.
	local cwd = self._current.cwd
	cwd = cwd.spec.is_view and cwd.physical or cwd
	out[#out + 1] = ui.Line(ya.readable_path(tostring(cwd)) .. self:flags())
		:area(cwd_area)
		:style(th.mgr.cwd)
	if cwd_area == self._area or cur.w < 40 then
		return out
	end

	local by, rev = current_sort(self._tab)
	local mode = self._tab.pref.linemode
	local name_x, size_x, date_x = zones(cur, self._current.window[1])
	local name = by == "extension" and "Name (kind)" or by == "random" and "Name (random)" or "Name"
	out[#out + 1] = ui.Line(label(name, NAME_SORTS[by], rev)):area(cur { x = cur.x + name_x, w = math.max(0, size_x - name_x) })
	if mode == "finder" or mode == "size" then
		out[#out + 1] = ui.Line(label("Size", by == "size", rev))
			:area(cur { x = cur.x + size_x - 2, w = opts.size_width + 2 })
			:align(ui.Align.RIGHT)
	end
	if mode == "finder" or mode == "mtime" or mode == "btime" then
		local created = by == "btime" or mode == "btime"
		out[#out + 1] = ui.Line(label(created and "Date Created" or "Date Modified", by == "mtime" or by == "btime", rev))
			:area(cur { x = cur.x + date_x, w = date_width() + 1 })
	end
	return out
end

local function header_click(self, event, up)
	if up then
		return
	end
	local _, cur = columns(self._area)
	local x = event.x - cur.x
	if x < 0 or x >= cur.w then
		return
	end
	local _, size_x, date_x = zones(cur, self._current.window[1])
	local by = x >= date_x and "mtime" or x >= size_x - 2 and "size" or opts.name_sort
	local key = by == opts.name_sort and "name" or by
	local now_by, now_rev = current_sort(self._tab)
	local reverse = opts.first_reverse[key]
	if now_by == by or (key == "name" and NAME_SORTS[now_by]) then
		reverse = not now_rev
	end
	ya.emit("sort", { by = by, reverse = reverse })
end

function M:setup(user)
	for k, v in pairs(user or {}) do
		if k == "first_reverse" then
			for col, r in pairs(v) do
				opts.first_reverse[col] = r
			end
		else
			opts[k] = v
		end
	end
	Linemode.finder = linemode_finder
	Header.redraw = header_redraw
	Header.click = header_click
end

return M
