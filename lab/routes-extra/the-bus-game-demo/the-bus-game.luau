-- For games/the-bus-game/scripts/demo.sh: takes a picture whenever the demo of a part asks for one (kit.shot).
return function(Lab)
	local me = Lab.player
	me:SetAttribute("Lab", true)
	local since = os.clock()
	while os.clock() - since < 600 do
		local name = me:GetAttribute("Shot")
		if name then
			Lab.shot(name)
			me:SetAttribute("Shot", nil)
		elseif me:GetAttribute("DemoDone") then
			Lab.log("DEMO done")
			return
		end
		task.wait()
	end
end
