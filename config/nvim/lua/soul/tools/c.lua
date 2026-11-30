local M = {}

local function declaration_node(bufnr)
	local node = vim.treesitter.get_node({ bufnr = bufnr })
	while node do
		if node:type() == "declaration" then return node end
		node = node:parent()
	end
end

local function has_function_declarator(node)
	if node:type() == "function_declarator" then return true end
	for child in node:iter_children() do
		if has_function_declarator(child) then return true end
	end
	return false
end

local function extract_definition()
	local bufnr = vim.api.nvim_get_current_buf()
	if vim.bo[bufnr].filetype ~= "c" and vim.bo[bufnr].filetype ~= "cpp" then
		vim.notify("CExtractDefinition works in C header/source buffers", vim.log.levels.WARN)
		return
	end
	local node = declaration_node(bufnr)
	if not node or not has_function_declarator(node) then
		vim.notify("Cursor is not inside a function declaration", vim.log.levels.WARN)
		return
	end
	local declaration = vim.treesitter.get_node_text(node, bufnr):gsub("%s*;$", "")
	if declaration:match("%f[%w_]static%f[^%w_]") or declaration:match("%f[%w_]inline%f[^%w_]") then
		vim.notify("Static/inline declarations are not extracted automatically", vim.log.levels.WARN)
		return
	end
	local name = declaration:match("([%a_][%w_]*)%s*%([^()]*%)%s*$")
	if not name then
		vim.notify("Could not safely determine the function name", vim.log.levels.ERROR)
		return
	end
	local source = vim.api.nvim_buf_get_name(bufnr)
	if source == "" then
		vim.notify("Save the header before extracting a definition", vim.log.levels.WARN)
		return
	end
	local target = source:gsub("%.[Hh]$", ".c")
	if target == source then
		target = source:gsub("%.[Cc]$", ".c")
	end
	local body = declaration .. "\n{\n\t\n}\n"
	local existing = vim.fn.filereadable(target) == 1 and table.concat(vim.fn.readfile(target), "\n") or ""
	if existing:find(name .. "%s*%(", 1) then
		vim.notify("A definition for " .. name .. " may already exist in " .. target, vim.log.levels.WARN)
		return
	end
	local lines = vim.fn.filereadable(target) == 1 and vim.fn.readfile(target) or {}
	if #lines == 0 then
		local header = vim.fn.fnamemodify(source, ":t")
		lines = { '#include "' .. header .. '"', "" }
	end
	vim.list_extend(lines, vim.split(body, "\n", { plain = true }))
	vim.fn.writefile(lines, target)
	vim.cmd.edit(vim.fn.fnameescape(target))
	vim.notify("Created definition stub for " .. name .. " in " .. target)
end

local function new_module(args)
	local name = args.args
	if name == "" or not name:match("^[%w_%-]+$") then
		vim.notify("Usage: :CNewModule module_name", vim.log.levels.ERROR)
		return
	end
	local cwd = vim.fn.getcwd()
	local include_dir, src_dir = cwd .. "/include", cwd .. "/src"
	vim.fn.mkdir(include_dir, "p")
	vim.fn.mkdir(src_dir, "p")
	local guard = name:upper():gsub("[^%w]", "_") .. "_H"
	local header = include_dir .. "/" .. name .. ".h"
	local source = src_dir .. "/" .. name .. ".c"
	if vim.fn.filereadable(header) == 1 or vim.fn.filereadable(source) == 1 then
		vim.notify("Module files already exist", vim.log.levels.WARN)
		return
	end
	vim.fn.writefile({ "#ifndef " .. guard, "#define " .. guard, "", "#endif /* " .. guard .. " */" }, header)
	vim.fn.writefile({ '#include "' .. name .. '.h"', "" }, source)
	vim.cmd.edit(vim.fn.fnameescape(source))
end

local function sort_includes()
	local bufnr = vim.api.nvim_get_current_buf()
	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	local first, includes = nil, {}
	for i, line in ipairs(lines) do
		if line:match("^%s*#%s*include%s+") then
			first = first or i
			includes[#includes + 1] = line
		end
	end
	if #includes < 2 then return end
	table.sort(includes, function(a, b)
		local aq, bq = a:match('"'), b:match('"')
		if aq ~= bq then return aq == nil end
		return a:lower() < b:lower()
	end)
	local output, inserted = {}, false
	for _, line in ipairs(lines) do
		if line:match("^%s*#%s*include%s+") then
			if not inserted then
				vim.list_extend(output, includes)
				inserted = true
			end
		else
			output[#output + 1] = line
		end
	end
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, output)
end

function M.setup()
	vim.api.nvim_create_user_command("CExtractDefinition", extract_definition, { desc = "Create a C function definition stub from a declaration" })
	vim.api.nvim_create_user_command("CNewModule", new_module, { nargs = 1, desc = "Create a C header/source module" })
	vim.api.nvim_create_user_command("CIncludeSort", sort_includes, { desc = "Sort C include directives" })
end

return M
