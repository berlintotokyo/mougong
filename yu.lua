local extension = Package("mou_yu")
extension.extensionName = "mougong"

Fk:loadTranslationTable{
  ["mou_yu"] = "谋攻篇-虞包",
}

local mouxiahoushi = General(extension, "mou__xiahoushi", "shu", 3, 3, General.Female)
local mou__qiaoshi = fk.CreateTriggerSkill{
  name = "mou__qiaoshi",
  anim_type = "support",
  events = {fk.Damaged},
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill(self.name) and not target.dead and player:usedSkillTimes(self.name) == 0 and data.from ~= nil
  end,
  on_cost = function(self, event, target, player, data)
   local room = player.room
    local from = data.from
    if from then room:doIndicate(player.id, {from.id}) end 
    return room:askForSkillInvoke(from, self.name, nil, "#mou__qiaoshi-invoke::"..target.id)
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local from = data.from
    room:recover{
      who = target,
      num = data.damage,
      recoverBy = target,
      skillName = self.name
    }
    from:drawCards(2, self.name)
  end,
}
local mou__yanyu = fk.CreateActiveSkill{
  name = "mou__yanyu",
  anim_type = "drawcard",
  card_num = 1,
  target_num = 0,
  can_use = function(self, player)
    return player:usedSkillTimes(self.name) < 2 and not player:isKongcheng()
  end,
  card_filter = function(self, to_select, selected)
    return #selected == 0 and Fk:getCardById(to_select).trueName == "slash"
  end,
  on_use = function(self, room, effect)
    local player = room:getPlayerById(effect.from)
    room:moveCards({
      ids = effect.cards,
      from = effect.from,
      toArea = Card.DiscardPile,
      moveReason = fk.ReasonPutIntoDiscardPile,  --TODO: reason recast
    })
    player:drawCards(1, self.name)
  end,
}
local mou__yanyu_record = fk.CreateTriggerSkill{
  name = "#mou__yanyu_record",
  anim_type = "support",
  events = {fk.EventPhaseEnd},
  can_trigger = function(self, event, target, player, data)
    return target == player and player.phase == player.Play and player:usedSkillTimes("mou__yanyu", Player.HistoryPhase) > 0 and
      not table.every(player.room:getOtherPlayers(player), function(p) return p == player end)
  end,
  on_cost = function(self, event, target, player, data)
    local room = player.room
    local to = room:askForChoosePlayers(player, table.map(table.filter(room:getAlivePlayers(), function(p)
      return p ~= player end), function(p) return p.id end), 1, 1, "#mou__yanyu-draw", self.name, true)
    if #to > 0 then
      self.cost_data = room:getPlayerById(to[1])
      return true
    end
  end,
  on_use = function(self, event, target, player, data)
    local num = player:usedSkillTimes("mou__yanyu", Player.HistoryPhase)
    self.cost_data:drawCards(num*3, "mou__yanyu")
  end,
}
mou__yanyu:addRelatedSkill(mou__yanyu_record)
mouxiahoushi:addSkill(mou__qiaoshi)
mouxiahoushi:addSkill(mou__yanyu)
Fk:loadTranslationTable{
  ["mouxiahoushi"] = "谋夏侯氏",
  ["mou__qiaoshi"] = "樵拾",
  [":mou__qiaoshi"] = "每回合限一次，当你受到伤害后，伤害来源可以令你恢复等量伤害值点体力，若如此做，其摸两张牌。",
  ["mou__yanyu"] = "燕语",
  [":mou__yanyu"] = "①出牌阶段限两次，你可以重铸【杀】；②出牌阶段结束时，你可以令一名其他角色摸3X张牌(X为你本阶段发动的燕语①次数)。",
  ["#mou__qiaoshi-invoke"] = "樵拾：你可以令 %dest 恢复等量伤害值的体力，然后你摸两张牌。",
  ["#mou__yanyu_record"] = "燕语",
  ["#mou__yanyu-draw"] = "燕语：你可以令一名男性角色摸3X张牌",

  ["~mouxiahoushi"] = "愿有来世，不负前缘……",
  ["$mou__qiaoshi1"] = "樵前情窦开，君后寻迹来。",
  ["$mou__qiaoshi2"] = "樵心遇郎君，妾心涟漪生。",
  ["$mou__yanyu1"] = "伴君一生不寂寞。",
  ["$mou__yanyu2"] = "感君一回顾，思君朝与暮。",
}



