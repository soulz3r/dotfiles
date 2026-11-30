return {
	{
		"mfussenegger/nvim-dap",
		dependencies = { "rcarriga/nvim-dap-ui", "nvim-neotest/nvim-nio", "theHamsta/nvim-dap-virtual-text" },
		keys = {
			{ "<F5>", function() require("dap").continue() end, desc = "Debug: continue" },
			{ "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
			{ "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
			{ "<F12>", function() require("dap").step_out() end, desc = "Debug: step out" },
			{ "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
			{ "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Condition: ")) end, desc = "Conditional breakpoint" },
			{ "<leader>du", function() require("dapui").toggle() end, desc = "Toggle debugger UI" },
			{ "<leader>dr", function() require("dap").repl.toggle() end, desc = "Toggle debugger REPL" },
			{ "<leader>dt", function() require("dap").terminate() end, desc = "Terminate debug session" },
		},
		config = function()
			local dap, dapui = require("dap"), require("dapui")
			dapui.setup({ layouts = {
				{ elements = { "scopes", "breakpoints", "stacks", "watches" }, size = 40, position = "left" },
				{ elements = { "repl", "console" }, size = 10, position = "bottom" },
			} })
			require("nvim-dap-virtual-text").setup({})
			local adapter = vim.fn.exepath("lldb-dap")
			if adapter == "" then adapter = "lldb-dap" end
			dap.adapters.lldb = { type = "executable", command = adapter, name = "lldb" }
			dap.configurations.c = {{
				name = "Launch C executable", type = "lldb", request = "launch",
				program = function()
					local root = vim.fs.root(0, { "compile_commands.json", "Makefile", "CMakeLists.txt", ".git" }) or vim.fn.getcwd()
					local name = vim.fn.fnamemodify(root, ":t")
					for _, path in ipairs({ root .. "/build/" .. name, root .. "/bin/" .. name, root .. "/a.out" }) do
						if vim.fn.executable(path) == 1 then return path end
					end
					return vim.fn.expand(vim.fn.input("Executable path: ", root .. "/"))
				end,
				cwd = "${workspaceFolder}", stopOnEntry = false, args = {},
			}}
			dap.configurations.cpp = dap.configurations.c
			dap.listeners.after.event_initialized["dapui_config"] = function() dapui.open() end
			dap.listeners.before.event_terminated["dapui_config"] = function() dapui.close() end
			dap.listeners.before.event_exited["dapui_config"] = function() dapui.close() end
		end,
	},
}
