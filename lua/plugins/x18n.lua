-- x18n (https://x18n.dev) language server + editor UI, dogfooded from the local checkout.
return {
  {
    'kvoon3/x18n.nvim',
    dir = '~/i/x18n.nvim',
    opts = function()
      return {
        lsp = {
          capabilities = require('blink.cmp').get_lsp_capabilities(),
          --[[ The terminal font has no color glyph for the zh-TW flag, so keep
            the locale codes and skip flags in hover and completion docs. ]]
          init_options = { showFlags = false },
          --[[ Use the server's auto-detection: broad project markers start the
            client, then x18n decides which projects and locales exist. The
            server stays resident in plain JS roots (an accepted trade). ]]
          root_markers = {
            'x18n.config.ts',
            'x18n.config.yml',
            'x18n.config.json',
            'package.json',
            'composer.json',
            'Gemfile',
            '.git',
          },
          workspace_required = true,
        },
      }
    end,
    config = function(_, opts)
      require('x18n').setup(opts)

      require('cmdr').add {
        {
          desc = 'x18n: open the web UI',
          cat = 'lsp',
          cmd = function()
            require('x18n.actions').open_ui()
          end,
        },
        {
          desc = 'x18n: extract hard strings in this file',
          cat = 'lsp',
          cmd = function()
            require('x18n.actions').extract()
          end,
        },
      }
    end,
  },
}
