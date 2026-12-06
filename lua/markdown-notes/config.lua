local M = {}

M.defaults = {
	vault_path = "~/repos/notes",
	templates_path = "~/repos/notes/sys/templates",
	dailies_path = "~/repos/notes/personal/dailies/2025",
	weekly_path = "~/repos/notes/personal/weekly",
	-- Weekly note file name (without .md) and the {{week_id}} template variable.
	-- {{year}} is the ISO year, {{week}} the zero-padded ISO week number.
	weekly_filename = "W{{week}}-{{year}}-Weekly-Review",
	weekly_id = "W{{week}}-{{year}}",
	notes_subdir = "notes",
	default_template = nil, -- Optional default template for new notes
	-- "none": use title slug only; "timestamp": prepend unix timestamp (legacy)
	filename_prefix = "none",
	-- Maps template name -> subdirectory (relative to vault_path) for template-based routing
	template_dirs = {},
	-- Optional command that creates a missing daily note, as a list of args.
	-- "{{date}}" in any arg is replaced with the note's date (YYYY-MM-DD).
	-- Falls back to the Daily.md template if the command fails.
	daily_note_command = nil,
	-- Fuzzy picker backend: "fzf" (fzf-lua), "snacks" (snacks.nvim), or "auto"
	-- (fzf-lua if installed, otherwise snacks.nvim). Global; set it in setup().
	picker = "auto",

	-- Template substitution variables
	template_vars = {
		date = function()
			return os.date("%Y-%m-%d")
		end,
		time = function()
			return os.date("%H:%M")
		end,
		datetime = function()
			return os.date("%Y-%m-%d %H:%M")
		end,
		title = function()
			return vim.fn.expand("%:t:r")
		end,
		yesterday = function()
			return os.date("%Y-%m-%d", os.time() - 86400)
		end,
		tomorrow = function()
			return os.date("%Y-%m-%d", os.time() + 86400)
		end,
		-- Week-related variables
		week_number = function()
			return os.date("%U")
		end,
		week_year = function()
			return os.date("%Y")
		end,
		week_id = function()
			return "W" .. os.date("%U") .. "-" .. os.date("%Y")
		end,
		-- Full date format variables
		full_date = function()
			return os.date("%A, %B %d, %Y")
		end,
		year = function()
			return os.date("%Y")
		end,
		month = function()
			return os.date("%B")
		end,
		day_name = function()
			return os.date("%A")
		end,
	},

	-- Default workspace (optional)
	default_workspace = nil,

	-- UI behavior
	ui = {
		-- Show file preview when renaming notes that have links
		show_rename_preview = true,
	},

	-- Key mappings
	mappings = {
		daily_note_today = "<leader>nd",
		daily_note_yesterday = "<leader>ny",
		daily_note_tomorrow = "<leader>nt",
		weekly_note_this_week = "<leader>nWw",
		weekly_note_last_week = "<leader>nWl",
		weekly_note_next_week = "<leader>nWn",
		new_note = "<leader>nn",
		new_note_from_template = "<leader>nc",
		find_notes = "<leader>nf",
		search_notes = "<leader>ns",
		insert_link = "<leader>nl",
		insert_template = "<leader>np",
		search_tags = "<leader>ng",
		show_backlinks = "<leader>nb",
		follow_link = "gf",
		rename_note = "<leader>nr",
		pick_workspace = "<leader>nw",
		toggle_checkbox = "<leader>nx",
	},
}

M.workspaces = {}
M.default_workspace = nil
M.current_active_workspace = nil
M.options = {}

local function deep_extend(target, source)
	for k, v in pairs(source) do
		if type(v) == "table" and type(target[k]) == "table" then
			deep_extend(target[k], v)
		else
			target[k] = v
		end
	end
	return target
end

function M.setup(opts)
	if vim and vim.tbl_deep_extend then
		M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
	else
		-- Fallback for test environment
		M.options = {}
		for k, v in pairs(M.defaults) do
			M.options[k] = v
		end
		if opts then
			deep_extend(M.options, opts)
		end
	end

	-- Set default workspace if specified in config
	if M.options.default_workspace then
		M.default_workspace = M.options.default_workspace
	end
end

function M.setup_workspace(name, opts)
	local workspace_config
	if vim and vim.tbl_deep_extend then
		workspace_config = vim.tbl_deep_extend("force", M.defaults, opts or {})
	else
		workspace_config = {}
		for k, v in pairs(M.defaults) do
			workspace_config[k] = v
		end
		if opts then
			deep_extend(workspace_config, opts)
		end
	end
	M.workspaces[name] = workspace_config
end

local function ensure_active_workspace()
	-- If no active workspace set, use default workspace
	if M.current_active_workspace == nil then
		if M.default_workspace and M.workspaces[M.default_workspace] then
			M.current_active_workspace = M.default_workspace
		else
			-- Fall back to first configured workspace
			local first_workspace_name = next(M.workspaces)
			if first_workspace_name then
				M.current_active_workspace = first_workspace_name
			end

			-- If no workspaces configured, create a "default" workspace from base config
			if M.current_active_workspace == nil then
				M.workspaces["default"] = M.options
				M.current_active_workspace = "default"
			end
		end
	end

	-- Validate current active workspace still exists
	if not M.workspaces[M.current_active_workspace] then
		if M.default_workspace and M.workspaces[M.default_workspace] then
			M.current_active_workspace = M.default_workspace
		else
			-- Fall back to first workspace
			local first_workspace_name = next(M.workspaces)
			if first_workspace_name then
				M.current_active_workspace = first_workspace_name
			end
		end
	end
end

function M.get_current_config(bufnr)
	ensure_active_workspace()
	-- Always return a workspace config (guaranteed to exist)
	return M.workspaces[M.current_active_workspace], M.current_active_workspace
end

function M.get_workspaces()
	return M.workspaces
end

function M.set_active_workspace(name)
	if M.workspaces[name] then
		M.current_active_workspace = name
		return true
	else
		vim.notify("Workspace '" .. name .. "' not found", vim.log.levels.ERROR)
		return false
	end
end

function M.get_active_workspace()
	return M.current_active_workspace
end

function M.set_default_workspace(name)
	if M.workspaces[name] then
		M.default_workspace = name
		return true
	else
		vim.notify("Workspace '" .. name .. "' not found", vim.log.levels.ERROR)
		return false
	end
end

function M.get_default_workspace()
	return M.default_workspace
end

return M
