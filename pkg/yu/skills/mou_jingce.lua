local mouJingce = fk.CreateSkill {
  name = "mou__jingce",
  tags = { Skill.Compulsory },
}

Fk:loadTranslationTable{
  ["mou__jingce"] = "精策",
  [":mou__jingce"] = "锁定技，回合开始时，若你没有“精策”牌，则你清除未验证的预测记录，然后将牌堆顶三张牌置于你的武将牌上，称为“精策”牌；" ..
  "回合结束时，你预测将获得这些“精策”牌的角色或不被任何角色获得，然后根据预测顺序将这些牌分别置为牌堆顶的第三、六、九张牌" ..
  "（无法置入该位置的牌改为置于牌堆底）。若你预测正确，则你分别摸一、二、三张牌。",

  ["@[mou__jingce_cards]"] = "精策猜测",
  ["#mou__jingce-predict"] = "精策：请选择放置于牌堆顶第%arg张的牌，以及获得此牌的角色",
  ["@predict_to"] = "预测<br>",
  ["#nobody"] = "无人获得",

  ["$mou__jingce1"] = "",
  ["$mou__jingce2"] = "",
}

Fk:addQmlMark{
  name = "mou__jingce_cards",
  qml_path = function(name, value, p)
    -- if Self == p then
    --   return "packages/mougong/qml/mouJingceCards"
    -- end
    return ""
  end,
  how_to_show = function(name, value, p)
    if type(value) ~= "table" then return " " end
    return tostring(#value)
  end,
}

mouJingce:addEffect(fk.TurnStart, {
  anim_type = "control",
  can_trigger = function(self, event, target, player, data)
    return
      target == player and
      player:hasSkill(mouJingce.name) and
      #player:getPile("mou__jingce") == 0
  end,
  on_use = function(self, event, target, player, data)
    ---@type string
    local skillName = mouJingce.name
    local room = player.room
    room:setPlayerMark(player, "@[mou__jingce_cards]", 0)
    player:addToPile("mou__jingce", room:getNCards(3), false, skillName)
  end,
})

mouJingce:addEffect(fk.TurnEnd, {
  anim_type = "control",
  can_trigger = function(self, event, target, player, data)
    return
      target == player and
      player:hasSkill(mouJingce.name) and
      #player:getPile("mou__jingce") > 0
  end,
  on_use = function(self, event, target, player, data)
    ---@type string
    local skillName = mouJingce.name
    local room = player.room
    local jingceCards = player:getPile("mou__jingce")

    local jingcePredict = {}
    local jingceCardsNum = #jingceCards
    for i = 1, jingceCardsNum do
      local putPosition = math.min((#jingcePredict + 1) * 3, #room.draw_pile + 1)
      local success, dat = room:askToUseActiveSkill(
        player,
        {
          skill_name = "mou__jingce_select",
          prompt = "#mou__jingce-predict:::" .. putPosition,
          cancelable = false,
          extra_data = { cards = jingceCards, targets = table.map(room.alive_players, Util.IdMapper) },
        }
      )

      if not dat then
        dat = { cards = { jingceCards[1] } }
      end

      table.insert(jingcePredict, {
        move = {
          ids = dat.cards,
          from = player,
          toArea = Card.DrawPile,
          moveReason = fk.ReasonPut,
          skillName = skillName,
          moveVisible = false,
          drawPilePosition = putPosition,
        },
        owner = (dat.targets and #dat.targets > 0) and dat.targets[1].id or nil
      })
      table.removeOne(jingceCards, dat.cards[1])

      local toGain = dat.targets and dat.targets[1] or nil
      toGain = toGain and Fk:translate(toGain.general == "anjiang" and "seat#" .. tostring(toGain.seat) or toGain.general) or "#nobody"
      room:setCardMark(Fk:getCardById(dat.cards[1]), "@predict_to", toGain)
    end

    if #jingcePredict > 0 then
      local cards = table.map(jingcePredict, function(predict) return predict.move.ids[1] end)
      for _, id in ipairs(cards) do
        room:setCardMark(Fk:getCardById(id), "@predict_to", 0)
      end
      room:moveCards(table.unpack(table.map(jingcePredict, function(predict) return predict.move end)))
      room:setPlayerMark(
        player,
        "@[mou__jingce_cards]",
        table.map(jingcePredict, function(predict) return { card = predict.move.ids[1], owner = predict.owner } end)
      )
    end
  end,
})

mouJingce:addEffect(fk.AfterCardsMove, {
  is_delay_effect = true,
  can_trigger = function(self, event, target, player, data)
    local jingceCards = player:getMark("@[mou__jingce_cards]")
    if jingceCards == 0 then
      return false
    end

    jingceCards = table.map(jingceCards, function(predict) return predict.card end)
    return table.find(data, function(move)
      return table.find(move.moveInfo, function(info)
        return info.fromArea == Card.DrawPile and table.contains(jingceCards, info.cardId)
      end)
    end)
  end,
  on_use = function(self, event, target, player, data)
    ---@type string
    local skillName = mouJingce.name
    local room = player.room
    local jingceCards = player:getMark("@[mou__jingce_cards]")
    for _, move in ipairs(data) do
      for _, info in ipairs(move.moveInfo) do
        if info.fromArea == Card.DrawPile then
          local cards = table.map(jingceCards, function(predict) return predict.card end)
          local owners = table.map(jingceCards, function(predict) return predict.owner and room:getPlayerById(predict.owner) or nil end)
          local index = table.indexOf(cards, info.cardId)

          if index > -1 then
            local drawNum = 3 - #jingceCards + index
            table.remove(jingceCards, index)
            room:setPlayerMark(player, "@[mou__jingce_cards]", jingceCards)
            if owners[index] == move.to then
              player:drawCards(drawNum, skillName)
            end
          end
        end
      end
    end
  end,
})

return mouJingce
