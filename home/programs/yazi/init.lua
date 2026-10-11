-- Hide parent pane on start
require("toggle-pane"):entry("min-parent")

function Linemode:mtime()
  local mtime = math.floor(self._file.cha.mtime or 0)
  if mtime == 0 then
    mtime = ""
  elseif os.date("%Y", mtime) == os.date("%Y") then
    mtime = os.date("%b %d %H:%M", mtime)
  else
    mtime = os.date("%b %d  %Y", mtime)
  end

  return string.format("%s", mtime)
end

function Linemode:btime()
  local btime = math.floor(self._file.cha.btime or 0)
  if btime == 0 then
    btime = ""
  elseif os.date("%Y", btime) == os.date("%Y") then
    btime = os.date("%b %d %H:%M", btime)
  else
    btime = os.date("%b %d  %Y", btime)
  end

  return string.format("%s", btime)
end
