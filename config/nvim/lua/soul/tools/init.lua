local M = {}

local function root()
	return vim.fs.root(0, { "Makefile", "CMakeLists.txt", "compile_commands.json", ".git" }) or vim.fn.getcwd()
end

local function terminal(command, cwd)
	vim.cmd("botright 14split")
	vim.cmd("enew")
	local buf = vim.api.nvim_get_current_buf()
	vim.fn.termopen(command, {
		cwd = cwd or root(),
		on_exit = function(_, code)
			vim.schedule(function()
				if vim.api.nvim_buf_is_valid(buf) then vim.api.nvim_buf_set_var(buf, "cbuild_exit_code", code) end
			end)
		end,
	})
	vim.cmd("startinsert")
end

local function build()
	local cwd = root()
	if vim.fn.filereadable(cwd .. "/Makefile") == 1 then
		terminal({ "make" }, cwd)
	elseif vim.fn.filereadable(cwd .. "/CMakeLists.txt") == 1 then
		if vim.fn.exepath("cmake") == "" then
			vim.notify("CMake is not installed", vim.log.levels.ERROR)
			return
		end
		terminal({ "sh", "-c", "cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug && cmake --build build" }, cwd)
	else
		local file = vim.api.nvim_buf_get_name(0)
		if file == "" or vim.bo.filetype ~= "c" then
			vim.notify("No Makefile/CMakeLists.txt and current buffer is not C", vim.log.levels.ERROR)
			return
		end
		local compiler = vim.fn.exepath("clang")
		if compiler == "" then
			vim.notify("clang is not installed", vim.log.levels.ERROR)
			return
		end
		terminal({ compiler, "-std=c23", "-Wall", "-Wextra", "-Wpedantic", "-g", file, "-o", cwd .. "/a.out" }, cwd)
	end
end

local function run()
	local cwd, name = root(), vim.fn.fnamemodify(root(), ":t")
	for _, path in ipairs({
		cwd .. "/build/bin/" .. name,
		cwd .. "/build/" .. name,
		cwd .. "/bin/" .. name,
		cwd .. "/a.out",
	}) do
		if vim.fn.executable(path) == 1 then terminal({ path }, cwd); return end
	end
	vim.notify("No project executable found. Run :CBuild first.", vim.log.levels.WARN)
end

function M.setup()
	vim.api.nvim_create_user_command("CBuild", build, { desc = "Configure and build current C project" })
	vim.api.nvim_create_user_command("CRun", run, { desc = "Run current C project" })
	vim.api.nvim_create_user_command("CClean", function()
		local cwd = root()
		if vim.fn.isdirectory(cwd .. "/build") == 1 then
			terminal({ "cmake", "--build", "build", "--target", "clean" }, cwd)
		elseif vim.fn.filereadable(cwd .. "/Makefile") == 1 then
			terminal({ "make", "clean" }, cwd)
		else
			vim.notify("No build directory or Makefile found", vim.log.levels.WARN)
		end
	end, { desc = "Clean current C project" })
	vim.api.nvim_create_user_command("CFormat", function()
		local formatter = vim.fn.exepath("clang-format")
		if formatter == "" then
			vim.notify("clang-format is not installed", vim.log.levels.ERROR)
			return
		end
		vim.cmd("silent %!clang-format")
	end, { desc = "Format current C buffer with clang-format" })
	vim.api.nvim_create_user_command("CNewProject", function(args)
		require("soul.tools.c_project").create(args.args)
	end, { nargs = 1, desc = "Generate a C23 + CMake project skeleton" })
	require("soul.tools.c").setup()
	require("soul.tools.include_formatter").setup()
end

return M