local mouyuanshao = General(extension, "mou__yuanshao", "qun", 4)

local mouxueyi = fk.CreateTriggerSkill{
  name = "mou__xueyi$",
  anim_type = "drawcard",
  events = {fk.TargetSpecified},
  can_trigger = function(self, event, target, player, data)
   local room = player.room
   local to = room:getPlayerById(data.to)
   return target == player and player:hasSkill(self.name) and to.kingdom == "qun" and to ~= player
  end,
  on_use = function(self, event, target, player, data)
    player:drawCards(1, self.name)
  end,
}
local mouxueyi_Max = fk.CreateMaxCardsSkill{
  name = "#mou_xueyi__Max",
  correct_func = function(self, player)
    if player:hasSkill(self.name) then
      local hmax = 0
      for _, p in ipairs(Fk:currentRoom().alive_players) do
        if p ~= player and p.kingdom == "qun" then 
          hmax = hmax + 1
        end
      end
      return hmax *2
    else
      return 0
    end
  end,
}


local mouluanjiDraw = fk.CreateTriggerSkill{
  name = "#mou_luanji__Draw",
  anim_type = "offensive",
  events = {fk.CardUseFinished,fk.CardRespondFinished},
  can_trigger = function(self, event, target, player, data)
    if player:hasSkill("mouluanji") and data.card.name == "jink" then
      return data.responseToEvent and data.responseToEvent.from == player.id and data.responseToEvent.card.name =="archery_attack"
    end 
  end,
  on_cost = function() return true end,
  on_use = function(self, event, target, player, data)
    player:drawCards(1, self.name)
  end,
}
local mouluanji = fk.CreateViewAsSkill{
  name = "mouluanji",
  anim_type = "offensive",
  pattern = "archery_attack",
  enabled_at_play = function(self, player)
        return player:usedSkillTimes(self.name) == 0
  end,
  card_filter = function(self, to_select, selected)
    if #selected == 1 then 
      return Fk:currentRoom():getCardArea(to_select) ~= Player.Equip 
    elseif #selected == 2 then
      return false
    end

    return Fk:currentRoom():getCardArea(to_select) ~= Player.Equip
  end,
  view_as = function(self, cards)
    if #cards ~= 2 then
      return nil
    end

    local c = Fk:cloneCard("archery_attack")
    c:addSubcards(cards)
    return c
  end,
}

mouluanji:addRelatedSkill(mouluanjiDraw)
mouyuanshao:addSkill(mouluanji)
mouyuanshao:addSkill(mouxueyi)

Fk:loadTranslationTable{
  ["mou__yuanshao"] = "谋袁绍",
  ["mouluanji"] = "乱击",
  ["#mou_luanji__Draw"] = "乱击",
  [":mouluanji"] = "①出牌阶段限一次，你可以将两张手牌当做万箭齐发使用。；"..
  "②当你使用的万箭齐发被【闪】响应时，你摸一张牌。<br/>",
  ["mou__xueyi"] = "血裔",
  ["#mou_xueyi__Max"] = "血裔",
  [":mou__xueyi"] = "主公技，锁定技，①你的手牌上限+2X(X为场上其他群势力角色数)。；"..
  "②当你使用牌指定其他群势力角色时，你摸一张牌。<br/>",
}

