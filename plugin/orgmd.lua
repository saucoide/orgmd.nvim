if vim.g.loaded_orgmd then
    return
end
vim.g.loaded_orgmd = true

require('orgmd').setup(vim.g.orgmd_config)
require('orgmd.core.colors').init()
require('orgmd.core.command').init()
require('orgmd.core.log').init()
require('orgmd.core.manager').init()
