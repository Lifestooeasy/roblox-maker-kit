-- lune run ui/looks/built/test     (from the kit's top folder)
local process = require("@lune/process")
process.exit(if (require("./built.spec") :: any)() > 0 then 1 else 0)
