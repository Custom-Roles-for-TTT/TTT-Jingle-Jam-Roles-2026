local TROPHY = {}
TROPHY.id = "trainer"
TROPHY.title = "The Very Best..."
TROPHY.desc = "As a Trainer, win three battles with your Friend in one round"
TROPHY.rarity = 2

function TROPHY:Trigger()
    self.roleMessage = ROLE_TRAINER
    local winCounts = {}

    self:AddHook("DoPlayerDeath", function(ply, attacker, dmg)
        timer.Simple(0.1, function()
            if not IsPlayer(attacker) then return end

            if ply.TTTTrainerKilled then
                local trainer = ply.TTTTrainerKilled
                winCounts[trainer] = (winCounts[trainer] or 0) + 1
            end
        end)
    end)

    self:AddHook("TTTEndRound", function(result)
        for ply, count in pairs(winCounts) do
            print(ply, count)
            if count >= 3 then
                print("Earn!")
                self:Earn(ply)
            end
        end

        table.Empty(winCounts)
    end)
end

function TROPHY:Condition()
    return TTTTrophies:CanRoleSpawn(ROLE_TRAINER)
end

RegisterTTTTrophy(TROPHY)