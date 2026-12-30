--- Blend color `fg` over color `bg` (both 0xRRGGBB integers) by `alpha`
---@param fg integer
---@param bg integer
---@param alpha number 0 = all `bg`, 1 = all `fg`
---@return integer
return function(fg, bg, alpha)
  local result = 0
  for shift = 0, 16, 8 do
    local f = bit.band(bit.rshift(fg, shift), 0xff)
    local b = bit.band(bit.rshift(bg, shift), 0xff)
    local mixed = math.floor(f * alpha + b * (1 - alpha) + 0.5)
    result = bit.bor(result, bit.lshift(mixed, shift))
  end
  return result
end
