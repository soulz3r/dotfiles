local M = {}

function M.setup()
        local map = vim.keymap.set
        local opts = { noremap = true, silent = true }
        local function described(desc)
                return vim.tbl_extend("force", opts, { desc = desc })
        end

        -- Window and buffer navigation.
        map("n", "<C-h>", "<C-w>h", opts)
        map("n", "<C-j>", "<C-w>j", opts)
        map("n", "<C-k>", "<C-w>k", opts)
        map("n", "<C-l>", "<C-w>l", opts)
        map("n", "<M-Tab>", "<C-^>", opts)

        -- Working directory: <leader>c...
        local function current_file_dir()
                local file = vim.api.nvim_buf_get_name(0)
                if file == "" then
                        vim.notify("Current buffer has no file", vim.log.levels.WARN)
                        return nil
                end

                return vim.fn.fnamemodify(file, ":p:h")
        end

        map("n", "<leader>cd", function()
                local dir = current_file_dir()
                if dir then
                        vim.cmd.cd(vim.fn.fnameescape(dir))
                end
        end, described("Change cwd to file directory"))

        map("n", "<leader>cr", function()
                local root = vim.fs.root(0, { ".git" })
                if not root then
                        vim.notify("No Git project root found", vim.log.levels.WARN)
                        return
                end

                vim.cmd.cd(vim.fn.fnameescape(root))
        end, described("Change cwd to Git root"))

        map("n", "<leader>cf", function()
                local path = vim.api.nvim_buf_get_name(0)
                if path == "" then
                        vim.notify("Current buffer has no file", vim.log.levels.WARN)
                        return
                end

                vim.fn.setreg("+", path)
                print(path)
        end, described("Show and copy current file path"))

        -- Keep search results and half-page movements centered.
        map("n", "n", "nzzzv", described("Next search result"))
        map("n", "N", "Nzzzv", described("Previous search result"))
        map("n", "*", "*zz", described("Search word forward"))
        map("n", "#", "#zz", described("Search word backward"))
        map("n", "g*", "g*zz", described("Search partial word forward"))
        map("n", "g#", "g#zz", described("Search partial word backward"))
        map("n", "<C-d>", "<C-d>zz", described("Half page down"))
        map("n", "<C-u>", "<C-u>zz", described("Half page up"))

        -- Editing quality-of-life.
        map("n", "J", "mzJ`z", described("Join lines and keep cursor position"))
        map("x", "p", '"_dP', described("Paste without replacing the yank register"))
        map("n", "<M-j>", ":m .+1<CR>==", described("Move line down"))
        map("n", "<M-k>", ":m .-2<CR>==", described("Move line up"))
        map("x", "<M-j>", ":m '>+1<CR>gv=gv", described("Move selection down"))
        map("x", "<M-k>", ":m '<-2<CR>gv=gv", described("Move selection up"))

        -- Write and quit.
        map("n", "<leader>w", "<cmd>write<CR>", described("Write file"))
        map("n", "<leader>q", "<cmd>confirm q<CR>", described("Quit Neovim"))

        -- Neovim: <leader>n...
        map("n", "<leader>nm", function() require("ui.messages").show_history() end, described("Message history"))
        map("n", "<leader>nc", "<cmd>checkhealth<CR>", described("Check health"))
        map("n", "<leader>nC", function() vim.cmd.edit(vim.fn.stdpath("config") .. "/init.lua") end,
                described("Open init.lua"))
        map("n", "<leader>nr", "<cmd>restart<cr>", described("Reload init.lua"))
        map("n", "<leader>nv", "<cmd>version<CR>", described("Neovim version"))
        map("n", "<leader>nS", "<cmd>scriptnames<CR>", described("Loaded scripts"))

        -- Buffers: <leader>b...
        map("n", "<leader>bb", "<cmd>buffers<CR>", described("List buffers"))
        map("n", "<leader>bn", "<cmd>bnext<CR>", described("Next buffer"))
        map("n", "<leader>bp", "<cmd>bprevious<CR>", described("Previous buffer"))
        map("n", "<leader>bd", "<cmd>bdelete<CR>", described("Delete buffer"))
        map("n", "<leader>bD", "<cmd>bdelete!<CR>", described("Force delete buffer"))
        map("n", "<leader>br", "<cmd>edit<CR>", described("Re-read current file"))

        -- Tabs: <leader>t...
        map("n", "<leader>tt", "<cmd>tabs<CR>", described("List tabs"))
        map("n", "<leader>tn", "<cmd>tabnext<CR>", described("Next tab"))
        map("n", "<leader>tp", "<cmd>tabprevious<CR>", described("Previous tab"))
        map("n", "<leader>td", "<cmd>tabclose<CR>", described("Close tab"))

        -- Windows: <leader>s...
        map("n", "<leader>sv", "<cmd>tab split<CR><cmd>vsplit<CR>", described("Open vertical splits in a new tab"))
        map("n", "<leader>sh", "<cmd>tab split<CR><cmd>split<CR>", described("Open horizontal splits in a new tab"))
        map("n", "<leader>se", "<C-w>=", described("Equalize window sizes"))
        map("n", "<leader>so", "<cmd>only<CR>", described("Close other windows"))
        map("n", "<leader>sr", "<C-w>r", described("Rotate windows"))
        map("n", "<leader>sx", "<cmd>close<CR>", described("Close split"))

        -- UI toggles: <leader>u...
        map("n", "<leader>uw", function() vim.wo.wrap = not vim.wo.wrap end, described("Toggle line wrap"))
        map("n", "<leader>un", function() vim.wo.number = not vim.wo.number end, described("Toggle line numbers"))
        map("n", "<leader>ur", function() vim.wo.relativenumber = not vim.wo.relativenumber end,
                described("Toggle relative numbers"))
        map("n", "<leader>us", function() vim.wo.spell = not vim.wo.spell end, described("Toggle spell checking"))
        map("n", "<leader>ul", function() vim.wo.list = not vim.wo.list end, described("Toggle list characters"))
        map("n", "<leader>uc", function() vim.wo.cursorline = not vim.wo.cursorline end, described("Toggle cursor line"))
        map("n", "<leader>uS", function() vim.wo.signcolumn = vim.wo.signcolumn == "no" and "yes" or "no" end,
                described("Toggle sign column"))

        -- YAP owns the <leader>p... project workflow mappings.
        map("n", "<leader>,", "<cmd>nohlsearch<CR>", described("Clear search highlight"))
        map("n", ",,", "<cmd>nohlsearch<CR>", described("Clear search highlight"))
        map("i", "jj", "<Esc>", opts)
        -- Copy to system clipboard
        map("x", "<leader>y", '"+y', described("Yank to system clipboard"))
        map("n", "<leader>Y", ':%y+<CR>', described("Yank entire file to system clipboard"))
end

return M
