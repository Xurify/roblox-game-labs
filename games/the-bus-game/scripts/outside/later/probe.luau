--!nocheck
return function(e)
	local Skin, Shell = e.client("Bus/Skin"), e.client("Bus/Shell")
	local s = Skin.new and Skin.new() or nil
	print("skin", s)
end
