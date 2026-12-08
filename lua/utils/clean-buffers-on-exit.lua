-- Delete transient plugin buffers (CodeCompanion, Outline, ...) before Neovim
-- quits. Session managers write the current windows/buffers to a session on
-- VimLeavePre, so if these are still around they are recreated on the next
-- start (e.g. "✨ [CodeCompanion]  ...").
--
-- This has no dependency on persistence.nvim: it only uses vanilla Neovim
-- events. setup() is called from init.lua before lazy.nvim loads any plugin,
-- so this VimLeavePre handler is registered (and therefore runs) before any
-- session manager's own VimLeavePre handler.
--
-- :restart is a special case: it calls :mksession *before* running the normal
-- exit path, so VimLeavePre (and this cleanup) runs too late to affect the
-- session it restores. Use M.restart() instead of :restart directly.
--
-- Neo-tree is deliberately NOT in the list below. A session stores its window
-- as a plain listed buffer ("neo-tree filesystem [N]") which bufferline then
-- shows as a normal tab instead of the tree panel. Rather than dropping the
-- tree, neotree.lua reopens it in its left window after SessionLoadPost.
--
-- To clean another plugin's buffers, add an entry to M.buffers below. An entry
-- matches a buffer when either its `filetype` or its `name` (Lua pattern) hits.

local M = {}

---@class CleanBufferMatcher
---@field desc string? Human readable label, only for the people reading this file
---@field filetype string? Exact value of the buffer's 'filetype'
---@field name string? Lua pattern matched against the buffer name

---@type CleanBufferMatcher[]
M.buffers = {
	{ desc = "CodeCompanion", filetype = "codecompanion", name = "CodeCompanion" },
	{ desc = "Outline", filetype = "Outline", name = "OUTLINE" },
	{ desc = "Trouble", filetype = "trouble" },
	{ desc = "BetterTerm", filetype = "better_term" },
}

---@param buf integer
---@param matcher CleanBufferMatcher
---@return boolean
local function matches(buf, matcher)
	if matcher.filetype and vim.bo[buf].filetype == matcher.filetype then
		return true
	end

	if matcher.name then
		local name = vim.api.nvim_buf_get_name(buf)
		if name ~= "" and name:find(matcher.name) then
			return true
		end
	end

	return false
end

--- Register a matcher to be cleaned on exit.
---@param matcher CleanBufferMatcher
---@return CleanBufferMatcher
function M.add(matcher)
	table.insert(M.buffers, matcher)
	return matcher
end

--- Delete every buffer that matches a registered matcher.
---@return integer # number of buffers deleted
function M.clean()
	local deleted = 0

	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_valid(buf) then
			for _, matcher in ipairs(M.buffers) do
				if matches(buf, matcher) then
					if pcall(vim.api.nvim_buf_delete, buf, { force = true }) then
						deleted = deleted + 1
					end
					break
				end
			end
		end
	end

	return deleted
end

--- Clean the buffers now and then restart Neovim. Unlike a plain :restart, the
--- session that gets restored will not contain the transient buffers.
function M.restart()
	M.clean()
	vim.cmd("restart")
end

local did_setup = false

--- Clean the registered buffers right before Neovim exits, which is also when
--- session managers write their session. Calling this more than once is a no-op.
function M.setup()
	if did_setup then
		return
	end
	did_setup = true

	local group = vim.api.nvim_create_augroup("CleanBuffersOnExit", { clear = true })

	-- Autocommands run in registration order. init.lua calls setup() before
	-- require("lazy").setup("plugins"), so this runs before persistence.nvim
	-- (or any other session manager) gets to save on VimLeavePre.
	vim.api.nvim_create_autocmd("VimLeavePre", {
		group = group,
		desc = "Drop transient buffers before quitting",
		callback = M.clean,
	})
end

return M
