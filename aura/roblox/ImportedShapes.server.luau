-- Studio's 3D importer leaves a model in Workspace. Its meshes belong to ReplicatedStorage.Shapes, where HeroKit looks for them.
local shapes = game:GetService("ReplicatedStorage"):WaitForChild("Shapes")
local OURS = { "DemonGate", "FireGate", "AtomGate", "PoisonGate", "LightGate", "MapCrystal", "LairGate", "PrismPlate", "PetDragonBody", "CrateBody", "FiendCoil", "SuitFirePlate", "DawnPlate", "FiendTorso", "WyrmHead", "IceCrown", "AtomReactor", "HawkBody", "WhaleBody", "ViperTop", "GolemTorso", "StormDrum" } -- one mesh out of every file
local function ours(model: Model): boolean
	for _, name in OURS do if model:FindFirstChild(name, true) then return true end end
	return false
end
for _, model in workspace:GetChildren() do
	if not model:IsA("Model") or not ours(model) then continue end
	for _, part in model:GetDescendants() do
		if not part:IsA("MeshPart") then continue end
		local old = shapes:FindFirstChild(part.Name)
		if old then old:Destroy() end
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.CFrame = CFrame.identity
		part.Parent = shapes
	end
	model:Destroy()
end
