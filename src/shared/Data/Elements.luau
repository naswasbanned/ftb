--!strict

local Types = require("../Types")
type ElementType = Types.ElementType

local Elements = {}

Elements.List = { "Pyro", "Frost", "Volt", "Venom", "Nature", "Void" } :: { ElementType }

Elements.Colors = {
	Pyro = { 239, 83, 50 },
	Frost = { 96, 198, 255 },
	Volt = { 250, 214, 52 },
	Venom = { 132, 214, 70 },
	Nature = { 68, 186, 102 },
	Void = { 162, 92, 245 },
}

-- Triangle 1: Pyro > Nature > Frost > Pyro
-- Triangle 2: Volt > Venom > Void > Volt
local SUPER_EFFECTIVE: { [ElementType]: ElementType } = {
	Pyro = "Nature",
	Nature = "Frost",
	Frost = "Pyro",
	Volt = "Venom",
	Venom = "Void",
	Void = "Volt",
}

function Elements.GetMultiplier(attackElement: ElementType, defendElement: ElementType): number
	if SUPER_EFFECTIVE[attackElement] == defendElement then
		return 1.25
	end
	if SUPER_EFFECTIVE[defendElement] == attackElement then
		return 0.80
	end
	return 1.0
end

return Elements