=======
local mou__zhaxiang_trigger = fk.CreateTriggerSkill{
  name = "#mou__zhaxiang_trigger",
  mute = true,
  frequency = Skill.Compulsory,
  events = {fk.TargetSpecified},
  can_trigger = function(self, event, target, player, data)
    return target == player and player.phase == Player.Play and player:hasSkill("mou__zhaxiang") and data.card.type ~=Card.TypeEquip and player:getMark("mou__zhaxiang-phase") <= player:getLostHp()
  end,
  on_use = function(self, event, target, player, data)
    data.disresponsive = true
  end,
  
  refresh_events = {fk.CardUsing},
  can_refresh = function(self, event, target, player, data)
    return target == player and player:hasSkill("mou__zhaxiang", true) and player.phase == Player.Play
  end,
  on_refresh = function(self, event, target, player, data)
    player.room:addPlayerMark(player, "mou__zhaxiang-phase", 1)
  end,
}
local mou__zhaxiang_targetmod = fk.CreateTargetModSkill{
  name = "#mou__zhaxiang_targetmod",
  residue_func = function(self, player, skill, scope, card)
    if card and player:hasSkill("mou__zhaxiang") and player.phase == Player.Play and player:getMark("mou__zhaxiang-phase") < player:getLostHp() then
      return 999
    end
    return 0
  end,
  distance_limit_func =  function(self, player, skill, card)
    if card and player:hasSkill("mou__zhaxiang") and player:getMark("mou__zhaxiang-phase") < player:getLostHp() and player.phase == Player.Play then
      return 999
    end
  end,
}
mou__zhaxiang:addRelatedSkill(mou__zhaxiang_targetmod)
mou__zhaxiang:addRelatedSkill(mou__zhaxiang_trigger)
mouhuanggai:addSkill(mou__zhaxiang)
Fk:loadTranslationTable{
  ["mou__huanggai"] = "谋黄盖",
  ["mou__kurou"] = "苦肉",
  ["#mou__kurou_hujia"] = "苦肉",
  [":mou__kurou"] = "①出牌阶段开始时，你可以将一张手牌交给一名其他角色，若如此做，你失去一点体力，若你交出的牌为【桃】或【酒】则改为两点。;②，当你失去一点体力值时，你获得两点护甲。",
  ["mou__zhaxiang"] = "诈降",
  [":mou__zhaxiang"] = "锁定技，①摸牌阶段，你的摸牌基数+X；②出牌阶段，你使用的前X张牌无距离和次数限制且无法响应。(X为你已损失的体力值)。",
  ["#mou__kurou-give"] = "苦肉：你可以将一张手牌交给一名其他角色，若如此做，你失去一点体力，若你交出的牌为【桃】或【酒】则改为两点",

  ["$mou__kurou1"] = "既不能破，不如依张子布之言，投降便罢！",
  ["$mou__kurou2"] = "周瑜小儿！破曹不得，便欺吾三世老臣乎？",
  ["$mou__zhaxiang1"] = "江东六郡之卒，怎敌丞相百万雄师！	",
  ["$mou__zhaxiang2"] = "闻丞相虚心纳士，盖愿率众归降！",
  ["~mou__huanggai"] = "哈哈哈哈，公瑾计成，老夫死也无憾了……",
}
>>>>>>> 4c7d113e522a311604130142cc42b6eae0c28b5d
local moucaoren = General(extension, "mou__caoren", "wei", 4)
moucaoren.shield = 1

