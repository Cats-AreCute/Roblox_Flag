--####################################################--
Is this a module script? If so then remove this line.
-- Made by gelo.tua (@LUA_Writer) :>
-- Let me know if there are errors!
--####################################################--
local AssetService 	=	game:GetService("AssetService")
local RunService	=	game:GetService('RunService')
--####################################################--
local flagsToAnimate=	{}
--====================================================--
--<Default Settings>------------------------------------
local input = {	--(!) This is the flag's settings
	flagPosition=	Vector3.new(0,2,0),
	flagImage	=	6270090953
}
local wave = {
	type		=	3,
		--[[
				0:	radial (top left corner)	*default
				1:	linear (from the right)
				2:	linear (from the left)
				3:	realistic (radial + stick to left)
		--]]
	amplitude	=	0.5,
	length		=	4,
	speed		=	6,
}
local points = {
	studs_X		=	10,		--	maximum width
	studs_Y		=	5,		--	maximum height
	padding_X	=	0.5,	--	gap
	padding_Y	=	0.5,	--	gap
}
--====================================================--
local mesh = {}
function mesh:GetVertices()
	local vertices = {}
	for pos_X = 0, points.studs_X, points.padding_X do
		for pos_Y = 0, points.studs_Y, points.padding_Y do
			table.insert(vertices, self.flag:AddVertex(Vector3.new(pos_X, pos_Y, 0)))
		end
	end

	self.vertices = vertices

	return self
end

function mesh:AddTriangles()
	self.backVertices = {}
	for index, vertex in self.vertices do
		self.backVertices[index] = self.flag:AddVertex(self.flag:GetPosition(vertex))
	end

	local rows = 0
	for pos_Y = 0, points.studs_Y, points.padding_Y do
		rows += 1
	end
	local columns = #self.vertices / rows
	
	self.rows = rows
	self.columns = columns
	
	for col = 0, columns - 2 do
		for row = 1, rows - 1 do
			local i = col * rows + row

			local bottomLeft = self.vertices[i]
			local topLeft = self.vertices[i + 1]
			local bottomRight = self.vertices[i + rows]
			local topRight = self.vertices[i + rows + 1]

			self.flag:AddTriangle(bottomLeft, bottomRight, topRight)
			self.flag:AddTriangle(bottomLeft, topRight, topLeft)
		end
	end

	return self
end

function mesh:AddUVs()
	self.tRC = self.flag:GetPosition(self.vertices[#self.vertices])
	local uvIds = {}

	for _, face in self.flag:GetFaces() do
		local faceUVs = {}

		for corner, vertex in self.flag:GetFaceVertices(face) do
			if not uvIds[vertex] then
				local position = self.flag:GetPosition(vertex)
				local u = position.X / self.tRC.X
				local v = 1 - position.Y / self.tRC.Y
				uvIds[vertex] = self.flag:AddUV(Vector2.new(u, v))
			end
			faceUVs[corner] = uvIds[vertex]
		end

		self.flag:SetFaceUVs(face, faceUVs)
	end

	return self
end

function mesh:Construct()
	self.part = AssetService:CreateMeshPartAsync(Content.fromObject(self.flag))
	self.part.Anchored = true
	self.part.Position = self.input.flagPosition
	self.part.Parent = workspace
	self.part.DoubleSided = true

	return self
end

function mesh:AddFlagTexture()
	if not self.part then
		warn('[Flag Failure!]: Part not constructed yet!')
		return self
	end
	self.part.TextureContent = Content.fromUri(`rbxassetid://{self.input.flagImage}`)

	return self
end

function mesh:Play()
	local rP = {}
	for n, vertex in self.vertices do
		 rP[n] = self.flag:GetPosition(vertex)
	end
	
	table.insert(flagsToAnimate, {
		flag = self.flag,
		part = self.part,
		wave = self.wave,
		backVertices = self.backVertices,
		vertices = self.vertices,
		layout = {
			row = self.rows,
			column = self.columns
		},
		
		restPositions = rP,
		tRC = self.tRC
	})

	return self
end

--====================================================--
local function new(dict)
	local self = setmetatable(mesh, {})
	self.flag = AssetService:CreateEditableMesh()
	
	--<settings>--
	self.input = if dict and dict.input then dict.input else input
	self.wave = if dict and  dict.wave then dict.wave else wave
	self.points = if dict and  dict.points then dict.points else points

	--<construction>--
	print(self)
	self:GetVertices()
		:AddTriangles()
		:AddUVs()
		:Construct()
		:AddFlagTexture()
	
	return self
end

return {new=new, __init= function()
	RunService.Heartbeat:Connect(function()
		local t = os.clock()

		for _, info in flagsToAnimate do
			local wave = info.wave
			local rest_ = info.restPositions
			local corner = rest_[info.layout.row]
			local width = rest_[#rest_].X

			for n, rest in rest_ do
				local distance
				if wave.type == 1 then
					distance = info.tRC.X - rest.X
				elseif wave.type == 2 then
					distance = info.tRC.X + rest.X
				else
					distance = (rest - corner).Magnitude
				end

				local phase = (distance - wave.speed * t) * (2 * math.pi / wave.length)
				local height = math.sin(phase)

				if wave.type == 3 then
					height += 0.25 * math.sin(phase * 2.3 - t * 3)
					height *= rest.X / width
				end

				local position = rest + Vector3.new(0, 0, wave.amplitude * height)
				info.flag:SetPosition(info.vertices[n], position)
				info.flag:SetPosition(info.backVertices[n], position)
			end
		end
	end)
end,}
