local weekly = require("markdown-notes.weekly")
local config = require("markdown-notes.config")

describe("weekly", function()
	before_each(function()
		config.options = {}
		config.workspaces = {}
		config.setup({
			weekly_path = "/tmp/test-weekly-notes",
			templates_path = "/tmp/test-templates",
		})
	end)

	describe("open_weekly_note", function()
		it("creates weekly note with ISO week format", function()
			-- This is a basic test to verify the module loads and function exists
			assert.is_function(weekly.open_weekly_note)
		end)
	end)

	describe("get_week_info", function()
		local dec6 = os.time({ year = 2026, month = 12, day = 6, hour = 12 })

		it("keeps the default file name and id", function()
			local file, vars = weekly.get_week_info(dec6, config.defaults)
			assert.equals("W49-2026-Weekly-Review", file)
			assert.equals("W49-2026", vars.week_id)
			assert.equals("49", vars.week_number)
			assert.equals("2026", vars.week_year)
			assert.equals("Week 49, 2026", vars.title)
		end)

		it("uses the configured file name and id formats", function()
			local file, vars = weekly.get_week_info(dec6, {
				weekly_filename = "{{year}}-W{{week}}",
				weekly_id = "{{year}}-W{{week}}",
			})
			assert.equals("2026-W49", file)
			assert.equals("2026-W49", vars.week_id)
			assert.equals("2026-W49", vars.week_file)
		end)

		it("gives previous and next week links", function()
			local _, vars = weekly.get_week_info(dec6, { weekly_filename = "{{year}}-W{{week}}" })
			assert.equals("2026-W48", vars.prev_week_file)
			assert.equals("Week 48, 2026", vars.prev_week_title)
			assert.equals("2026-W50", vars.next_week_file)
			assert.equals("Week 50, 2026", vars.next_week_title)
		end)

		it("crosses the year boundary by ISO week", function()
			-- Jan 1, 2027 is a Friday: ISO week 53 of 2026
			local jan1 = os.time({ year = 2027, month = 1, day = 1, hour = 12 })
			local file, vars = weekly.get_week_info(jan1, { weekly_filename = "{{year}}-W{{week}}" })
			assert.equals("2026-W53", file)
			assert.equals("2026-W52", vars.prev_week_file)
			assert.equals("2027-W01", vars.next_week_file)
			assert.equals("Week 1, 2027", vars.next_week_title)
		end)
	end)
end)
