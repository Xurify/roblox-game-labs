--!strict
local Menu = { showing = false }
Menu.hunt = (nil :: any) :: ({ [string]: any }?) -> ()
Menu.home = (nil :: any) :: () -> ()
Menu.changed = (nil :: any) :: () -> ()
function Menu.start() end
function Menu.open(_page: string?) end
function Menu.close() end
return Menu
