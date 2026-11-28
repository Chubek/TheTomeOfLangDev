#!/usr/bin/env texlua
------------------------------------------------------------------------
-- build.lua — latexmk wrapper for The Tome of Programming Language Development
--
-- Usage:
--   texlua build.lua              Build with LuaLaTeX
--   texlua build.lua xelatex      Build with XeLaTeX
--   texlua build.lua clean        Clean auxiliary files
--   texlua build.lua distclean    Clean all generated files
--   texlua build.lua watch        Watch and rebuild
--   texlua build.lua count        Count words
------------------------------------------------------------------------

-- l3build also looks for build.lua, but this is a standalone texlua script.
if type(options) == "table" and options.target then
  io.stderr:write("Use texlua build.lua or make; l3build is not configured.\n")
  os.exit(1)
end

local main_file = "the-tome-of-langdev"

------------------------------------------------------------------------
-- Utility functions
------------------------------------------------------------------------

local function execute(cmd, description)
  if description then
    print("\n==> " .. description)
  end
  print("  $ " .. cmd)
  local result, reason, status = os.execute(cmd)
  local code
  if type(result) == "number" then
    -- LuaTeX returns the POSIX wait status, not the shell exit code.
    code = result > 255 and math.floor(result / 256) or result
  elseif result then
    code = 0
  else
    code = reason == "signal" and 128 + (status or 0) or (status or 1)
  end
  if code ~= 0 then
    print("!! Command failed with exit code: " .. tostring(code))
    os.exit(code)
  end
  return code
end

-- Use the same .latexmkrc as Make and direct latexmk invocations.
local latexmk_targets = {
  build = "-lualatex",
  lualatex = "-lualatex",
  xelatex = "-pdfxe",
  pdflatex = "-pdf",
  watch = "-lualatex -pvc",
  clean = "-c",
  distclean = "-C",
}

local function count()
  print("=== Word count estimate ===")
  local cmd = "cat " .. main_file .. ".ltx chapters/*.ltx | " ..
              "sed 's/\\\\[^ ]*//g' | " ..
              "sed '/^%/d' | " ..
              "wc -w"
  execute(cmd)

  print("\n=== Chapter count ===")
  execute("ls chapters/*.ltx 2>/dev/null | wc -l")

  print("\n=== Source file count ===")
  execute("ls sources/*.txt 2>/dev/null | wc -l")
end

local function help()
  print([[
The Tome of Programming Language Development — Build Script

Usage: texlua build.lua [target]
Build output: build/the-tome-of-langdev.pdf

Targets:
  (default)     Build PDF with LuaLaTeX
  xelatex       Build with XeLaTeX
  pdflatex      Build with pdfLaTeX
  clean         Remove auxiliary files
  distclean     Remove all generated files including PDF
  watch         Watch and rebuild on changes
  count         Count words and chapters
  help          Show this help
]])
end

------------------------------------------------------------------------
-- Main dispatch
------------------------------------------------------------------------

local target = arg[1] or "build"

if latexmk_targets[target] then
  execute("latexmk " .. latexmk_targets[target] .. " " .. main_file .. ".ltx")
elseif target == "count" then
  count()
elseif target == "help" or target == "--help" or target == "-h" then
  help()
else
  print("Unknown target: " .. target)
  help()
  os.exit(1)
end
