local Window = require 'std.nvim.window'
local clean_buffer = require('spec.helpers').clean_buffer

vim.o.debug = 'throw'
vim.o.report = 9999

-- These tests do not exercise the infoview, so avoid (automatically)
-- opening ones, reducing load.
vim.g.lean_config =
  vim.tbl_deep_extend('force', vim.g.lean_config, { infoview = { autoopen = false } })

describe('syntax', function()
  describe('string interpolation', function()
    it(
      'is highlighted only in s! strings',
      clean_buffer(
        [[
        def example1 := s!"hello {x}"
        def example2 := "hello {x}"
      ]],
        function()
          local win = Window:current()
          win:set_cursor { 1, 25 }

          local syn1 = vim.fn.synID(vim.fn.line '.', vim.fn.col '.', true)
          assert.matches(
            'nterpolation',
            vim.fn.synIDattr(syn1, 'name'),
            'interpolation highlighted in s! string'
          )

          win:set_cursor { 2, 18 }

          local syn2 = vim.fn.synID(vim.fn.line '.', vim.fn.col '.', true)
          assert.not_matches(
            'nterpolation',
            vim.fn.synIDattr(syn2, 'name'),
            'no interpolation highlighting in regular string'
          )
        end
      )
    )
  end)

  describe('stop', function()
    it(
      'is highlighted only as a tactic',
      clean_buffer(
        [[
        example : True := by stop
        def f (start stop : Nat) := stop
      ]],
        function()
          local syn1 = vim.fn.synID(1, 22, true)
          assert.are.equal('leanSorry', vim.fn.synIDattr(syn1, 'name'))

          local syn2 = vim.fn.synID(2, 29, true)
          assert.are_not.equal('leanSorry', vim.fn.synIDattr(syn2, 'name'))
        end
      )
    )
  end)
end)
