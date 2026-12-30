-- Repositions the cmdline as a centered floating window, powered by Neovim's native ui2 system.
return {
	"rachartier/tiny-cmdline.nvim",
	init = function()
    -- This might affect some other plugin that uses ui2, watch out
    require("vim._core.ui2").enable({})
  end,
	config = function()
		vim.o.cmdheight = 0
		require("tiny-cmdline").setup({
			-- Cmdline window width
			width = {
				value = "60%", -- "N%" = fraction of editor columns, integer = absolute columns
				min = 40, -- minimum width in columns
				max = 80, -- maximum width in columns
			},

			-- Window position ("N%" = fraction of available space, integer = absolute columns/rows)
			position = {
				x = "50%", -- horizontal: "0%" = left, "50%" = center, "100%" = right
				y = "85%", -- vertical:   "0%" = top,  "50%" = center, "100%" = bottom
			},

			-- Border style for the floating window
			-- nil inherits vim.o.winborder at setup() time, falling back to "rounded"
			-- Set to "none" to disable the border
			border = nil,

			-- Horizontal offset of the completion menu anchor from the window's left inner edge
			-- Used to align blink.cmp / nvim-cmp menus with the cmdline window
			menu_col_offset = 3,

			-- Cmdline types rendered at the bottom of the screen instead of centered
			-- "/" and "?" (search) are kept native by default
			native_types = { "/", "?" },

			-- Keep dialog-backed prompts (confirm, wildlist, etc.) at the bottom
			-- Set to false to center them too (see stack_dialog)
			native_dialogs = true,

			-- With native_dialogs = false, move ui2's dialog window (the confirm() message,
			-- inputlist() items, ...) directly above the floating cmdline, in the same style.
			-- Otherwise the dialog stays at the bottom while its prompt is centered.
			stack_dialog = false,

			-- Dynamic popup title (rendered on the floating border)
			-- Disabled by default; set enabled = true to opt in
			-- Has no effect when border = "none" or when the cmdline is rendered via native_types
			title = {
				enabled = false,
				pos = "center", -- "left" | "center" | "right"
				-- formats = { ... }: ordered { type, pattern, title, symbol?, symbol_hl? } entries,
				-- first match wins. Also supplies replace_prompt's symbol (see "Replacing the prompt
				-- character"), even when the title itself is disabled.
			},

			-- Show the matching title format's `symbol` instead of the cmdline type character (":" etc.)
			-- See "Replacing the prompt character" below
			replace_prompt = false,

			-- Optional callback invoked after every reposition
			on_reposition = nil,
		})

		-- Keep global winblend for other floats, but make the popup cmdline fully opaque
    -- This might also affect some other plugin that uses ui2, watch out
    -- Fine as long as another plugin doesn't use ui2.wins.cmd
		vim.api.nvim_create_autocmd("FileType", {
			pattern = "cmd",
			callback = function()
				vim.schedule(function()
					local ok, ui2 = pcall(require, "vim._core.ui2")
					local win = ok and ui2.wins and ui2.wins.cmd
					if win and vim.api.nvim_win_is_valid(win) then
						vim.api.nvim_set_option_value("winblend", 0, { win = win })
					end
				end)
			end,
		})
	end,
}
