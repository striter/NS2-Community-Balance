function ScoringMixin:SetCommanderExitTime(teamNumber, time)
    if #self.weightedCommanderTimes[teamNumber] == 0 then
        return false
    end

    local i = #self.weightedCommanderTimes[teamNumber]
    repeat
        if self.weightedCommanderTimes[teamNumber][i].exit == -1 then
            self.weightedCommanderTimes[teamNumber][i].exit = time
            return true
        end
        i = i - 1
    until i < 1

    return false
end
