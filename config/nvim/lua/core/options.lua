local M = {}

function M.setup()
        vim.g.loaded_netrw = 1
        vim.g.loaded_netrwPlugin = 1

        -- Editing behavior, aligned with SalarAlo's configuration.
        vim.opt.number = true
        vim.opt.relativenumber = true
        vim.opt.tabstop = 8
        vim.opt.shiftwidth = 8
        vim.opt.expandtab = true
        vim.opt.autoindent = true
        vim.opt.cindent = true
        vim.opt.smartindent = true
        vim.opt.copyindent = true
        vim.opt.preserveindent = true
        vim.opt.wrap = false
        vim.opt.cursorline = true
        vim.opt.list = true

        -- All supported listchars are set explicitly.
        -- Values that look like defaults are still written out for reference.
        vim.opt.listchars = {
                eol = " ",
                tab = "→ ",
                space = " ",
                multispace = " ",
                lead = " ",
                -- lead = ".",
                leadmultispace = " ",
                leadtab = "→ ",
                trail = "·",
                extends = ">",
                precedes = "<",
                conceal = " ",
                nbsp = "␣",
        }

        -- All supported fillchars are set explicitly.
        -- Blank values intentionally hide the corresponding decoration.
        vim.opt.fillchars = {
                stl = " ",
                stlnc = " ",
                wbr = " ",
                horiz = "─",
                horizup = "┴",
                horizdown = "┬",
                vert = "│",
                vertleft = "┤",
                vertright = "├",
                verthoriz = "┼",
                fold = " ",
                foldopen = " ",
                foldclose = " ",
                foldsep = " ",
                foldinner = " ",
                diff = "-",
                msgsep = " ",
                eob = " ",
                lastline = "@",
                trunc = ">",
                truncrl = "<",
        }

        vim.opt.background = "dark"
        vim.opt.signcolumn = "no"
        vim.opt.foldcolumn = "0"
        vim.opt.backspace = { "indent", "eol", "start" }
        -- nvim-ufo manages folds itself; marker folding prevents its providers from running.
        vim.opt.foldmethod = "manual"

        vim.opt.ignorecase = true
        vim.opt.smartcase = true
        vim.opt.incsearch = true
        vim.opt.hlsearch = true
        vim.opt.inccommand = "split"

        vim.opt.splitbelow = true
        vim.opt.splitright = true
        vim.opt.mouse = "a"
        vim.opt.confirm = true
        vim.opt.updatetime = 250
        vim.opt.timeoutlen = 500
        vim.opt.completeopt = { "menuone", "noselect" }

        vim.opt.breakindent = true
        vim.opt.linebreak = true
        vim.opt.showbreak = "↳ "
        vim.opt.termguicolors = true
        vim.opt.winblend = 0
        vim.opt.pumblend = 0

        vim.filetype.add({
                extension = {
                        gd = "gdscript",
                        gdshader = "gdshader",
                        gdshaderinc = "gdshaderinc",
                        tres = "gdresource",
                        tscn = "gdresource",
                        typ = "typst",
                        h = "c",
                        hpp = "cpp",
                },
                filename = { ["project.godot"] = "godot" },
        })

        local undo_dir = vim.fn.stdpath("state") .. "/undo"
        vim.fn.mkdir(undo_dir, "p")
        vim.opt.undodir = undo_dir
        vim.opt.undofile = true
end

return M
