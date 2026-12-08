---@brief [[
--- Tests for the infoview when interactive widgets are not enabled.
---@brief ]]

local project = require('spec.fixtures').project
local helpers = require 'spec.helpers'

local infoview = require 'lean.infoview'

vim.g.lean_config = vim.tbl_deep_extend(
  'force',
  vim.g.lean_config,
  { infoview = { view_options = { use_widgets = false } } }
)

describe('plain infoviews', function()
  it(
    'shows goals accomplished on the first line of a solved goal',
    helpers.clean_buffer([[example : 37 = 37 := by rfl]], function()
      assert.infoview_contents_at('rfl').are 'Goals accomplished 🎉'
    end)
  )

  it(
    'shows multiple named tactic goals',
    helpers.clean_buffer(
      [[
        example (n : Nat) : n = n := by
          cases n
          · sorry
          · sorry
      ]],
      function()
        assert.infoview_contents_at('ases n').are [[
          ▼ 2 goals
          case zero
          ⊢ 0 = 0

          case succ
          n✝ : Nat
          ⊢ n✝ + 1 = n✝ + 1
        ]]
      end
    )
  )

  it(
    'shows a term goal with no hypotheses',
    helpers.clean_buffer([[def n : Nat := 37]], function()
      assert.infoview_contents_at({ 1, 17 }).are [[
        ▼ expected type (1:16-1:18)
        ⊢ Nat
      ]]
    end)
  )

  it(
    'shows a term goal with one hypothesis',
    helpers.clean_buffer([[def n (x : Nat) : Nat := x]], function()
      assert.infoview_contents_at({ 1, 26 }).are [[
        ▼ expected type (1:26-1:27)
        x : Nat
        ⊢ Nat
      ]]
    end)
  )

  it(
    'shows a term goal with multiple hypotheses',
    helpers.clean_buffer([[def n (A : Type) (a : A) : A := a]], function()
      assert.infoview_contents_at({ 1, 33 }).are [[
          ▼ expected type (1:33-1:34)
          A : Type
          a : A
          ⊢ A
        ]]
    end)
  )

  it(
    'shows mixed tactic and term goals',
    helpers.clean_buffer(
      [[
        example : 37 = 37 := by
          have : Nat := 37
          sorry
      ]],
      function()
        assert.infoview_contents_at({ 2, 18 }).are [[
          this : Nat
          ⊢ 37 = 37

          ▼ expected type (2:17-2:19)
          ⊢ Nat
        ]]
      end
    )
  )

  it(
    'shows mixed tactic and term goals with names',
    helpers.clean_buffer(
      [[
        example (n : Nat) : n = n := by
          cases n
          · sorry
          · sorry
      ]],
      function()
        assert.infoview_contents_at({ 2, 9 }).are [[
          ▼ 2 goals
          case zero
          ⊢ 0 = 0

          case succ
          n✝ : Nat
          ⊢ n✝ + 1 = n✝ + 1

          ▼ expected type (2:9-2:10)
          n : Nat
          ⊢ Nat
        ]]
      end
    )
  )

  it(
    'shows goals with multibyte characters',
    helpers.clean_buffer(
      [[
        set_option linter.defProp false in
        def multibyte {𝔽 : Type} : 𝔽 = 𝔽 := rfl
      ]],
      function()
        assert.infoview_contents_at({ 2, 48 }).are [[
          ▼ expected type (2:40-2:43)
          𝔽 : Type
          ⊢ 𝔽 = 𝔽
        ]]

        assert.infoview_contents_at({ 2, 44 }).are [[
      ]]

        assert.infoview_contents_at({ 2, 46 }).are [[
        ▼ expected type (2:40-2:43)
        𝔽 : Type
        ⊢ 𝔽 = 𝔽
      ]]
      end
    )
  )

  it(
    'shows goals accomplished on lines with multiple declarations',
    helpers.clean_buffer([[example : 2 = 2 := rfl example : 3 = 3 := by]], function()
      assert.infoview_contents_at({ 1, 20 }).are [[
        Goals accomplished 🎉

        ▼ expected type (1:20-1:23)
        ⊢ 2 = 2

        ▼ 1:43-1:45: error:
        unsolved goals
        ⊢ 3 = 3
      ]]

      assert.infoview_contents_at({ 1, 43 }).are [[
        Goals accomplished 🎉

        ⊢ 3 = 3

        ▼ 1:43-1:45: error:
        unsolved goals
        ⊢ 3 = 3
      ]]
    end)
  )

  it(
    'shows goals accomplished when accomplished goal marker is empty string',
    helpers.clean_buffer([[example : 1 = 1 := rfl]], function()
      local prior_config = vim.g.lean_config
      vim.g.lean_config =
        vim.tbl_deep_extend('force', prior_config or {}, { goal_markers = { accomplished = '' } })
      assert.infoview_contents_at({ 1, 20 }).are [[
        Goals accomplished 🎉

        ▼ expected type (1:20-1:23)
        ⊢ 1 = 1
      ]]
      vim.g.lean_config = prior_config
    end)
  )

  describe(
    'diagnostics',
    helpers.with_shared_header('import Lean', function(with_lean)
      it(
        'shows info messages',
        with_lean(
          [[
            import Lean
            elab "#infoMessage" : command => Lean.logInfo "Hello"
            #infoMessage
          ]],
          function()
            assert.infoview_contents_at('^#infoMessage').are [[
              ▼ 3:1-3:13: information:
              Hello
            ]]
          end
        )
      )

      it(
        'shows warning messages',
        with_lean(
          [[
            import Lean
            elab "#warningMessage" : command => Lean.logWarning "Hmm..."
            #warningMessage
          ]],
          function()
            assert.infoview_contents_at('^#warningMessage').are [[
              ▼ 3:1-3:16: warning:
              Hmm...
            ]]
          end
        )
      )

      it(
        'shows error messages',
        with_lean(
          [[
            import Lean
            elab "#errorMessage" : command => Lean.logError "Uh oh!"
            #errorMessage
          ]],
          function()
            assert.infoview_contents_at('^#errorMessage').are [[
              ▼ 3:1-3:14: error:
              Uh oh!
            ]]
          end
        )
      )

      it(
        'shows the full range',
        helpers.clean_buffer(
          [[
            example : 2 = 2 := by
              exact (
                rfl :
                  37
                  =
                  37)
          ]],
          function()
            assert.infoview_contents_at('exact').are [[
              ⊢ 2 = 2

              ▼ 2:3-6:10: error:
              Type mismatch
                rfl
              has type
                37 = 37
              but is expected to have type
                2 = 2
            ]]
          end
        )
      )

      it(
        'shows multiline messages which do not terminate in newlines',
        with_lean(
          [[
            import Lean
            elab "#multilineNoNewline" : command => do
              Lean.logInfo "Multiple\nLine\nMessage"
              Lean.logInfo "Another"
            #multilineNoNewline
          ]],
          function()
            assert.infoview_contents_at('^#multilineNoNewline').are [[
              ▼ 5:1-5:20: information:
              Multiple
              Line
              Message

              ▼ 5:1-5:20: information:
              Another
            ]]
          end
        )
      )

      it(
        'shows multiline messages which do terminate in newlines',
        with_lean(
          [[
            import Lean
            elab "#multilineWithNewline" : command => do
              Lean.logInfo "Multiple\nLines\n"
              Lean.logInfo "Another"
            #multilineWithNewline
          ]],
          function()
            assert.infoview_contents_at('^#multilineWithNewline').are [[
              ▼ 5:1-5:22: information:
              Multiple
              Lines

              ▼ 5:1-5:22: information:
              Another
            ]]
          end
        )
      )

      it(
        'shows multiple messages',
        with_lean(
          [[
            import Lean
            elab "#multipleMessages" : command => do
              Lean.logInfo "So"
              Lean.logWarning "Many..."
              Lean.logError "Messages!"
            #multipleMessages
          ]],
          function()
            assert.infoview_contents_at('^#multipleMessages').are [[
              ▼ 6:1-6:18: information:
              So

              ▼ 6:1-6:18: warning:
              Many...

              ▼ 6:1-6:18: error:
              Messages!
            ]]
          end
        )
      )

      describe('widgets', function()
        local original = package.path
        package.path = package.path .. ';' .. require('spec.fixtures').widgets .. '/?.lua'

        it(
          'shows the alternate text even for known widget instance diagnostics',
          with_lean(
            [[
              import Lean

              open Lean

              @[widget_module]
              def TestingModule : Widget.Module where
                javascript := "
                  import * as React from 'react'
                  export default function(props) { return React.createElement('h1', {}, props[0]) }
                "

              elab "#knownWidget" : command => do
                let widget : MessageData := .ofWidget {
                  id := `showPropWithHover
                  javascriptHash := TestingModule.javascriptHash
                  props := Server.RpcEncodable.rpcEncode ["veryImportantStuff"]
                } "This will be in the hover."
                logInfo widget

              #knownWidget
            ]],
            function()
              assert.infoview_contents_at('^#knownWidget').are [[
                ▼ 20:1-20:13: information:
                This will be in the hover.
              ]]
            end
          )
        )

        it(
          'shows alternate text for unknown widget instance diagnostics',
          with_lean(
            [[
              import Lean

              open Lean

              elab "#unknownWidget" : command => do
                let widget : MessageData := .ofWidget {
                  id := `someUnknownWidget
                  javascriptHash := 0
                  props := Server.RpcEncodable.rpcEncode "veryImportantProp"
                } "You're gonna see this alternate text."
                logInfo widget

              #unknownWidget
            ]],
            function()
              assert.infoview_contents_at('^#unknownWidget').are [[
                ▼ 13:1-13:15: information:
                You're gonna see this alternate text.
              ]]
            end
          )
        )

        package.path = original
      end)

      it(
        'shows diagnostics for files with immediate diagnostics',
        helpers.clean_buffer('import DoesNotExist', function()
          -- FIXME: This is a bug in `wait_for_loading_pins` (which is already
          -- something isn't waiting properly, and nondeterministically we don't
          -- end up with the right contents in tests :/
          helpers.wait:for_ready_infoview()
          vim.wait(10000, function()
            return infoview.get_current_infoview():get_line(1) ~= nil
          end)
          -- the output in this case has the search path in it, so just match a
          -- bit of our expected contents
          assert.are.same(
            [[unknown module prefix 'DoesNotExist']],
            infoview.get_current_infoview():get_line(1)
          )
        end)
      )

      it(
        'shows diagnostics for files with broken syntax',
        helpers.clean_buffer('import 37', function()
          -- FIXME: This is a bug in `wait_for_loading_pins` (which is already
          -- called by `assert.infoview_contents`) -- something isn't waiting
          -- properly, and nondeterministically we don't end up with the right
          -- contents in tests :/
          helpers.wait:for_ready_infoview()
          vim.wait(10000, function()
            return not vim.deep_equal(infoview.get_current_infoview():get_lines(), { '' })
          end)
          assert.infoview_contents.are [[
              ▼ 1:7-1:10: error:
              unexpected token; expected identifier
            ]]
        end)
      )
    end)
  )

  describe(
    'processing message',
    helpers.clean_buffer('#eval IO.sleep 5000', function()
      it('is shown while a file is processing', function()
        helpers.wait:for_file_processing()
        assert.infoview_contents_nowait.are 'Processing file...'
      end)
    end)
  )

  describe('language server dead', function()
    it('is shown when the server is dead', function()
      vim.cmd.edit { project.some_existing_file, bang = true }
      helpers.wait:for_lsp()
      vim.iter(vim.lsp.get_clients { bufnr = 0 }):each(function(client)
        client:stop(true)
      end)
      local succeeded = vim.wait(5000, function()
        return vim.tbl_isempty(vim.lsp.get_clients { bufnr = 0 })
      end)
      assert.message("Couldn't kill the LSP!").is_true(succeeded)
      helpers.wait:for_infoview_contents '🪦'
      assert.infoview_contents_nowait.are '🪦 The Lean language server is dead.'
    end)
  end)
end)
