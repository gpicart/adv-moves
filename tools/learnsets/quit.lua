-- Boots far enough for every mod to load (the dump prints at load), then
-- quits.  Used by tools/learnsets.sh.
local U = require("tests.drivers.util")
return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  love.event.quit(0)
end
