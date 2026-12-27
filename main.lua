local mod = RegisterMod("Tainted Lost Birthright", 1)

-- Same odds as Sacred Orb. Qualities that aren't listed are never rerolled.
local REROLL_CHANCE = {
    [0] = 1,
    [1] = 1,
    [2] = 0.33,
}
local RNG_SHIFT_INDEX = 35

local VANILLA_BIRTHRIGHT = CollectibleType.COLLECTIBLE_BIRTHRIGHT
-- Tainted Lost holds this hidden copy instead of the real Birthright, because
-- the official API can't turn off the extra life the real one grants.
local NEW_BIRTHRIGHT = Isaac.GetItemIdByName("  Birthright  ")

if NEW_BIRTHRIGHT <= 0 then
    Isaac.DebugString("[Tainted Lost Birthright] content/items.xml was not loaded, mod disabled")
    return
end

local function isTaintedLost(player)
    return player:GetPlayerType() == PlayerType.PLAYER_THELOST_B
end

local function isEffectActive()
    for i = 0, Game():GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if isTaintedLost(player) and player:HasCollectible(NEW_BIRTHRIGHT) then
            return true
        end
    end
    return false
end

local function shouldReroll(item, rng)
    return rng:RandomFloat() < (REROLL_CHANCE[item.Quality] or 0)
end

local function canBeRerolledInto(id, item)
    return id ~= VANILLA_BIRTHRIGHT -- a second copy does nothing
        and item:HasTags(ItemConfig.TAG_OFFENSIVE) -- the items Tainted Lost can find
        and not item:HasTags(ItemConfig.TAG_QUEST)
        and not item.Hidden
        and item:IsAvailable()
        and not (Game():IsGreedMode() and item:HasTags(ItemConfig.TAG_NO_GREED))
end

-- Runs for every item drawn from a pool, which is also what Sacred Orb affects.
mod:AddCallback(ModCallbacks.MC_POST_GET_COLLECTIBLE, function(_, selected, _, decrease, seed)
    -- Glitched items (TMTRAINER) have negative IDs.
    if selected <= 0 or not isEffectActive() then
        return
    end

    local config = Isaac.GetItemConfig()
    local original = config:GetCollectible(selected)
    if not original or original:HasTags(ItemConfig.TAG_QUEST) then
        return
    end

    local rng = RNG()
    rng:SetSeed(math.max(seed, 1), RNG_SHIFT_INDEX) -- a seed of 0 crashes the game
    if not shouldReroll(original, rng) then
        return
    end

    local itemPool = Game():GetItemPool()

    for id = selected - 1, 1, -1 do
        local item = config:GetCollectible(id) -- nil for unused IDs
        if item and canBeRerolledInto(id, item) and not shouldReroll(item, rng) then
            -- RemoveCollectible returns false if the item had already left the
            -- pools. It must be the last check, since it uses the item up.
            -- Without `decrease` the caller is only peeking, so nothing is used up.
            if not decrease or itemPool:RemoveCollectible(id) then
                return id
            end
        end
    end
    -- Nothing left below: keep the original item.
end)

local function swapCollectible(player, from, to)
    for _ = 1, player:GetCollectibleNum(from, true) do
        player:RemoveCollectible(from, true)
        player:AddCollectible(to, 0, false)
    end
end

-- Covers every way of getting Birthright, and players that change character.
mod:AddCallback(ModCallbacks.MC_POST_PEFFECT_UPDATE, function(_, player)
    if isTaintedLost(player) then
        swapCollectible(player, VANILLA_BIRTHRIGHT, NEW_BIRTHRIGHT)
    else
        swapCollectible(player, NEW_BIRTHRIGHT, VANILLA_BIRTHRIGHT)
    end
end)

local function morphPedestal(pickup, id)
    local touched, wait, options = pickup.Touched, pickup.Wait, pickup.OptionsPickupIndex
    pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, id, true, true, true)
    pickup.Touched, pickup.Wait, pickup.OptionsPickupIndex = touched, wait, options
end

-- Pedestals can't be swapped on sight if someone else could take them, or if
-- they may be cycling between items (morphing could break the cycle).
local function canSwapOnSight()
    for i = 0, Game():GetNumPlayers() - 1 do
        local player = Isaac.GetPlayer(i)
        if not isTaintedLost(player) or player:HasCollectible(CollectibleType.COLLECTIBLE_GLITCHED_CROWN) then
            return false
        end
    end
    return true
end

-- Swaps the pedestal on sight, so that the built-in item description is the one
-- in content/info_display.xml. Mods can't change the description of vanilla items.
mod:AddCallback(ModCallbacks.MC_POST_PICKUP_UPDATE, function(_, pickup)
    if pickup.SubType == VANILLA_BIRTHRIGHT and canSwapOnSight() then
        morphPedestal(pickup, NEW_BIRTHRIGHT)
    end
end, PickupVariant.PICKUP_COLLECTIBLE)

-- Spindown Dice has to count down from the vanilla ID.
mod:AddCallback(ModCallbacks.MC_PRE_USE_ITEM, function()
    for _, entity in ipairs(Isaac.FindByType(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, NEW_BIRTHRIGHT)) do
        morphPedestal(entity:ToPickup(), VANILLA_BIRTHRIGHT)
    end
end, CollectibleType.COLLECTIBLE_SPINDOWN_DICE)

-- For pedestals that weren't swapped on sight: swaps them just before they are
-- picked up, so that the pickup text is the new one instead of "Extra life".
mod:AddCallback(ModCallbacks.MC_PRE_PLAYER_COLLISION, function(_, player, collider)
    local pickup = collider:ToPickup()
    if pickup
        and pickup.Variant == PickupVariant.PICKUP_COLLECTIBLE
        and pickup.SubType == VANILLA_BIRTHRIGHT
        and isTaintedLost(player)
        and pickup.Wait <= 0
        and player:IsItemQueueEmpty()
        and pickup.Price <= player:GetNumCoins()
    then
        morphPedestal(pickup, NEW_BIRTHRIGHT)
    end
end)
