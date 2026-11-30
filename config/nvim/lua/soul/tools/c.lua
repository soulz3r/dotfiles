local M = {}

local function find_ancestor(bufnr, wanted)
	local node = vim.treesitter.get_node({ bufnr = bufnr })
	while node do
		if node:type() == wanted then return node end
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
	if vim.bo[bufnr].filetype ~= "c" then
		vim.notify("CExtractDefinition only supports C buffers", vim.log.levels.WARN)
		return
	end
	local node = find_ancestor(bufnr, "declaration")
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
	local header = vim.api.nvim_buf_get_name(bufnr)
	if header == "" or not header:match("%.[Hh]$") then
		vim.notify("Open and save a .h header before extracting a definition", vim.log.levels.WARN)
		return
	end
	local target = header:gsub("%.[Hh]$", ".c")
	local body = declaration .. "\n{\n\t\n}\n"
	local existing = vim.fn.filereadable(target) == 1 and table.concat(vim.fn.readfile(target), "\n") or ""
	if existing:find(name .. "%s*%(") then
		vim.notify("A definition for " .. name .. " may already exist in " .. target, vim.log.levels.WARN)
		return
	end
	local lines = vim.fn.filereadable(target) == 1 and vim.fn.readfile(target) or {}
	if #lines == 0 then lines = { '#include "' .. vim.fn.fnamemodify(header, ":t") .. '"', "" } end
	vim.list_extend(lines, vim.split(body, "\n", { plain = true }))
	vim.fn.writefile(lines, target)
	vim.cmd.edit(vim.fn.fnameescape(target))
	vim.notify("Created definition stub for " .. name .. " in " .. target)
end

local function struct_initializer()
	local bufnr = vim.api.nvim_get_current_buf()
	if vim.bo[bufnr].filetype ~= "c" then return end
	local struct = find_ancestor(bufnr, "struct_specifier")
	if not struct then
		vim.notify("Place the cursor inside a struct declaration", vim.log.levels.WARN)
		return
	end
	local field_list
	local function find_fields(node)
		if node:type() == "field_declaration_list" then field_list = node; return end
		for child in node:iter_children() do if not field_list then find_fields(child) end end
	end
	find_fields(struct)
	if not field_list then vim.notify("No struct fields found", vim.log.levels.WARN); return end
	local fields, unsupported = {}, {}
	for field in field_list:iter_children() do
		if field:type() == "field_declaration" then
			local declaration = vim.treesitter.get_node_text(field, bufnr)
			local clean = declaration:gsub(";%s*$", "")
			local name = clean:match("([%a_][%w_]*)%s*%b[]%s*$") or clean:match("([%a_][%w_]*)%s*$")
			if name then fields[#fields + 1] = name else unsupported[#unsupported + 1] = declaration end
		end
	end
	if #fields == 0 then vim.notify("No supported fields found in this struct", vim.log.levels.WARN); return end
	if #unsupported > 0 then vim.notify("Some complex fields were skipped", vim.log.levels.WARN) end
	local type_name = vim.fn.input("Struct type: ", "struct " .. (vim.treesitter.get_node_text(struct, bufnr):match("^struct%s+([%w_]+)") or ""))
	if type_name == "" then return end
	local variable = vim.fn.input("Variable name: ", "value")
	if variable == "" then return end
	local lines = { type_name .. " " .. variable .. " = {" }
	for _, name in ipairs(fields) do lines[#lines + 1] = "\t." .. name .. " = {0}," end
	lines[#lines + 1] = "};"
	local cursor = vim.api.nvim_win_get_cursor(0)
	vim.api.nvim_buf_set_lines(bufnr, cursor[1], cursor[1], false, lines)
end

local function new_module(args)
	local name = args.args
	if name == "" or not name:match("^[%w_%-]+$") then vim.notify("Usage: :CNewModule module_name", vim.log.levels.ERROR); return end
	local cwd = vim.fn.getcwd()
	local include_dir, src_dir = cwd .. "/include", cwd .. "/src"
	vim.fn.mkdir(include_dir, "p"); vim.fn.mkdir(src_dir, "p")
	local guard = name:upper():gsub("[^%w]", "_") .. "_H"
	local header, source = include_dir .. "/" .. name .. ".h", src_dir .. "/" .. name .. ".c"
	if vim.fn.filereadable(header) == 1 or vim.fn.filereadable(source) == 1 then vim.notify("Module files already exist", vim.log.levels.WARN); return end
	vim.fn.writefile({ "#ifndef " .. guard, "#define " .. guard, "", "#endif /* " .. guard .. " */" }, header)
	vim.fn.writefile({ '#include "' .. name .. '.h"', "" }, source)
	vim.cmd.edit(vim.fn.fnameescape(source))
end

local function sort_includes()
	local bufnr = vim.api.nvim_get_current_buf()
	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	local includes = {}
	for _, line in ipairs(lines) do if line:match("^%s*#%s*include%s+") then includes[#includes + 1] = line end end
	if #includes < 2 then return end
	table.sort(includes, function(a, b)
		local a_local, b_local = a:match('"') ~= nil, b:match('"') ~= nil
		if a_local ~= b_local then return not a_local end
		return a:lower() < b:lower()
	end)
	local output, inserted = {}, false
	for _, line in ipairs(lines) do
		if line:match("^%s*#%s*include%s+") then
			if not inserted then vim.list_extend(output, includes); inserted = true end
		else output[#output + 1] = line end
	end
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, output)
end

function M.setup()
	vim.api.nvim_create_user_command("CExtractDefinition", extract_definition, { desc = "Create a C function definition stub from a header declaration" })
	vim.api.nvim_create_user_command("CStructInit", struct_initializer, { desc = "Generate a designated C struct initializer" })
	vim.api.nvim_create_user_command("CNewModule", new_module, { nargs = 1, desc = "Create a C header/source module" })
	vim.api.nvim_create_user_command("CIncludeSort", sort_includes, { desc = "Sort C include directives" })
end
return M
