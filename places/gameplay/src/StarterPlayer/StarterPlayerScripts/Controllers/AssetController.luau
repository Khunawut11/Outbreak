local ContentProvider = game:GetService("ContentProvider")

local AssetController = {}
local animationCache = {} 
local soundCache = {}

function AssetController.PreloadAssets(assetsArray, onComplete)
	task.spawn(function()
		ContentProvider:PreloadAsync(assetsArray)
		if onComplete then
			onComplete()
		end
	end)
end

function AssetController.GetAnimationTrack(animator, animAsset)
	if not animator or not animAsset or not animAsset:IsA("Animation") then return nil end

	local assetId = animAsset.AnimationId

	if not animationCache[animator] then
		animationCache[animator] = {}

		animator.Destroying:Connect(function()
			animationCache[animator] = nil
		end)
	end

	if animationCache[animator][assetId] then
		return animationCache[animator][assetId]
	end

	local track = animator:LoadAnimation(animAsset)
	animationCache[animator][assetId] = track

	return track
end

function AssetController.PlaySoundFromPool(attachment, soundTemplate, maxOverlap)
	if not attachment or not soundTemplate then return nil end

	local soundName = soundTemplate.Name
	maxOverlap = maxOverlap or 5

	if not soundCache[attachment] then
		soundCache[attachment] = {}

		attachment.Destroying:Connect(function()
			soundCache[attachment] = nil
		end)
	end

	if not soundCache[attachment][soundName] then
		soundCache[attachment][soundName] = {}
	end

	local pool = soundCache[attachment][soundName]
	local availableSound = nil
	local now = tick()

	for _, entry in ipairs(pool) do
		local elapsed = now - entry.playedAt
		if entry.sound.TimeLength > 0 and elapsed >= entry.sound.TimeLength then
			availableSound = entry.sound
			entry.playedAt = now
			break
		end
	end

	if not availableSound then
		if #pool < maxOverlap then
			local snd = soundTemplate:Clone()
			snd.Parent = attachment
			local entry = { sound = snd, playedAt = now }
			table.insert(pool, entry)
			availableSound = snd
		else
			local oldestEntry = pool[1]
			local maxElapsed = now - pool[1].playedAt

			for _, entry in ipairs(pool) do
				local elapsed = now - entry.playedAt
				if elapsed > maxElapsed then
					maxElapsed = elapsed
					oldestEntry = entry
				end
			end

			oldestEntry.playedAt = now
			availableSound = oldestEntry.sound
		end
	end

	availableSound:Play()
	return availableSound
end

function AssetController.Init()
	_G.AssetController = AssetController
end

return AssetController