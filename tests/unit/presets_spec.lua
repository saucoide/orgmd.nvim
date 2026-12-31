---@module 'luassert'

describe('presets', function()
    ---@param user orgmd.UserConfig
    ---@param expected orgmd.UserConfig
    local function validate(user, expected)
        local actual = require('orgmd.lib.presets').get(user)
        assert.same(expected, actual)
    end

    it('override', function()
        validate({
            code = { style = 'none' },
            overrides = {
                buftype = { nofile = { code = { style = 'normal' } } },
                preview = { pipe_table = { style = 'normal' } },
            },
        }, {
            code = { enabled = false },
            overrides = {
                buftype = { nofile = { code = { language = false } } },
                preview = { pipe_table = { border_enabled = false } },
            },
        })
    end)
end)
