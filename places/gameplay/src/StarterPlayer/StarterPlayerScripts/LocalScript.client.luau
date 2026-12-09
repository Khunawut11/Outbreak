local ControllersFolder = script.Parent:WaitForChild("Controllers")
print("--- [Client] Starting Controller Loader ---")

local primaryModules = {}
local guiModules = {}

local function collectModules(folder, isGui)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("ModuleScript") then
			local success, module = pcall(require, child)
			if success then
				if isGui then
					table.insert(guiModules, {Name = child.Name, Module = module})
				else
					table.insert(primaryModules, {Name = child.Name, Module = module})
				end
			else
				warn(`[Loader] Failed to require: {child.Name} | Error: {module}`)
			end
		elseif child:IsA("Folder") then
			if folder == ControllersFolder and child.Name == "GuiController" then
				collectModules(child, true)
			else
				collectModules(child, isGui)
			end
		end
	end
end

collectModules(ControllersFolder, false)

local function initModulesList(moduleList)
	table.sort(moduleList, function(a, b)
		return a.Name < b.Name
	end)
	for _, data in ipairs(moduleList) do
		if data.Module.Init then
			local success, err = pcall(data.Module.Init)
			if success then
				print(`[Loader] Successfully initialized: {data.Name}`)
			else
				warn(`[Loader] Error initializing: {data.Name} | {err}`)
			end
		end
	end
end

-- Primary controllers โหลดก่อน
initModulesList(primaryModules)

-- GUI controllers โหลดทีหลัง (เรียกรวมผ่านฟังก์ชันเดียวจบเลย)
initModulesList(guiModules)

print("--- [Client] All Systems Loaded ---")