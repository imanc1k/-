-- Studio's 3D importer leaves a model in Workspace. Its meshes belong to ReplicatedStorage.Shapes, where HeroKit looks for them.
local shapes = game:GetService("ReplicatedStorage"):WaitForChild("Shapes")
for _, model in workspace:GetChildren() do
	if not model:IsA("Model") or not (model:FindFirstChild("DemonGate", true) or model:FindFirstChild("MapCrystal", true) or model:FindFirstChild("LairGate", true) or model:FindFirstChild("PrismPlate", true) or model:FindFirstChild("PetDragonBody", true) or model:FindFirstChild("CrateBody", true) or model:FindFirstChild("FiendCoil", true) or model:FindFirstChild("SuitFirePlate", true) or model:FindFirstChild("DawnPlate", true) or model:FindFirstChild("FiendTorso", true) or model:FindFirstChild("WyrmHead", true) or model:FindFirstChild("IceCrown", true) or model:FindFirstChild("AtomReactor", true) or model:FindFirstChild("HawkBody", true) or model:FindFirstChild("WhaleBody", true) or model:FindFirstChild("ViperTop", true) or model:FindFirstChild("GolemTorso", true) or model:FindFirstChild("StormDrum", true)) then continue end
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
