return function(name, spec)
  return vim.tbl_extend('force', {
    name = name,
    dir = vim.g.devterminal_plugin_root .. '/' .. name,
  }, spec or {})
end