local moujushouDraw = fk.CreateTriggerSkill{
  name = "#mou__jushou_draw",
  mute = true,
  events = { fk.TurnedOver },
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill(self.name) and player.faceup
  end,
  on_cost = function() return true end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    room:broadcastSkillInvoke("mou__jushou", 3)
    room:notifySkillInvoked(player, "mou__jushou", "drawcard")
    player:drawCards(player.shield, self.name)
  end,
}
local moujushouShibei = fk.CreateTriggerSkill{
  name = "#mou__jushou_shibei",
  mute = true,
  events = { fk.Damaged },
  can_trigger = function(self, event, target, player, data)
    if not (target == player and player:hasSkill(self.name)) then
      return
    end
    return not player.faceup
  end,
  on_cost = function(self, event, target, player, data)
    local room = player.room
    local choices = { "turnover", "add1shield", "Cancel" }
    if player.shield >= 5 then table.removeOne(choices, "add1shield") end
    local choice = room:askForChoice(player, choices, self.name)
    if choice ~= "Cancel" then
      self.cost_data = choice
      return true
    end
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    room:broadcastSkillInvoke("mou__jushou", 2)
    room:notifySkillInvoked(player, "mou__jushou", "masochism")
    if self.cost_data == "turnover" then
      player:turnOver()
    else
      room:changeShield(player, 1)
    end
  end,
}
local moujushou = fk.CreateActiveSkill{
  name = "mou__jushou",
  mute = true,
  can_use = function(self, player)
    return player:usedSkillTimes(self.name) == 0 and player.faceup
  end,
  target_num = 0,
  card_num = 0,
  card_filter = function() return false end,
  on_use = function(self, room, effect)
    local from = room:getPlayerById(effect.from)
    room:broadcastSkillInvoke("mou__jushou", 1)
    room:notifySkillInvoked(from, "mou__jushou", "defensive")
    from:turnOver()
    local s = from.shield
    if s < 5 then
      local cards = room:askForDiscard(from, 1, math.min(2, 5 - s), true,
        self.name, true, nil, "#mou__jushou-discard")
      if #cards > 0 then
        room:changeShield(from, #cards)
      end
    end
  end,
}
moujushou:addRelatedSkill(moujushouDraw)
moujushou:addRelatedSkill(moujushouShibei)
moucaoren:addSkill(moujushou)
local moujiewei = fk.CreateActiveSkill{
  name = "mou__jiewei",
  can_use = function(self, player)
    return player:usedSkillTimes(self.name) == 0 and player.shield > 0
  end,
  target_num = 1,
  card_num = 0,
  card_filter = function() return false end,
  target_filter = function(self, to_select, selected)
    return #selected == 0 and to_select ~= Self.id and
      not Fk:currentRoom():getPlayerById(to_select):isKongcheng()
  end,
  on_use = function(self, room, effect)
    local player = room:getPlayerById(effect.from)
    room:changeShield(player, -1)
    local target = room:getPlayerById(effect.tos[1])

    local cids = target.player_cards[Player.Hand]
    room:fillAG(player, cids)

    local id = room:askForAG(player, cids, false, self.name)
    room:closeAG(player)

    if not id then return false end
    room:obtainCard(player, id, false)
  end,
}
moucaoren:addSkill(moujiewei)
Fk:loadTranslationTable{
  ["mou__caoren"] = "谋曹仁",
  ["mou__jushou"] = "据守",
  ["#mou__jushou_shibei"] = "据守",
  ["#mou__jushou_draw"] = "据守",
  [":mou__jushou"] = "①出牌阶段限一次，若你的武将牌正面朝上，你可以翻面，" ..
    "然后你弃置至多两张牌并获得等量的“护甲”。<br/>" ..
    "②当你受到伤害后，若你的武将牌背面朝上，你可以选择一项：" ..
    "1.翻面；2.获得1点“护甲”。<br/>" ..
    "③当你的武将牌从背面翻至正面时，你摸等同于你“护甲”值的牌。",
  ["#mou__jushou-discard"] = "据守：你现在可以弃至多两张牌并获得等量护甲",
  ["turnover"] = "翻面",
  ["add1shield"] = "获得1点护甲",
  ["mou__jiewei"] = "解围",
  [":mou__jiewei"] = "出牌阶段限一次，你可以失去1点“护甲”并选择一名其他" ..
    "角色，你观看其手牌并获得其中一张。",
  ["$mou__jushou1"] = "白马沉河共歃誓，怒涛没城亦不悔！",
  ["$mou__jushou2"] = "山水速疾来去易，襄樊镇固永难开！",
  ["$mou__jushou3"] = "汉水溢流断归路，守城之志穷且坚！",
  ["$mou__jiewei1"] = "同袍之谊，断不可弃之！",
  ["$mou__jiewei2"] = "贼虽势盛，若吾出马，亦可解之。",
  ["~mou__caoren"] = "吾身可殉，然襄樊之地万不可落于吴蜀之手……",
}

local mouhuangzhong = General(extension, "mou__huangzhong", "shu", 4)
local mouliegongFilter = fk.CreateFilterSkill{
  name = "#mou__liegong_filter",
  card_filter = function(self, card, player)
    return card.trueName == "slash" and
      card.name ~= "slash" and
      not player:getEquipment(Card.SubtypeWeapon) and
      player:hasSkill(self.name)
  end,
  view_as = function(self, card, player)
    local c = Fk:cloneCard("slash", card.suit, card.number)
    c.skillName = "mou__liegong"
    return c
  end,
}
local mouliegongProhibit = fk.CreateProhibitSkill{
  name = "#mou__liegong_prohibit",
  is_prohibited = function() return false end,
  prohibit_use = function(self, player, card)
    -- FIXME: 确保是因为【杀】而出闪，并且指明好事件id
    if Fk.currentResponsePattern ~= "jink" or card.name ~= "jink" then
      return false
    end

    local suits = player:getMark("mou__liegong")
    if type(suits) == "string" and suits ~= "" then
      suits = suits:split("+")
      if table.contains(suits, card:getSuitString()) then
        return true
      end
    end
  end,
}
local mouliegong = fk.CreateTriggerSkill{
  name = "mou__liegong",
  anim_type = "offensive",
  events = {fk.TargetSpecified},
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill(self.name) and
      data.card.trueName == "slash" and
      #TargetGroup:getRealTargets(data.tos) == 1 and
      player:getMark("mouliegongRecord") ~= 0
  end,
  on_use = function(self, event, target, player, data)
    local room = player.room
    local logic = room.logic
    local cardUseEvent = logic:getCurrentEvent().parent
    cardUseEvent.liegong_used = true

    -- 让他不能出闪
    local target = room:getPlayerById(data.to)
    local suits = player:getMark("mouliegongRecord")
    room:setPlayerMark(target, self.name, suits)

    -- 展示牌堆顶的牌，计算加伤数量
    suits = suits:split("+")
    local cards = room:getNCards(#suits - 1)
    room:moveCardTo(cards, Card.DiscardPile) -- FIXME
    data.additionalDamage = (data.additionalDamage or 0) +
    #table.filter(cards, function(id)
      local c = Fk:getCardById(id)
      return table.contains(suits, c:getSuitString())
    end)
  end,

  refresh_events = {fk.TargetConfirmed, fk.CardUsing, fk.CardUseFinished},
  can_refresh = function(self, event, target, player, data)
    if not (target == player and player:hasSkill(self.name)) then return end
    local room = player.room
    if event == fk.CardUseFinished then
      return room.logic:getCurrentEvent().liegong_used
    else
      return true
    end
  end,
  on_refresh = function(self, event, target, player, data)
    local room = player.room
    if event == fk.CardUseFinished then
      room:setPlayerMark(player, "mouliegongRecord", 0)
      room:setPlayerMark(player, "@mouliegongRecord", 0)
      for _, p in ipairs(room:getAlivePlayers()) do
        room:setPlayerMark(p, "mou__liegong", 0)
      end
    else
      local suit = data.card:getSuitString()
      if table.contains({ "spade", "heart", "club", "diamond" }, suit) then
        local m = player:getMark("mouliegongRecord")
        if m == 0 then
          m = suit
        elseif type(m) == "string" then
          local suits = m:split("+")
          table.insertIfNeed(suits, suit)
          m = table.concat(suits, "+")
        end
        room:setPlayerMark(player, "mouliegongRecord", m)
        local card_suits_table = {
          spade = "♠",
          club = "♣",
          heart = "♥",
          diamond = "♦",
        }
        room:setPlayerMark(player, "@mouliegongRecord", table.concat(
          table.map(m:split("+"), function(s) return card_suits_table[s] end)
          , ""))
      end
    end
  end,
}
mouliegong:addRelatedSkill(mouliegongFilter)
mouliegong:addRelatedSkill(mouliegongProhibit)
mouhuangzhong:addSkill(mouliegong)
Fk:loadTranslationTable{
  ["mou__huangzhong"] = "谋黄忠",
  ["~mou__huangzhong"] = "弦断弓藏，将老孤亡…",
  ["mou__liegong"] = "烈弓",
  [":mou__liegong"] = "若你未装备武器，你的【杀】只能当作普通【杀】使用或打出。"
   .. "你使用牌时或成为其他角色使用牌的目标后，若此牌的花色未被“烈弓”记录，"
   .. "则记录此种花色。当你使用【杀】指定唯一目标后，你可以展示牌堆顶的X张牌"
   .. "（X为你记录的花色数-1，且至少为0），然后每有一张牌花色与“烈弓”记录的"
   .. "花色相同，你令此【杀】伤害+1，且其不能使用“烈弓”记录花色的牌响应此"
   .. "【杀】。若如此做，此【杀】结算结束后，清除“烈弓”记录的花色。",
  ["$mou__liegong1"] = "矢贯坚石，劲冠三军！",
  ["$mou__liegong2"] = "吾虽年迈，箭矢犹锋！",
  ["@mouliegongRecord"] = "烈弓",
  ["#mou__liegong_filter"] = "烈弓",
}

return extension
