local M = {}

local STD_HEADERS = {
	"assert.h", "complex.h", "ctype.h", "errno.h", "fenv.h", "float.h",
	"inttypes.h", "iso646.h", "limits.h", "locale.h", "math.h", "setjmp.h",
	"signal.h", "stdalign.h", "stdarg.h", "stdatomic.h", "stdbit.h",
	"stdbool.h", "stdckdint.h", "stddef.h", "stdint.h", "stdio.h",
	"stdlib.h", "stdnoreturn.h", "string.h", "tgmath.h", "threads.h",
	"time.h", "uchar.h", "wchar.h", "wctype.h",
}

local STD_SET = {}
for _, header in ipairs(STD_HEADERS) do STD_SET[header] = true end

local function parse_include(line)
	local opener, path, closer = line:match('^%s*#%s*include%s*([<"])(.-)([>"])%s*$')
	if not opener or path == "" then return nil end
	if (opener == "<" and closer ~= ">") or (opener == '"' and closer ~= '"') then return nil end
	return { kind = opener == "<" and "angle" or "local", path = path }
end

local function is_blank(line) return line:match("^%s*$") ~= nil end

local function has_opt_out(lines)
	for _, line in ipairs(lines) do
		if not is_blank(line) then return line:match("^%s*//%s*noincludeformat%s*$") ~= nil end
	end
	return false
end

local function classify(include)
	if include.kind == "local" then return "local" end
	local basename = include.path:match("([^/]+)$") or include.path
	return STD_SET[basename] and "standard" or "external"
end

local function sort_group(items)
	table.sort(items, function(a, b) return a.path:lower() < b.path:lower() end)
end

local function current_stem(bufnr)
	local name = vim.api.nvim_buf_get_name(bufnr)
	if name == "" then return nil end
	return vim.fn.fnamemodify(name, ":t:r")
end

local function format_block(bufnr, includes)
	local groups = { external = {}, standard = {}, local_headers = {} }
	for _, include in ipairs(includes) do
		local group = classify(include)
		local target = group == "local" and groups.local_headers or groups[group]
		target[#target + 1] = include
	end
	sort_group(groups.external)
	sort_group(groups.standard)
	sort_group(groups.local_headers)

	local stem = current_stem(bufnr)
	if stem then
		table.sort(groups.local_headers, function(a, b)
			local a_name = (a.path:match("([^/]+)$") or a.path):match("^(.*)%.[^.]+$")
			local b_name = (b.path:match("([^/]+)$") or b.path):match("^(.*)%.[^.]+$")
			local a_self, b_self = a_name == stem, b_name == stem
			if a_self ~= b_self then return a_self end
			return a.path:lower() < b.path:lower()
		end)
	end

	local output = {}
	local function append(group)
		for _, include in ipairs(group) do
			if include.kind == "angle" then
				output[#output + 1] = "#include <" .. include.path .. ">"
			else
				output[#output + 1] = '#include "' .. include.path .. '"'
			end
		end
	end
	local function separate()
		if #output > 0 and output[#output] ~= "" then output[#output + 1] = "" end
	end

	append(groups.external)
	if #groups.external > 0 and #groups.standard > 0 then separate() end
	append(groups.standard)
	if (#groups.external > 0 or #groups.standard > 0) and #groups.local_headers > 0 then separate() end
	append(groups.local_headers)
	return output
end

function M.format(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	if not vim.api.nvim_buf_is_valid(bufnr) then return false end
	if vim.bo[bufnr].filetype ~= "c" and vim.bo[bufnr].filetype ~= "cpp" then return false end

	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	if has_opt_out(lines) then return false end

	local first, index
	index = 1
	while index <= #lines do
		local line = lines[index]
		if is_blank(line) or line:match("^%s*//") then
			index = index + 1
		elseif line:match("^%s*/%*") then
			repeat
				local closed = lines[index] and lines[index]:find("%*/")
				index = index + 1
				if closed then break end
			until index > #lines
		elseif line:match("^%s*#%s*ifndef%s+") then
			local define = lines[index + 1] or ""
			if not define:match("^%s*#%s*define%s+") then return false end
			index = index + 2
		elseif line:match("^%s*#%s*pragma%s+once") then
			index = index + 1
		else
			first = index
			break
		end
	end
	if not first or not parse_include(lines[first]) then return false end

	local includes, last = {}, first
	index = first
	while index <= #lines do
		local line = lines[index]
		local include = parse_include(line)
		if include then
			includes[#includes + 1] = include
			last = index
		elseif is_blank(line) then
			-- Blank lines inside the include block become group separators.
		else
			break
		end
		index = index + 1
	end

	if #includes < 2 then return false end
	vim.api.nvim_buf_set_lines(bufnr, first - 1, last, false, format_block(bufnr, includes))
	return true
end

function M.setup()
	local group = vim.api.nvim_create_augroup("SoulCIncludeFormatter", { clear = true })
	vim.api.nvim_create_autocmd("BufWritePre", {
		group = group,
		pattern = { "*.c", "*.h" },
		callback = function(args) M.format(args.buf) end,
	})
	vim.api.nvim_create_user_command("CIncludeFormat", function()
		if M.format(0) then vim.notify("C include block formatted", vim.log.levels.INFO) end
	end, { desc = "Sort and group C include directives" })
end

return M
