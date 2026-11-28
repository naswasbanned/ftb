--!strict
-- Centralized Motion & "Juice" Presets (per design.md §9)

local TweenService = game:GetService("TweenService")

local Motion = {}

Motion.ReducedMotion = false

Motion.Preset = {
	PanelOpen = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	PanelClose = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	ButtonHover = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	ButtonPress = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	ButtonRelease = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	RibbonDrop = TweenInfo.new(0.45, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
	StarPop = TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	StatBar = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	ToastIn = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	ToastOut = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
}

function Motion.GetInfo(info: TweenInfo): TweenInfo
	if Motion.ReducedMotion then
		return TweenInfo.new(
			math.min(0.08, info.Time),
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		)
	end
	return info
end

function Motion.Tween(instance: Instance, info: TweenInfo, props: { [string]: any }): Tween
	local tw = TweenService:Create(instance, Motion.GetInfo(info), props)
	tw:Play()
	return tw
end

-- Smoothly counts an integer display label from oldVal -> newVal over 0.45s
function Motion.CountUpLabel(
	label: TextLabel,
	fromVal: number,
	toVal: number,
	formatter: (number) -> string
)
	if Motion.ReducedMotion or fromVal == toVal then
		label.Text = formatter(toVal)
		return
	end
	local token = (label:GetAttribute("CountToken") or 0) :: number + 1
	label:SetAttribute("CountToken", token)
	task.spawn(function()
		local duration = 0.45
		local t0 = os.clock()
		while label.Parent and label:GetAttribute("CountToken") == token do
			local alpha = math.clamp((os.clock() - t0) / duration, 0, 1)
			local eased = 1 - (1 - alpha) * (1 - alpha)
			local cur = math.floor(fromVal + (toVal - fromVal) * eased + 0.5)
			label.Text = formatter(cur)
			if alpha >= 1 then
				break
			end
			task.wait()
		end
	end)
end

-- Horizontal shake for locked/insufficient clicks
function Motion.ShakeHorizontal(frame: GuiObject)
	if Motion.ReducedMotion then
		return
	end
	local orig = frame.Position
	task.spawn(function()
		local offsets = { -6, 6, -4, 4, -2, 0 }
		for _, dx in offsets do
			if not frame.Parent then
				break
			end
			frame.Position =
				UDim2.new(orig.X.Scale, orig.X.Offset + dx, orig.Y.Scale, orig.Y.Offset)
			task.wait(0.035)
		end
		if frame.Parent then
			frame.Position = orig
		end
	end)
end

return Motion
