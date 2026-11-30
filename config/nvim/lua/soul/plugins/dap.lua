return {
	{
		"mfussenegger/nvim-dap",
		dependencies = { "rcarriga/nvim-dap-ui", "nvim-neotest/nvim-nio", "theHamsta/nvim-dap-virtual-text" },
		keys = {
			{ "<F5>", function() require("dap").continue() end, desc = "Debug: launch / continue" },
			{ "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
			{ "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
			{ "<F12>", function() require("dap").step_out() end, desc = "Debug: step out" },
			{ "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
			{ "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Condition: ")) end, desc = "Conditional breakpoint" },
			{ "<leader>da", function() require("dap").continue({ new = true }) end, desc = "Choose debug configuration" },
			{ "<leader>dA", function()
				local dap = require("dap")
				local configs = dap.configurations.c or {}
				if configs[3] then dap.run(configs[3]) end
			end, desc = "Attach to C process" },
			{ "<leader>du", function() require("dapui").toggle() end, desc = "Toggle debugger UI" },
			{ "<leader>dr", function() require("dap").repl.toggle() end, desc = "Toggle debugger REPL" },
			{ "<leader>dt", function() require("dap").terminate() end, desc = "Terminate debug session" },
		},
		config = function()
			local dap, dapui = require("dap"), require("dapui")
			dapui.setup({
				layouts = {
					{ elements = { "scopes", "breakpoints", "stacks", "watches" }, size = 40, position = "left" },
					{ elements = { "repl", "console" }, size = 10, position = "bottom" },
				},
			})
			require("nvim-dap-virtual-text").setup({})

			local lldb_dap = vim.fn.exepath("lldb-dap")
			local codelldb = vim.fn.exepath("codelldb")
			if lldb_dap ~= "" then
				dap.adapters.lldb = { type = "executable", command = lldb_dap, name = "lldb" }
			elseif codelldb ~= "" then
				dap.adapters.lldb = {
					type = "server",
					port = "$" .. "{port}",
					executable = { command = codelldb, args = { "--port", "$" .. "{port}" } },
				}
			else
				vim.notify("No C/C++ DAP adapter found. Install lldb-dap or codelldb.", vim.log.levels.WARN)
			end

			local function project_root()
				return vim.fs.root(0, { "compile_commands.json", "Makefile", "CMakeLists.txt", ".git" }) or vim.fn.getcwd()
			end
			local function executable_path()
				local root = project_root()
				local name = vim.fn.fnamemodify(root, ":t")
				for _, path in ipairs({
					root .. "/build/bin/" .. name, root .. "/build/" .. name,
					root .. "/bin/" .. name, root .. "/a.out",
				}) do
					if vim.fn.executable(path) == 1 then return path end
				end
				local picked = vim.fn.input("Executable path: ", root .. "/", "file")
				if picked == "" then return nil end
				if vim.fn.executable(picked) ~= 1 then
					vim.notify("Not an executable: " .. picked, vim.log.levels.ERROR)
					return nil
				end
				return picked
			end
			local function program_args()
				local value = vim.fn.input("Program arguments (space-separated): ")
				return value == "" and {} or vim.fn.split(value)
			end

			local configurations = {
				{ name = "Launch C executable", type = "lldb", request = "launch", program = executable_path, cwd = "$" .. "{workspaceFolder}", stopOnEntry = false },
				{ name = "Launch C executable with arguments", type = "lldb", request = "launch", program = executable_path, args = program_args, cwd = "$" .. "{workspaceFolder}", stopOnEntry = false },
				{ name = "Attach to C process", type = "lldb", request = "attach", pid = require("dap.utils").pick_process, cwd = "$" .. "{workspaceFolder}" },
			}
			dap.configurations.c = configurations
			dap.configurations.cpp = vim.deepcopy(configurations)
			dap.configurations.rust = vim.deepcopy(configurations)

			dap.listeners.after.event_initialized["dapui_config"] = function() dapui.open() end
			dap.listeners.before.event_terminated["dapui_config"] = function() dapui.close() end
			dap.listeners.before.event_exited["dapui_config"] = function() dapui.close() end
		end,
	},
}
