-- ScammingVice | offline story mode
local build = "6035bc846f71"
local Prompt = require("prompt_helpers")
local World = require("world_helpers")
local Director = require("npc_director")
local List = require("list_menu_helpers")
local call = vise.native.call
-- Fictional collectibles. Only masked strings exist. Never reorder issued IDs.
local levels={
    {"Bronze",100,250,500,1000,60},
    {"Silver",125,250,500,1000,70},
    {"Gold",175,250,500,1000,80},
    {"Platinum",175,400,1000,2000,75},
    {"Premium",250,500,1500,3500,65},
}
local profiles={}
local function group(tier,entries)
    for _,a in ipairs(entries) do
        table.insert(profiles,{tier=tier,name=a[1],cost=a[2],amount=a[3],
            routing="*******"..a[4],checking="********"..a[5]})
    end
end
group(1,{
    {"Juno Pike",100,500,"42","0613"},{"Reed Bay",125,630,"81","1472"},
    {"Talia Quill",150,715,"36","2238"},{"Milo Finch",175,850,"09","9057"},
    {"Bree Moss",200,880,"57","3649"},{"Kian Cove",225,935,"20","0586"},
    {"Nell Arlo",250,1000,"63","7715"},
})
group(2,{
    {"Zara Wren",125,500,"73","2740"},{"Cole Harbor",145,575,"28","9126"},
    {"Vera Sloan",165,680,"96","4071"},{"Dex Rowan",185,725,"31","5428"},
    {"Iris Vale",205,825,"54","0295"},{"Jace Bloom",230,960,"16","6139"},
    {"Ruby Shore",250,1000,"88","8852"},
})
group(3,{
    {"Drew Marlow",175,500,"65","3461"},{"Nia Ember",185,615,"24","7503"},
    {"Ezra Cruz",195,695,"77","1859"},{"Lena Birch",210,770,"12","6032"},
    {"Knox Lark",225,845,"90","4987"},{"Jade Sterling",240,925,"33","9501"},
    {"Remy Cross",250,1000,"06","5421"},
})
group(4,{
    {"Skye Wilder",175,1000,"85","3197"},{"Beau Ridge",210,1175,"11","6804"},
    {"Lyra Holt",245,1300,"27","2714"},{"Cato Rivers",280,1525,"47","8359"},
    {"Mira Stone",320,1690,"69","4035"},{"Troy Indigo",365,1850,"94","7201"},
    {"Esme North",400,2000,"02","1547"},
})
group(5,{
    {"Nova Winter",250,1500,"58","9910"},{"Zane Atlas",285,1800,"35","0254"},
    {"Kaia Lake",325,2100,"19","4320"},{"Rory West",370,2475,"70","5876"},
    {"Alma Sage",420,2825,"44","1906"},{"Leon Ash",460,3175,"98","3605"},
    {"Demi Sol",500,3500,"21","8643"},
})
local function log(s) vise.log("[ScammingVice "..build.."] "..s) end
local function native(...)
    local ok,a,b,c = pcall(call,...)
    if ok then return a,b,c end
end

-- Values apply on rebuild. Launch price applies to a new market only.
local cfg={
    initial=120000, interval=60, maxSupply=21000000, minimum=1, -- atomic units
    buyFee=0.01, sellFee=0.015, legacy70=true, offline=true,
    volatility={{0.005,0.01},{0.01,0.05},{0.05,0.15},{0.10,0.30}},
    bullDays={3,24}, bearDays={2,18}, eventChanceDaily=0.14,
    candles=24, history=32, news=12, notifications=true, changeAlert=0.05,
    debug=false, -- enable VISE menu actions in a test profile
    -- Atomic-unit limits by trusted local mod name. Empty denies external writes.
    partners={},
    events={
        {"Whales accumulate BKC",5,15,15},
        {"Institutions adopt BKC",10,25,8},
        {"Public adoption climbs",5,20,14},
        {"BKC supply squeeze",10,30,7},
        {"Exchange breach reported",-30,-10,8},
        {"New trading restrictions",-20,-5,12},
        {"Whales liquidate BKC",-20,-5,15},
        {"Panic selling hits BKC",-40,-15,5}
    }
}

local UNIT=100000000
local clamp,floor,round=math.clamp,math.floor,math.round
assert(cfg.interval>=60 and cfg.interval%60==0 and 86400%cfg.interval==0)
assert(cfg.candles>=12 and cfg.candles<=32 and cfg.history<=40 and cfg.news<=16)
assert(cfg.maxSupply>0 and cfg.maxSupply<=21000000 and cfg.minimum>=1)
assert(cfg.buyFee>=0 and cfg.buyFee<1 and cfg.sellFee>=0 and cfg.sellFee<1)
local labels={"1m","5m","15m","1h","4h","Day","Week","Month","All"}
local periods={60,300,900,3600,14400,86400,604800}
local function month(t)
    -- Gregorian UTC month index from Unix days.
    local z=floor(t/86400)+719468
    local era=floor(z/146097)
    local d=z-era*146097
    local y=floor((d-floor(d/1460)+floor(d/36524)-floor(d/146096))/365)
    return (era*400+y)*12+floor((5*(d-365*y-floor(y/4)+floor(y/100))+2)/153)
end
local function random(m)
    m.seed=m.seed*16807%2147483647
    return m.seed/2147483647
end
local function headline(m,text)
    table.insert(m.news,1,m.time..":"..text)
    if #m.news>cfg.news then table.remove(m.news) end
end
local function event(m,i)
    local e=cfg.events[i]
    local impact=e[2]+random(m)*(e[3]-e[2])
    m.remaining=math.log(1+impact/100)
    m.duration=math.max(1,round((180+random(m)*1260)*60/cfg.interval))
    m.event=i
    headline(m,e[1].." ("..string.format("%+.1f",impact).."%)")
end
local function record(m,old,volume)
    local time=m.time
    for i=1,9 do
        local id=if i==9 then 0 elseif i==8 then month(time) else floor((time+(i==7 and 259200 or 0))/periods[i])
        local bars=m.bars[i]
        local b=bars[#bars]
        if not b or b[1]~=id then
            b={id,old,old,old,old,0}
            table.insert(bars,b)
            if #bars>cfg.candles then table.remove(bars,1) end
        end
        b[3]=math.max(b[3],m.price)
        b[4]=math.min(b[4],m.price)
        b[5]=m.price
        b[6]+=volume
    end
    local n=86400/cfg.interval+1
    local k=m.steps%n+1
    m.day[k]=m.price
    m.vol[k]=volume
end
local function launch(t)
    local p=round(cfg.initial*100)
    local m={offset=0,price=p,high=p,low=p,time=t,seed=t%2147483646+1,steps=0,regime="Sideways",
        untilTime=t+86400,pressure=0,sigma=0.025,target=0.025,volUntil=t+3600,
        support=p*.98,resist=p*1.02,remaining=0,duration=0,event=0,
        supply=math.min(cfg.maxSupply,19700000),alert=p,news={},bars={},day={},vol={}}
    for i=1,9 do m.bars[i]={} end
    headline(m,"Buck Coin opens for trading")
    record(m,p,0)
    return m
end
local function advance(m)
    local dt=cfg.interval/86400
    m.time+=cfg.interval
    m.steps+=1
    if m.time>=m.untilTime then
        local r=random(m)
        local regime=if m.regime=="Crash" then "Recovery" elseif m.regime=="Rally" then "Correction"
            elseif r<.32 then "Bull" elseif r<.59 then "Bear" elseif r<.86 then "Sideways"
            elseif r<.93 then "Correction" elseif r<.965 then "Crash" else "Rally"
        local span=if regime=="Bull" then cfg.bullDays elseif regime=="Bear" then cfg.bearDays
            elseif regime=="Crash" or regime=="Rally" then {.2,1.2} else {1,5}
        m.regime=regime
        m.untilTime=m.time+round(86400*(span[1]+random(m)*(span[2]-span[1])))
        headline(m,regime.." market begins")
    end
    if m.time>=m.volUntil then
        local r=random(m)
        local idx=if m.regime=="Crash" or m.regime=="Rally" then 4 elseif r<.22 then 1 elseif r<.91 then 2 elseif r<.99 then 3 else 4
        local range=cfg.volatility[idx]
        m.target=range[1]+random(m)*(range[2]-range[1])
        m.volUntil=m.time+round(3600*(1+random(m)*15))
    end
    if m.duration==0 and random(m)<1-(1-cfg.eventChanceDaily)^dt then
        local total=0
        for _,e in ipairs(cfg.events) do total+=e[4] end
        local draw=total*random(m)
        for i,e in ipairs(cfg.events) do
            draw-=e[4]
            if draw<0 then event(m,i) break end
        end
    end
    local drift=({Bull=.012,Bear=-.012,Sideways=0,Correction=-.035,Crash=-.24,Rally=.21,Recovery=.045})[m.regime]
    local shock=0
    if m.duration>0 then
        shock=m.remaining/m.duration
        m.remaining-=shock
        m.duration-=1
    end
    local noise=(random(m)+random(m)+random(m)-1.5)*2
    m.sigma+=(m.target-m.sigma)*.035
    local old=m.price
    local edge=(old-m.support)/math.max(1,m.resist-m.support)
    m.pressure=clamp(.91*m.pressure+.09*noise,-1,1)
    local bias=if edge>.93 then -.12 elseif edge<.07 then .12 else 0
    if edge>1 or edge<0 then
        local sign=if edge>1 then 1 else -1
        local breakout=random(m)<.45
        m.pressure=sign*(breakout and .85 or -.85)
        if breakout then m.support=old*.984 m.resist=old*1.016 end
    end
    local move=clamp(drift*dt+shock+m.sigma*math.sqrt(dt)*(noise+.36*m.pressure+bias),-.009,.009)
    m.price=clamp(round(old*math.exp(move)),1,9999999999)
    m.support=math.min(m.price,m.support*.999+old*.00099)
    m.resist=math.max(m.price,m.resist*.999+old*.00101)
    m.high=math.max(m.high,m.price)
    m.low=math.min(m.low,m.price)
    if math.abs(m.price/m.alert-1)>=cfg.changeAlert then
        headline(m,if m.price==m.high then "BKC sets a record high" elseif m.price==m.low then "BKC sets a record low" elseif m.price>m.alert then "BKC price surges" else "BKC price drops")
        m.alert=m.price
    end
    m.supply=math.min(cfg.maxSupply,m.supply+450*dt)
    record(m,old,round((6+random(m)*24)*(1+math.abs(move)*400)*cfg.interval/60))
end
local function daily(m)
    local hi,lo,total=m.price,m.price,0
    for i,p in ipairs(m.day) do
        hi=math.max(hi,p) lo=math.min(lo,p) if i~=(m.steps+1)%(86400/cfg.interval+1)+1 then total+=m.vol[i] end
    end
    local start=m.day[(m.steps+1)%(86400/cfg.interval+1)+1] or m.day[1]
    return hi,lo,total,(m.price/start-1)*100
end

-- Atomic VISE storage. Each payload is chunked below the VM string limit.
local function checksum(s)
    local h=17
    for i=1,#s do h=(h*131+string.byte(s,i))%2147483647 end
    return h
end
local function encode(s)
    local parts={tostring(checksum(s))}
    for i=1,#s,7000 do table.insert(parts,string.sub(s,i,i+6999)) end
    return parts
end
local function decode(parts)
    assert(type(parts)=="table","Bad storage record")
    local s=table.concat(parts,"",2)
    assert(tostring(checksum(s))==parts[1],"BKC checksum mismatch")
    return s
end
local function store(k,s)
    local ok,saved=pcall(vise.storage.set,k,encode(s))
    if not ok or saved==false then return false end
    local good,value=pcall(decode,vise.storage.get(k))
    return good and value==s
end
local function numbers(s)
    local out={}
    if s~="" then
        for i,v in ipairs(string.split(s,",")) do out[i]=assert(tonumber(v)) end
    end
    return out
end
local fields=string.split("price high low time seed steps regime untilTime pressure sigma target volUntil support resist remaining duration event supply alert offset"," ")
local function dump(m)
    local head={}
    for i,k in ipairs(fields) do head[i]=if k=="regime" then m[k] else string.format("%.17g",m[k]) end
    local rows={table.concat(head,","),table.concat(m.news,";"),table.concat(m.day,","),table.concat(m.vol,",")}
    for _,bars in ipairs(m.bars) do
        local list={}
        for j,b in ipairs(bars) do list[j]=table.concat(b,",") end
        table.insert(rows,table.concat(list,";"))
    end
    return table.concat(rows,"|")
end
local function restore(s)
    local rows=string.split(s,"|")
    local m={news=string.split(rows[2],";"),day=numbers(rows[3]),vol=numbers(rows[4]),bars={}}
    for i,v in ipairs(string.split(rows[1],",")) do m[fields[i]]=tonumber(v) or v end
    assert(m.price>0 and #m.day==#m.vol and #rows==13)
    for i=1,9 do
        m.bars[i]={}
        for j,b in ipairs(string.split(rows[i+4],";")) do m.bars[i][j]=numbers(b) end
    end
    return m
end
local function now() return floor(vise.time.now()) end
local savedMarket=vise.storage.get("market2")
local market=if savedMarket then restore(decode(savedMarket)) else launch(now())
market.offset=market.offset or 0
local function saveMarket()
    local s=dump(market)
    assert(#s<44000 and store("market2",s),"BKC market save refused")
end
if not cfg.offline then market.time=now()+market.offset end
local catching=false
-- VISE queues accepted tips. Retry only refused submissions, never accepted IDs.
local tips={pending={}}
function tips.flush()
    local entry=tips.pending[1]
    if not entry then return end
    local gui=vise and vise.gameui
    if gui and gui.notice then
        local ok,id=pcall(gui.notice,"tip","",entry.text,nil,4)
        if ok and id then table.remove(tips.pending,1) return end
    end
    entry.tries+=1
    if entry.tries>=8 then
        table.remove(tips.pending,1)
        log("Tip unavailable after retries")
    end
end
local function notify(message,app)
    if not cfg.notifications or not message or message=="" then return end
    local text=(app=="ScammingVice" and "" or "BuckCoin: ")..tostring(message)
    local queue=tips.pending
    if #queue>=12 then table.remove(queue,1) end
    table.insert(queue,{text=text,tries=0})
    if #queue==1 then tips.flush() end
end
local function pump()
    local wall=now()+market.offset
    local old=market.news[1]
    local steps=clamp(floor((wall-market.time)/cfg.interval),0,120)
    for _=1,steps do advance(market) end
    catching=wall-market.time>=cfg.interval
    if steps>0 and not catching then
        saveMarket()
        if market.news[1]~=old then notify(string.split(market.news[1],":")[2]) end
        log("Market "..market.steps.." cents="..market.price)
    end
    return steps>0
end

local MICRO=1000000
local function fmt(n) return string.format("%.8f",n/UNIT) end
local function money(n) return string.format("$%.2f",n) end
local function parse(s,places)
    if type(s)~="string" or #s>17 then return end
    local a,b=string.match(s,"^(%d+)%.?(%d*)$")
    if not a or #b>places or string.sub(s,-1)=="." then return end
    local n=tonumber(a..b..string.rep("0",places-#b))
    if n and n>0 and n<=9007199254740991 then return n end
end
local function centsToUnits(dollars) return floor(dollars*UNIT*100/market.price) end
local function value(q) return q/UNIT*(market.price/100) end
local function pack(w)
    local rows={table.concat(w.bag,","),table.concat({w.basis,w.invested,w.realized,w.best,w.worst,w.total,w.change},","),table.concat(w.history,";"),w.intent}
    for name,receipt in pairs(w.receipts) do table.insert(rows,name..":"..receipt) end
    return table.concat(rows,"|")
end
-- One balance, 35 info counts, then 35 printed counts. Keep profile IDs stable.
local function expandBag(b)
    if #b==7 then
        local out=table.create(71,0)
        out[1]=b[1]
        for i=1,3 do
            local id=1+(i-1)*7
            out[id+1],out[id+36]=b[i+1],b[i+4]
        end
        return out
    end
    assert(#b==71,"Unknown BKC inventory")
    return b
end
local function unpackWallet(s)
    local p=string.split(s,"|")
    local a=numbers(p[2])
    local w={bag=expandBag(numbers(p[1])),basis=a[1],invested=a[2],realized=a[3],best=a[4],worst=a[5],total=a[6],change=a[7],
        history=p[3]=="" and {} or string.split(p[3],";"),intent=p[4],receipts={}}
    for i=5,#p do
        local k,v=string.match(p[i],"^([^:]+):(.+)$")
        w.receipts[k]=v
    end
    assert( #w.bag==71 and w.bag[1]>=0 and w.change>=0 and w.change<MICRO and w.intent~=nil)
    return w
end
local function newWallet()
    local legacy=vise.storage.get("bc_v1") or "0,0,0,0,0,0,0"
    assert(string.sub(legacy,1,1)~="!","Resolve legacy transfer before migration")
    local b=numbers(legacy)
    assert(#b==7)
    local usd=b[1]*100
    b[1]=centsToUnits(usd)
    return {bag=expandBag(b),basis=usd*MICRO,invested=usd*MICRO,realized=0,best=0,worst=0,total=0,
        change=round((usd-value(b[1]))*MICRO),history={},intent="",receipts={}}
end
local savedWallet=vise.storage.get("wallet2")
assert((savedWallet and savedMarket) or (not savedWallet and not savedMarket),"Incomplete BKC snapshot")
local wallet=savedWallet and unpackWallet(decode(savedWallet)) or newWallet()
local bag=wallet.bag
local locked=wallet.intent~=""
local function put(w)
    local s=pack(w)
    return #s<8000 and store("wallet2",s)
end
if not savedWallet then
    saveMarket()
    assert(put(wallet),"Initial BKC ledger refused")
end
local function copyWallet()
    local w=table.clone(wallet)
    w.bag=table.clone(bag)
    w.history=table.clone(wallet.history)
    w.receipts=table.clone(wallet.receipts)
    return w
end
local function walletCash(delta)
    return native("VISE::_ADD_CASH","u32,i64->i64",0x96F2DE61,delta)
end
-- Native payouts use a one-shot event ticket. Never replay a submitted credit.
local CashBridge={}
function CashBridge.request(value)
    CashBridge.reply=nil
    CashBridge.waiting=true
    local ok=pcall(vise.events.emit,"traplife.sv.cash.v2",value)
    CashBridge.waiting=false
    return ok and CashBridge.reply or nil
end
function CashBridge.start()
    if CashBridge.started or not vise.events then return end
    CashBridge.started=true
    local ok=pcall(vise.events.on,"traplife.sv.cash.reply.v2",function(value)
        if CashBridge.waiting then CashBridge.reply=value end
    end)
    local ticket=ok and CashBridge.request("ready")
    CashBridge.active=type(ticket)=="number" and ticket>0
    log(CashBridge.active and "Native cash bridge connected" or "Native cash unavailable, transactions disabled")
end
function CashBridge.poll()
    local tx=CashBridge.pending
    if not tx then return end
    local after
    if tx.bank then
        local t=vise.time.clock()
        if t<tx.probe then return end
        tx.probe=t+0.1
        after=native("VISE::_GET_BANK_BALANCE","u32->i64",0)
    else
        after=walletCash(0)
    end
    local status
    if after==tx.expected then
        if put(tx.snapshot) then
            wallet,bag,locked=tx.snapshot,tx.snapshot.bag,false
            status="Done"
        else status="Recovery required" end
    elseif tx.bank and after and after>=0 and after~=tx.before then
        status="BuckMe balance mismatch - review required"
    elseif vise.time.clock()-tx.start>=5 then
        -- The persisted intent keeps the card/check unavailable on reload.
        status=tx.bank and "BuckMe transfer needs review" or "Cash transfer needs review"
    else return end
    CashBridge.pending=nil
    log((tx.bank and "BuckMe settlement " or "Native cash settlement ")..status)
    if tx.bank then notify(status=="Done" and "BuckMe payment confirmed" or status,"ScammingVice") end
    if tx.finish then tx.finish(status,true) end
end
local function commit(w,kind,q,micro,bank,cashBefore)
    -- A rejection may consume a printed check but must never move money.
    if kind:match("^Rejected") and (cashBefore~=nil or bank~=0 or micro~=0 or q~=0 or w.bag[1]~=bag[1]) then
        return "Invalid rejection payment"
    end
    if locked or catching then return "Ledger busy" end
    if w.bag[1]<0 or w.bag[1]>floor(market.supply*UNIT) then return "Supply exceeded" end
    w.total+=1
    local entry=table.concat({w.total,now(),kind,q,micro,market.price,bank},",")
    table.insert(w.history,1,entry)
    if #w.history>cfg.history then table.remove(w.history) end
    CashBridge.start()
    local ticket=CashBridge.active and CashBridge.request("ready")
    if type(ticket)~="number" or ticket<1 then return "Native Cash unavailable" end
    local function submit(route,units)
        return CashBridge.request(string.format("%d:%s%.0f",ticket,route,math.abs(units)))
    end
    locked=true
    if cashBefore~=nil then
        local amount=micro/MICRO
        if amount%1~=0 or amount==0 or cashBefore<0 or cashBefore+amount<0 then
            locked=false return "Invalid cash transfer"
        end
        if amount>0 and cashBefore+amount>20000 then
            locked=false return "Make room in your wallet"
        end
        local intent=copyWallet()
        intent.intent=entry..","..cashBefore
        if not put(intent) then return "Storage locked" end
        if amount>0 then
            local ack=submit("P",amount)
            if ack=="refused" and walletCash(0)==cashBefore then
                locked=not put(wallet)
                return locked and "Recovery required" or "Cash payout declined"
            end
            if ack~="submitted" or walletCash(0)~=cashBefore+amount then
                CashBridge.pending={snapshot=w,expected=cashBefore+amount,start=vise.time.clock()}
                return "Pending"
            end
        else
            local after=submit("D",amount)
            if after~=cashBefore+amount or walletCash(0)~=after then
                if (after==-1 or after==cashBefore) and walletCash(0)==cashBefore then
                    locked=not put(wallet)
                    return locked and "Recovery required" or (amount<0 and "Cash purchase declined" or "Cash payout declined")
                end
                return "Cash transfer needs review"
            end
        end
    elseif bank~=0 then
        local balance=native("VISE::_GET_BANK_BALANCE","u32->i64",0)
        if not balance or balance<0 then locked=false return "BuckMe unavailable" end
        if bank<0 and balance < -bank then locked=false return "Insufficient BuckMe" end
        if bank>0 then
            local room=native("VISE::_BANK_ROOM","->i64")
            if not room or room<bank then locked=false return "BuckMe limit" end
        end
        local intent=copyWallet()
        intent.intent=entry..","..balance
        if not put(intent) then return "Storage locked" end
        local taken=submit(bank<0 and "B" or "C",bank)
        local current=native("VISE::_GET_BANK_BALANCE","u32->i64",0)
        if taken==0 and current==balance then locked=not put(wallet) return "BuckMe declined" end
        -- The bank can acknowledge a booking before publishing the balance.
        -- Only poll reads after a full acknowledgement. Never repeat a payment.
        if taken==math.abs(bank) and (current==balance or not current or current<0) then
            local t=vise.time.clock()
            CashBridge.pending={bank=true,before=balance,expected=balance+bank,snapshot=w,start=t,probe=t+0.1}
            log("Waiting for BuckMe settlement "..kind)
            return "Confirming BuckMe payment"
        end
        if taken~=math.abs(bank) or current~=balance+bank then
            log("BuckMe review "..kind.." acknowledged="..tostring(taken==math.abs(bank)).." expected balance="..tostring(current==balance+bank))
            return "Transfer needs review"
        end
    elseif submit(w.bag[1]<bag[1] and "S" or "L",w.bag[1]-bag[1])~="approved" then
        locked=false return "Ledger authorization failed"
    end
    if not put(w) then return "Recovery required" end
    wallet,bag,locked=w,w.bag,false
    return "Done"
end
local function dispose(w,q,proceeds,sale)
    local cost=if q==w.bag[1] then w.basis else round(w.basis*(q/w.bag[1]))
    w.basis-=cost
    w.bag[1]-=q
    if sale then
        local pnl=proceeds-cost
        w.realized+=pnl
        w.best=math.max(w.best,pnl)
        w.worst=math.min(w.worst,pnl)
    end
end
local function quote(side,s)
    if side~="USD" and side~="BKC" and side~="Sell" and side~="All" then return nil,"Unknown order" end
    local buy=side=="USD" or side=="BKC"
    local q=if side=="All" then bag[1] elseif side=="USD" then centsToUnits((parse(s,2) or 0)/100/(1+cfg.buyFee)) else parse(s,8)
    if not q or q<cfg.minimum or q%1~=0 then return nil,"Invalid quantity" end
    if not buy and q>bag[1] then return nil,"Not enough BKC" end
    if buy and q+bag[1]>floor(market.supply*UNIT) then return nil,"Supply exceeded" end
    local rate=if buy then 1+cfg.buyFee elseif cfg.legacy70 then .70 else 1-cfg.sellFee
    local gross=value(q)*MICRO
    if gross>4e15 then return nil,"Order too large" end
    local amount=if buy then math.ceil(gross*rate-1e-7) else floor(gross*rate+1e-7)
    if amount<1 then return nil,"Below settlement unit" end
    local net=wallet.change+(buy and -amount or amount)
    return {buy=buy,q=q,amount=amount,fee=math.abs(round(gross)-amount),bank=floor(net/MICRO),change=net%MICRO,
        price=market.price,id=wallet.total,expires=now()+30}
end
local function settle(order)
    if not order or order.id~=wallet.total or market.price~=order.price or now()>order.expires then return "Refresh quote" end
    local w=copyWallet()
    w.change=order.change
    if order.buy then
        w.bag[1]+=order.q
        w.basis+=order.amount
        w.invested+=order.amount
    else
        dispose(w,order.q,order.amount,true)
    end
    return commit(w,order.buy and "Buy" or "Sell",order.q,order.amount,order.bank)
end
local function portfolio()
    local worth=value(bag[1])
    local open=worth-wallet.basis/MICRO
    return {holdings=bag[1],worth=worth,average=bag[1]>0 and wallet.basis/MICRO/(bag[1]/UNIT) or 0,
        invested=wallet.invested/MICRO,realized=wallet.realized/MICRO,unrealized=open,
        returns=wallet.invested>0 and (wallet.realized+open*MICRO)/wallet.invested*100 or 0,
        best=wallet.best/MICRO,worst=wallet.worst/MICRO,total=wallet.total}
end
local function transfer(name,id,delta)
    if type(name)~="string" or #name>24 or not string.match(name,"^[%w_]+$") then return false end
    local limit=cfg.partners[name]
    if not limit or type(id)~="number" or id<1 or id%1~=0 or id>1e12 or type(delta)~="number"
        or delta==0 or delta%1~=0 or math.abs(delta)>limit then return false end
    local last=wallet.receipts[name]
    if last and id<=tonumber(string.split(last,",")[1]) then return false end
    local w=copyWallet()
    if delta<0 then
        if -delta>bag[1] then return false end
        dispose(w,-delta,0,false)
    else w.bag[1]+=delta end
    w.receipts[name]=id..","..delta
    local done=commit(w,name,delta,0,0)=="Done"
    if done then notify(name.." complete") end
    return done
end
local api={
    price=function() return market.price/100 end,balance=function() return bag[1] end,
    portfolio=portfolio,history=function() return table.clone(wallet.history) end,
    fromUSD=centsToUnits,toUSD=value,
    debit=function(n,id,q) return type(q)=="number" and q>0 and transfer(n,id,-q) end,
    deposit=function(n,id,q) return type(q)=="number" and q>0 and transfer(n,id,q) end,
    verify=function(n,id,delta) return wallet.receipts[n]==id..","..delta end,
}
local function sandboxTrade()
    local w=copyWallet()
    local q=quote("USD","100")
    if not q then return "No quote" end
    w.bag[1]+=q.q
    w.basis+=q.amount
    local net=floor(value(q.q)*MICRO*(cfg.legacy70 and .70 or 1-cfg.sellFee))
    dispose(w,q.q,net,true)
    assert(w.bag[1]==bag[1])
    return "Mock $100 buy + sale: "..money(net/MICRO)
end
local function inspector()
    local ui=vise.ui
    ui.window("ScammingVice | BKC Inspector",function()
        ui.text(fmt(bag[1]).." BKC  "..money(market.price/100).."  "..market.regime)
        ui.text("Ticks "..market.steps.."  Ledger "..(locked and "LOCKED" or "ready"))
        if ui.button("Test quote only") then
            local q=quote("BKC","0.00000001")
            notify(q and "Minimum quote OK" or "Quote unavailable")
        end
        if ui.button("Simulate buy + sale") then notify(sandboxTrade()) end
        if cfg.debug then
            for i,e in ipairs(cfg.events) do
                if ui.button(e[1]) then event(market,i) saveMarket() notify(e[1]) end
            end
            if ui.button("Advance 60 ticks") then
                for _=1,60 do advance(market) end
                market.offset=(market.offset or 0)+60*cfg.interval
                saveMarket()
            end
        end
    end)
end

local function countTier(tier,offset)
    local n=0
    for id=(tier-1)*7+1,tier*7 do n+=bag[id+offset] end
    return n
end

local function player()
    local h = native("PLAYER::PLAYER_PED_ID","->h")
    if not h then return end
    local x,y,z = native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    if z then return {x,y,z},h end
end
local function near(a,b,r)
    return a and b and (a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2<=r*r
end
local Gear={spot={-848.3824596123042,1066.8798029836955,3.3249948024749756,2.717338887853078},items={
    {name="Laptop",usedModel="0x34CA2F3EB5C5DE9C",life=50,usedLife=25,usedPrice=300,repair=150,price=500,newModel="0x5541C19936A3746B",key="@gear1"},
    {name="Printer",usedModel="0x5811BEEB26D9917A",life=25,usedLife=12,usedPrice=450,repair=225,price=750,newModel="0xDDEA923AA96FDB5E",key="@gear2"},
}}
local function desk(p)
    return Gear.ready(p) and Gear.items[2].pos or false
end
local STAFF_LIMIT=1000
-- GET_ENTITY_MODEL returns a hexadecimal u64 string. Keep all 64 bits.
local tellerRoles={
    ["1E38C64D9E055F67"]="Ink", B2C2123BB30B0687="Ink", -- shopelectronicshigh
    F514E96E9D8169AA="Ink", -- shopelectronicslow
    B51FDE13738C9B82="Staff", ["8844F05E3A7164C4"]="Staff", -- banktellerlow
    ["0D68D46CA7D2123C"]="Cash", ["535377DE8A249DB3"]="Cash", -- banktellermid
    ["3E75EEB143493024"]="Cash", ["D8FDA990E6DBF97A"]="Cash", -- banktellerhigh
}
local distressSignals={
    "PED::IS_PED_FLEEING","PED::IS_PED_RESPONDING_TO_THREAT",
    "PED::IS_PED_IN_MELEE_COMBAT","PED::IS_PED_SHOOTING","PED::IS_PED_RAGDOLL",
}
local function calmTeller(h,me)
    for _,signal in ipairs(distressSignals) do
        if native(signal,"h->b",h)~=false then return false end
    end
    return native("PED::IS_PED_IN_COMBAT","h,h->b",h,me)==false
end
Gear.blankPack=10
Gear.blankPrice=250
function Gear.blanks()
    return tonumber(wallet.receipts["@blanks"]) or 0
end
Gear.inkPrice=100
function Gear.ink()
    return tonumber(wallet.receipts["@ink"]) or 0
end
Gear.printsPerCartridge=10
function Gear.remaining()
    return math.max(0,Gear.ink()*Gear.printsPerCartridge-(tonumber(wallet.receipts["@inkUsed"]) or 0))
end
local function tellerAt(h,p,me)
    if not h or h==me or not p then return end
    local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    local role=type(model)=="string" and tellerRoles[model:upper():gsub("^0X","")]
    if not role or native("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false then return end
    local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    if not z then return end
    local distance=(x-p[1])^2+(y-p[2])^2+(z-p[3])^2
    if distance<=3.5^2 and calmTeller(h,me) then return role,h,distance end
end
local sellerSpot={-1309.8294901832553,740.3424697516168,4.831270217895508,5.07184505462646}
local marker={key="sv_check",label="Scammer Plug",color=0x59227C,rim=0xEACBFF}
Gear.marker={key="sv_printer",label="Equipment Plug",color=0x085D60,rim=0xB3FFF1,printer=true}
local sellerMap=require("game_ui").map
local function plugPixels(printer,skimmer)
    local pixels=buffer.create(64*64*4)
    local function rect(x,y,w,h,ink)
        for j=y,y+h-1 do
            for i=x,x+w-1 do buffer.writeu32(pixels,(j*64+i)*4,ink) end
        end
    end
    local paper,dark=0xFFFFFFFF,0xFF281323
    if skimmer then
        -- Card with a wide magnetic stripe and a chip.
        rect(6,15,52,35,paper)
        rect(6,22,52,8,dark)
        rect(13,35,12,9,dark)
        rect(32,39,18,4,dark)
    elseif printer then
        rect(17,4,30,14,paper)
        rect(6,21,52,22,paper)
        rect(45,25,7,5,dark)
        rect(13,34,38,10,dark)
        rect(18,38,28,21,paper)
        rect(22,43,20,4,dark)
        rect(22,50,15,4,dark)
    else
        rect(4,15,56,34,paper)
        -- Dollar sign, payee line and signature.
        rect(16,18,4,27,dark)
        rect(10,21,16,4,dark)
        rect(10,24,5,8,dark)
        rect(10,29,16,4,dark)
        rect(21,32,5,8,dark)
        rect(10,38,16,4,dark)
        rect(31,22,23,5,dark)
        rect(31,38,23,3,dark)
        for i=0,13 do rect(34+i,34-math.floor(i/2)+i%6,4,4,dark) end
    end
    return buffer.tostring(pixels)
end
local function updatePlug(marker,sellerSpot)
    local sellerLabel=marker.label
    local map=vise.gameui.map
    if not sellerSpot or not map or not map.sprite_add then return end
    if marker.id then
        local x,y,z=native("MAP::GET_BLIP_COORDS","i32->v3",marker.id)
        if z and near(sellerSpot,{x,y,z},2) then
            if not marker.verified then
                marker.verified=true
                log(sellerLabel.." marker verified at saved location")
            end
            return
        end
        if native("MAP::DOES_BLIP_EXIST","i32->b",marker.id)~=false then return end
        marker.id,marker.verified=nil,nil
    end
    if not marker.sprite then
        local id,err=map.sprite_add(marker.key,{rgba=plugPixels(marker.printer,marker.skimmer),width=64,height=64,shape="circle",fit="cover",ground=marker.color,rim=5,rim_color=marker.rim})
        if type(id)~="number" or id==0 then log(sellerLabel.." sprite unavailable "..tostring(err)) return end
        marker.sprite=id
    end
    if not marker.row and map.row_add then
        local row,why=map.row_add(marker.key.."_row",{label=sellerLabel})
        if type(row)=="number" and row~=0 then marker.row=row
        else log("Seller filter unavailable "..tostring(why)) end
    end
    if not marker.style then
        local id,err=map.style_add(marker.key.."_style",{parent=vise.joaat("blip_style_objective"),category=marker.row,sprite=marker.sprite,sprite_color=0xFFFFFF,size=0.82})
        if type(id)~="number" or id==0 then log(sellerLabel.." style unavailable "..tostring(err)) return end
        marker.style=id
    end
    local id,why=sellerMap.blip({x=sellerSpot[1],y=sellerSpot[2],z=sellerSpot[3]},{style=marker.style,text=sellerLabel})
    if id and id>0 then marker.id=id log(sellerLabel.." marker active "..id)
    else log("Seller label unavailable "..tostring(why)) end
end
local function removeMarker(marker)
    if marker.id then pcall(sellerMap.remove_blip,marker.id) end
    if marker.style then pcall(vise.gameui.map.style_remove,marker.style) end
    if marker.row then pcall(vise.gameui.map.row_remove,marker.row) end
    if marker.sprite then pcall(vise.gameui.map.sprite_remove,marker.sprite) end
end
local sellerModel="0x0ABF9989288B26DF"
local seller,cast,lastSellerTick
local function sellerCandidates(x,y,z,r)
    local found={}
    for _,h in ipairs(World.get_all_peds()) do
        if native("ENTITY::GET_ENTITY_MODEL","h->u64",h)==sellerModel then
            local a,b,c=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
            if c and near({x,y,z},{a,b,c},r) then table.insert(found,h) end
        end
    end
    return found
end
local function sellerTick(t)
    if not sellerSpot then return end
    if cast and cast:pending_count()>0 then
        local now=vise.time.clock()
        cast:tick(now-lastSellerTick)
        lastSellerTick=now
        return
    end
    if t%60~=1 then return end
    local p=player()
    if not p then return end
    if seller then
        if not vise.native.handle_valid(seller) then
            cast:untrack(seller)
            seller=nil
        elseif not near(p,sellerSpot,90) then
            cast:cleanup("delete")
            seller=nil
        end
        return
    end
    if not near(p,sellerSpot,65) or (cast and t%600~=1) then return end
    cast=cast or Director.Director.new()
    lastSellerTick=vise.time.clock()
    cast:spawn_async({
        model=sellerModel,x=sellerSpot[1],y=sellerSpot[2],z=sellerSpot[3],
        heading=sellerSpot[4],tag="seller",block_non_temp_events=true,
        search_radius=3,async_candidates=sellerCandidates,timeout_ms=8000,
    },function(h,err)
        if not h then log("Seller unavailable "..tostring(err)) return end
        seller=h
        native("TASK::TASK_STAND_STILL","h,i32->",h,-1)
        log("Seller ready")
    end)
end
local function sellerPrice(id,card)
    local item=profiles[id]
    if item.tier==3 then
        local previous=math.round(item.cost*(card and 189 or 250)/100)
        return math.round(previous*0.8)
    end
    return math.round(item.cost*(item.tier>=3 and 2.5 or 2))
end
function Gear.cardValue(amount)
    return math.round(amount*9/10)
end
local function context(person)
    local p,me=player()
    if not p then return end
    local vendor=Gear.vendor
    if vendor and (not person or person==vendor) and vise.native.handle_valid(vendor) then
        local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",vendor,true)
        if z and near(p,{x,y,z},3) and native("ENTITY::IS_ENTITY_DEAD","h->b",vendor)==false
            and calmTeller(vendor,me) then return "Equipment",vendor end
    end
    if seller and (not person or person==seller) and vise.native.handle_valid(seller) then
        local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",seller,true)
        if z and near(p,{x,y,z},3) and native("ENTITY::IS_ENTITY_DEAD","h->b",seller)==false
            and calmTeller(seller,me) then return "Dealer",seller end
    end
    if person then return tellerAt(person,p,me) end
    local laptop=Gear.laptop()
    if laptop then return "Laptop",laptop end
    local nearest=World.get_nearest_ped(p,3.5,me)
    if not nearest then return end
    local role,handle=tellerAt(nearest,p,me)
    if role then return role,handle end
    -- Only search the pool when a bystander is closer than the teller.
    local best=math.huge
    for _,h in ipairs(World.get_all_peds()) do
        local kind,candidate,distance=tellerAt(h,p,me)
        if kind and distance<best then role,handle,best=kind,candidate,distance end
    end
    return role,handle
end
function Gear.flash(kind,added)
    Gear[kind]={added=added,untilTime=vise.time.clock()+5}
end
Gear.wifiPrice={Equipment=100,Ink=75}
Gear.wifiLife=35
function Gear.wifi()
    return tonumber(wallet.receipts["@wifi"]) or 0
end
function Gear.payStore(w,kind,price,cashOnly)
    -- Choose a single funding source before committing. Never retry a debit as cash.
    if not cashOnly then
        local bank=native("VISE::_GET_BANK_BALANCE","u32->i64",0)
        if bank and bank>=price then return commit(w,kind,0,0,-price),"BuckMe" end
    end
    local balance=walletCash(0)
    if not balance or balance<0 then return "Cash unavailable" end
    if balance<price then return "Not enough cash" end
    return commit(w,kind,0,-price*MICRO,0,balance),"Cash"
end
function Gear.buyWifi(person)
    local role=person and context(person)
    local price=Gear.wifiPrice[role]
    if not price or (role=="Equipment" and person~=Gear.vendor) then return "Move closer to seller" end
    if Gear.wifi()>0 then return "Already owned" end
    local w=copyWallet()
    w.receipts["@wifi"]=tostring(Gear.wifiLife)
    return Gear.payStore(w,"Wifi1",price,role=="Equipment")
end
function Gear.supplyPrice(count,card)
    return count*(card and 200 or Gear.blankPrice)-(count==Gear.blankPack and 100 or 0)
end
function Gear.buyBlanks(person,count,card)
    if count~=1 and count~=Gear.blankPack then return "Invalid quantity" end
    local price=Gear.supplyPrice(count,card)
    if not person or context(person)~="Equipment" then return "Move closer to seller" end
    local balance=walletCash(0)
    if not balance or balance<0 then return "Cash unavailable" end
    if balance<price then return "Not enough cash" end
    local w=copyWallet()
    local key=card and "@blankCards" or "@blanks"
    w.receipts[key]=tostring((tonumber(w.receipts[key]) or 0)+count)
    local result=commit(w,(card and "CardStock" or "Blanks")..count,0,-price*MICRO,0,balance)
    if result=="Done" then Gear.flash(card and "blankCardFlash" or "blankFlash",true) end
    return result
end
function Gear.buyInk(person,count)
    if not person or context(person)~="Ink" then return "Move closer to the clerk" end
    if count~=1 and count~=5 then return "Invalid quantity" end
    local price=count*Gear.inkPrice
    local w=copyWallet()
    w.receipts["@ink"]=tostring(Gear.ink()+count)
    local result,payment=Gear.payStore(w,"Ink"..count,price)
    if result=="Done" then Gear.flash("inkFlash",true) end
    return result,payment
end
local function unavailable(id)
    return bag[id+1]>0 or bag[id+36]>0
end
local function infoPrice(id)
    return math.ceil(profiles[id].cost*UNIT*100/market.price)
end
local function drawChance()
    return math.random(1,100)
end
local guardModels={
    ["15F5FCD02A72293B"]=true, ["0F020235CF8C75C3"]=true, -- securityguard
    ["19C1DCF503E4D576"]="bank", ["7A0560E1931C1ECE"]="bank", -- securityguardbank
}
local function eligibleGuards(teller,action)
    local p,me=player()
    if not p then return end
    local interior=native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",teller or me)
    if not interior then log("Guard response unavailable: no interior data") return end
    local guards={}
    local mission=native("VISE::_IS_MISSION_ACTIVE","->b")
    local freeRoam=mission==false
    log("Security interior="..interior.." active mission="..tostring(mission))
    for _,h in ipairs(World.get_all_peds()) do
        if h==me or h==teller then continue end
        local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        local kind=type(model)=="string" and guardModels[model:upper():gsub("^0X","")]
        if not kind then continue end
        local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
        if not z or not near(p,{x,y,z},15) then continue end
        if native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",h)~=interior
            or native("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false then continue end
        -- Bank scripts own their guards even outside story missions.
        local owned=native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)
        if owned==false or (owned==true and kind=="bank" and action=="Cash" and freeRoam and interior>0) then
            table.insert(guards,h)
        end
    end
    return guards,me
end
-- Visual side effects only. No wallet writes or task resets.
local Motion={owned={},confirmed={},nextCheck=0}
function Motion.stop(ped)
    local c=Motion.owned[ped]
    if not c then return end
    Motion.owned[ped]=nil
    pcall(vise.anim.stop,ped,c.dict,c.name,4)
end
Motion.rate=0.8
function Motion.play(ped,dict,name,seconds,loop,rate,fullBody)
    rate=rate or Motion.rate
    -- Loops receive the time remaining on the action's wall clock.
    if not loop then seconds=seconds/rate end
    local api=vise.anim
    if not ped or not api or not api.play or not api.stop or seconds<0.2 then return false end
    Motion.stop(ped)
    local ok,result=pcall(api.play,ped,dict,name,{
        upper_body=not fullBody,secondary=not fullBody,rate=rate,loop=loop==true,duration_ms=floor(seconds*1000)})
    local status=ok and type(result)=="table" and result.status
    if status~="queued" and status~="playing" then return false end
    Motion.owned[ped]={dict=dict,name=name,probe=vise.time.clock()+0.4,finish=vise.time.clock()+seconds}
    return true
end
function Motion.cancel()
    local j=Motion.job
    Motion.job=nil
    if j then Motion.stop(j.me) Motion.stop(j.other) end
end
function Motion.clear()
    Motion.endPaper(nil,true)
    Motion.endCash(true)
    Motion.cancel()
    for dict in pairs(Motion.warm or {}) do pcall(vise.anim.release_dict,dict) end
    Motion.warm=nil
    for ped in pairs(Motion.owned) do Motion.stop(ped) end
end
function Motion.canAct(me)
    if not me or native("ENTITY::IS_ENTITY_DEAD","h->b",me)~=false then return false end
    for _,signal in ipairs(distressSignals) do
        if native(signal,"h->b",me)~=false then return false end
    end
    return true
end
-- Custom chairs can use clips outside the catalog. Check both legs once at
-- action start. A chair pose has forward knees, level thighs and feet below.
function Motion.chairPosture(me)
    if not vise.joaat or native("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",me,false)~=false then return false end
    local heading=native("ENTITY::GET_ENTITY_HEADING","h->f32",me)
    local speed=native("ENTITY::GET_ENTITY_SPEED","h->f32",me)
    if not heading or not speed or speed>0.25 then return false end
    local function joint(name)
        local idx=native("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME","h,u32->i32",me,vise.joaat(name))
        if not idx or idx<0 then return end
        return native("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE","h,i32->v3",me,idx)
    end
    for _,side in ipairs({"SKEL_L_","SKEL_R_"}) do
        local x,y,hip=joint(side.."Thigh")
        local u,v,knee=joint(side.."Calf")
        local _,_,ankle=joint(side.."Foot")
        if not hip or not knee or not ankle then return false end
        local forward=(v-y)*math.cos(heading)-(u-x)*math.sin(heading)
        if forward<0.18 or math.abs(hip-knee)>0.24 or knee-ankle<0.19 then return false end
    end
    return true
end
Motion.chairs={
    "sit@chair@attable@wait","sit@chair@attable@bored","sit@chair@atdesk@computer",
    "sit@chair@attable@laptop","sit@chair@laptop","sit@chair@attable@cellphone",
    "sit@officechair@atdesk@computer","sit@officechair@atdesk@laptop",
    "sit@officechair@atdesk@cellphone","sit@officechair@atdesk@feetup",
}
function Motion.seated(me,suffix)
    local probe=vise.anim and vise.anim.is_playing
    if not probe then return Motion.chairPosture(me) end
    for _,pose in ipairs(Motion.chairs) do
        local dict="ambient@scenarios@"..pose..suffix
        local ok,active=pcall(probe,me,dict,"base")
        if ok and active then return true,dict end
        if pose=="sit@chair@attable@wait" or pose=="sit@chair@attable@bored" then
            local root=dict:sub(1,-5).."idles@"
            for i=1,6 do
                local valid,playing=pcall(probe,me,root..(i<=3 and "idle_lo" or "idle_med"),"idle_"..string.char(96+i))
                if valid and playing then return true end
            end
        end
    end
    return Motion.chairPosture(me)
end
function Motion.pose(me,low,install)
    local male=native("PED::IS_PED_MALE","h->b",me)
    if male==nil then return end
    local suffix=(male and "@male_a" or "@female_a").."@average@base"
    local seated,current=Motion.seated(me,suffix)
    if seated then
        local laptop="ambient@scenarios@sit@chair@attable@laptop"..suffix
        if install or current==laptop then return end
        return laptop,false
    end
    if install or low then
        if not Motion.canAct(me) or native("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",me,false)~=false then return end
        return "ambient@scenarios@kneel@inspect"..(install and "" or "@ground")..suffix,true
    end
    return "ambient@scenarios@stand@counter@laptop"..suffix,false
end
function Motion.handle(at,placing,device)
    if not vise.anim or not at then return end
    local pos,me=player()
    if not pos or not Motion.canAct(me) then return end
    local dx,dy=at[1]-pos[1],at[2]-pos[2]
    local yaw=native("ENTITY::GET_ENTITY_HEADING","h->f32",me)
    if not yaw or dx*dx+dy*dy>2.25 or math.abs(at[3]-pos[3])>1.65
        or dy*math.cos(yaw)-dx*math.sin(yaw)<0 then return end
    Motion.cancel()
    if placing and device then
        local clip=Motion.pose(me,false,true)
        if clip and Motion.play(me,clip,"base",2.5,true,Motion.rate,true) then
            Motion.job={me=me,origin=pos,kneeling=true}
            log("Skimmer install motion "..clip)
        end
        return
    end
    local action=placing and "putdown" or "pickup"
    local anchor=at[3]<pos[3]-0.5 and "drill@ground" or "tablet@table"
    local dict="ambient@scenarios@carry@"..action.."@"..anchor.."@male_a@average@base"
    if Motion.play(me,dict,"base",1.8,false) then
        Motion.job={me=me,origin=pos}
        log("Equipment motion "..action.." "..anchor)
    end
end
function Motion.warmReach()
    if not vise.anim then return end
    if not Motion.warm and vise.anim.request_dict and vise.anim.release_dict then
        Motion.warm={}
        for _,dict in ipairs({0x8402ED7D,0xEC1487E9}) do
            local ok,owned=pcall(vise.anim.request_dict,dict)
            if ok and owned then Motion.warm[dict]=true end
        end
    end
end
function Motion.exchange(result,role,other,repair,payment,product)
    if result~="Done" or not vise.anim or not other then return end
    if role~="Equipment" and role~="Dealer" and role~="Ink" then return end
    if context(other)~=role then return end
    local pos,me=player()
    if not pos or not Motion.canAct(me) then return end
    if Motion.cash then
        if repair and Motion.cash.clerk==other and Motion.cash.vendorRole=="Ink" then
            Motion.cash.repair=true
        end
        return
    end
    Motion.cancel()
    Motion.warmReach()
    Motion.startCash({me=me,person=other,vendorRole=role,repair=repair,product=product,resale=payment=="Resale",handshake=role=="Ink" and payment=="BuckMe"})
end
function Motion.advance(t)
    local j=Motion.job
    if not j then return end
    local p,me=player()
    if me~=j.me or not p or not Motion.canAct(me) then Motion.cancel() return end
    if not j.other then
        if not Motion.owned[me] or not near(p,j.origin,j.kneeling and 0.6 or 1.5) then Motion.cancel() end
        return
    end
    if t>=j.finish or not vise.native.handle_valid(j.other) or context(j.other)~="Ink" then
        Motion.cancel()
    end
end
-- All teller motions belong to a specific check. Never initiate settlement here.
function Motion.pair(giver,receiver,duration,rate)
    if not Motion.play(giver,0xF2CAEFC3,0x196657FE,duration,false,rate)
        or not Motion.play(receiver,0x9A819D31,0x196657FE,duration,false,rate) then
        Motion.stop(giver)
        Motion.stop(receiver)
        return false
    end
    return true
end
function Motion.present(check)
    if not vise.anim then return end
    Motion.cancel()
    local _,me=player()
    if not Motion.canAct(me) then return end
    Motion.warmReach()
    check.me=me
    check.rate=check.action=="Staff" and Motion.rate or 1
    if Motion.pair(me,check.person,1.65,check.rate) then
        check.paperKind=check.action=="Staff" and "payday" or "printed"
        Motion.paperInHand(check,check.paperKind,me,me)
    end
end
function Motion.review(check,elapsed,duration)
    local phase=elapsed*(check.rate or 1)
    if check.paperKind then
        check.inspecting=phase>=1.65
        Motion.paperInHand(check,check.paperKind,check.me,phase<0.8 and check.me or check.person)
    end
    if not check.me or check.reviewed or phase<1.65 then return end
    check.reviewed=true
    Motion.stop(check.me)
    Motion.play(check.person,"ambient@scenarios@stand@clipboard@inventory@male_a@average@base",
        "base",duration-elapsed,true,check.rate)
end
function Motion.endReview(check)
    Motion.endPaper(check)
    if not check.me then return end
    Motion.stop(check.me)
    Motion.stop(check.person)
end
-- All props are visual only and use the existing handoff clips.
-- Only manipulate the exact object returned by our tracked request.
Motion.cashModel="0xE80FA4F45C021B76"
Motion.caseModel="0x3543CB69C67185D3" -- prop_am_ld_earbud_case_01a
Motion.laptopHandoff="0xB9E49208CCCFD772" -- prop_am_laptop_01b
Motion.receiptModel="0x558B4EDAC750E72B" -- prop_am_collect_lab_receipt_01a
Motion.products={
    cashStack={name="ATM cash",model="0x48500D6821AED6D1"}, -- prop_am_cs_cash_stack_01a
    card={name="Credit card",model="0xC8E4A7BB13D309F2"}, -- prop_am_ld_creditcard_andrewd_01a
    ink={name="Earbud case",model=Motion.caseModel},
    wifi={name="Earbud case",model=Motion.caseModel},
    printed={name="Printed check",model=Motion.receiptModel},
    payday={name="Payday check",model="0xE5C27859943BBBB2"},
    premade={name="Premade check",model=Motion.receiptModel},
    blank={name="Blank check",model=Motion.receiptModel},
    pack={name="Bulk supplies",model="0xA96A198DA252988F",carton=true}, -- prop_am_box_cardboard_01a
}
function Motion.supplyProp(count,card)
    if count>1 then return "pack" end
    return card and "card" or "blank"
end
function Motion.endPaper(job,unload)
    local prop=Motion.paper
    if not prop or (job and prop.job~=job) then return end
    prop.done=true
    if Motion.clearProp(prop,unload) then Motion.paper=nil end
end
function Motion.paperInHand(job,kind,me,holder)
    if not Gear.tracked then return end
    if not job.paperStarted and not Motion.paper then
        job.paperStarted=true
        local prop=table.clone(Motion.products[kind])
        prop.me,prop.source,prop.job=me,"teller",job
        Motion.paper=prop
        Motion.requestProp(prop,me)
    end
    local prop=Motion.paper
    if prop and prop.job==job and not prop.done and Motion.cashReady(prop) then
        if job.inspecting and not prop.inspectionGrip then
            prop.inspectionGrip=true
            if prop.handle and prop.holder==holder then Motion.pinProp(prop,holder) end
        end
        Motion.holdProp(prop,holder)
    end
end
function Motion.cashReady(j)
    if not j.request then return true end
    local state,h=native("VISE::_CREATE_RESULT","u32->i32,h",j.request)
    if state==1 then return false end
    native("VISE::_CREATE_RELEASE","u32->b",j.request)
    j.request=nil
    if state==2 and Gear.owns(j,h) then
        j.handle=h
        native("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",h,false,false,false)
    end
    return true
end
function Motion.clearProp(prop,unload)
    if not Motion.cashReady(prop) then
        if not unload then return false end
        native("VISE::_CREATE_RELEASE","u32->b",prop.request)
        prop.request=nil
    end
    if prop.handle and Gear.owns(prop,prop.handle) then
        native("ENTITY::DETACH_ENTITY","h,b,b->",prop.handle,false,false)
        Gear.drop(prop)
    end
    return true
end
function Motion.endCash(unload)
    local j=Motion.cash
    if not j then return end
    if not j.done then
        Motion.stop(j.me)
        Motion.stop(j.clerk)
        j.done=true
    end
    local cleared=Motion.clearProp(j,unload)
    if j.item and not Motion.clearProp(j.item,unload) then cleared=false end
    if not cleared then return end
    Motion.cash=nil
end
function Motion.pinProp(j,ped)
    if not j.handle or not Gear.owns(j,j.handle) then return end
    local bone=native("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME","h,u32->i32",ped,0xB35ABA83)
    if not bone or bone<0 then return end
    if j.holder then native("ENTITY::DETACH_ENTITY","h,b,b->",j.handle,false,false) end
    -- Change grip once when the teller switches from receiving to reading.
    local reviewing=j.job and j.job.person==ped and ped~=j.me
    local reading=reviewing and j.inspectionGrip
    local x,z,pitch=0.075,0,1.57
    if j.equipment==1 then
        -- Grip the long edge, with the lid facing out.
        x,z,pitch=ped==j.me and 0.105 or 0.135,0.005,-math.pi/6
    elseif j.carton and ped==j.me then
        -- Pull the carton edge into the receiving palm and counter the wrist tilt.
        x,z,pitch=0.115,-0.015,-math.pi/9
    elseif j.carton then
        x,z,pitch=0.19,0.025,0
    elseif j.equipment==2 then
        x,z,pitch=0.22,0.045,0
    end
    -- Keep the envelope clear of the seller's wrist and expose the receipt past the fingers.
    if (j.vendorRole=="Dealer" or j.vendorRole=="Equipment") and ped==j.clerk then x,z=0.125,-0.045 end
    if j.plugReceipt then x,z,pitch=0.135,-0.075,-1.57 end
    if reviewing then x,z,pitch=0.16,0.025,0 end
    if reading then x,z,pitch=0.145,-0.135,-1.57 end
    local ok=pcall(call,"ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",
        j.handle,ped,bone,x,0.015,z,(reading or j.plugReceipt) and 1.57 or 0,pitch,j.equipment==1 and math.pi/2 or 0,false,false,false,false,2)
    if ok then j.holder=ped end
    log(j.name.." "..(ped==j.me and "player" or j.source).." requested="..tostring(ok))
end
function Motion.requestProp(prop,ped)
    local bone=native("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME","h,u32->i32",ped,0xB35ABA83)
    if not bone or bone<0 then return end
    local x,y,z=native("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE","h,i32->v3",ped,bone)
    if not z or not near(player(),{x,y,z},5) then return end
    local id=native("VISE::_CREATE_OBJECT_TRACKED","u64,v3,b->u32",prop.model,x,y,z,false)
    if id and id~=0 then prop.request=id end
end
function Motion.holdProp(prop,holder)
    if not prop or not prop.handle or holder==prop.holder then return end
    Motion.pinProp(prop,holder)
    if holder~=prop.holder then Gear.drop(prop) end
end
function Motion.startCash(check)
    if Motion.cash or not Motion.canAct(check.me) then return end
    local j={me=check.me,clerk=check.person,model=Motion.cashModel,name="Cash envelope",start=vise.time.clock()}
    j.vendorRole=check.vendorRole
    j.repair=check.repair
    j.handshake=check.handshake
    j.label=j.vendorRole=="Ink" and "Electronics payment" or j.vendorRole and (j.vendorRole.." plug payment") or "Payout"
    if j.handshake then j.label="BuckMe handshake" end
    j.source=j.vendorRole=="Ink" and "clerk" or j.vendorRole and "plug" or "teller"
    j.giver=j.vendorRole and j.me or j.clerk
    j.receiver=j.vendorRole and j.clerk or j.me
    if check.resale then
        j.label="Equipment resale"
        j.giver,j.receiver=j.clerk,j.me
    end
    Motion.cash=j
    if Gear.tracked then
        if not j.handshake then Motion.requestProp(j,j.giver) end
        local gear=Gear.all[check.product]
        if gear and (j.vendorRole=="Equipment" or j.vendorRole=="Ink") then
            local used=j.vendorRole=="Ink"
            j.item={name=(used and "Used " or "New ")..gear.name, equipment=check.product,
                model=check.product==1 and Motion.laptopHandoff or (used and gear.usedModel or gear.newModel)}
        elseif Motion.products[check.product] then
            j.item=table.clone(Motion.products[check.product])
            j.item.plugReceipt=j.item.model==Motion.receiptModel
        end
        if j.item then
            j.item.me,j.item.source=j.me,j.source
            Motion.requestProp(j.item,j.clerk)
        end
    end
    log(j.label.." visual started tracked="..tostring(j.request~=nil))
end
function Motion.cashTick(t)
    local j=Motion.cash
    if not j then return end
    if j.done then Motion.endCash() return end
    local p,me=player()
    if me~=j.me or not p or not Motion.canAct(me) or not vise.native.handle_valid(j.clerk)
        or (j.vendorRole and context(j.clerk)~=j.vendorRole)
        or (not j.vendorRole and not tellerAt(j.clerk,p,me)) then Motion.endCash() return end
    local ready=Motion.cashReady(j)
    if j.item and not Motion.cashReady(j.item) then ready=false end
    if not j.reach then
        if t-j.start<0.25 or (not ready and t-j.start<0.85) then return end
        j.reach=t
    end
    local passAge=(t-j.reach)*Motion.rate
    if passAge>=1.6 then
        Motion.endCash()
        local remaining=j.start+5/Motion.rate-t
        if j.repair and j.vendorRole=="Ink" and remaining>0.2 then
            Motion.play(j.clerk,"ambient@scenarios@stand@workbench@clean@carpart@male_a@average@base",
                "base",remaining,true)
            Motion.job={me=me,other=j.clerk,finish=j.start+5/Motion.rate}
        end
        return
    end
    if passAge>=0 and not j.pass then
        j.pass=true
        if not Motion.play(j.giver,0x8402ED7D,0xBEA50DDF,1.6,false)
            or not Motion.play(j.receiver,0xEC1487E9,0xBEA50DDF,1.6,false) then
            log(j.label.." clip unavailable")
            Motion.endCash()
            return
        end
    end
    Motion.holdProp(j,passAge<0.27 and j.giver or j.receiver)
    Motion.holdProp(j.item,passAge<0.27 and j.clerk or j.me)
    if j.pass and passAge>=0.23 and not j.checked and vise.anim.is_playing then
        j.checked=true
        for _,ped in ipairs({j.clerk,j.me}) do
            local c=Motion.owned[ped]
            if c then
                local ok,active=pcall(vise.anim.is_playing,ped,c.dict,c.name)
                log(j.label.." "..(ped==j.me and "player" or j.source).." playing="..tostring(ok and active))
            end
        end
    end
end
function Motion.outcome(check,result)
    if not check.me then return end
    local h=check.person
    if result=="Done" then
        Motion.startCash(check)
    elseif result=="Check rejected" then
        local male=native("PED::IS_PED_MALE","h->b",h)
        if male==nil then return end
        local dict="gameplay@gestures@amb@"..(male and "male" or "female").."@common@silent@standing"
        Motion.play(h,dict,male and "m_frust_dismiss_frontmid_r_001" or "f_neg_dismiss_frontmid_r_001",1.7,false)
    end
end
function Motion.radio(h)
    if not vise.anim or not Motion.canAct(h) then return end
    Motion.play(h,"gameplay@gestures@common@gender@cops@standing","po_radio_ang_stern_frontlow_r_001",1.3,false)
end
function Motion.tick(busy)
    if not vise.anim then return end
    local t=vise.time.clock()
    if t<Motion.nextCheck then return end
    Motion.nextCheck=t+0.08
    if Motion.paper and Motion.paper.done then Motion.endPaper() end
    Motion.cashTick(t)
    for ped,c in pairs(Motion.owned) do
        if t>=c.finish then
            Motion.stop(ped)
        elseif t>=c.probe and vise.anim.is_playing and not Motion.confirmed[c.dict] then
            c.probe=t+0.35
            local ok,active=pcall(vise.anim.is_playing,ped,c.dict,c.name)
            if ok and active then
                Motion.confirmed[c.dict]=true
                log("Playing "..tostring(c.dict))
            end
        end
    end
    if busy then Motion.cancel() else Motion.advance(t) end
end

local function alertGuards(teller,action)
    local guards,me=eligibleGuards(teller,action)
    if not guards then return end
    local ordered,responder=0,nil
    for _,h in ipairs(guards) do
        if Director.set_combat_target(h,me) then
            ordered+=1
            responder=responder or h
        end
    end
    if responder then pcall(Motion.radio,responder) end
    log("Guard response requested="..ordered.." eligible="..#guards)
end
local function requestWanted(reason,penalty)
    local ped=native("PLAYER::PLAYER_PED_ID","->h")
    local stars=ped and native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",ped)
    if type(stars)~="number" then log("Wanted level unavailable") return end
    if stars<0 or stars>=penalty then return end
    local ok=pcall(call,"PLAYER::SET_PLAYER_WANTED_LEVEL","h,i32->",ped,penalty)
    log(ok and reason.." requested wanted level "..penalty or "Wanted level request failed")
end
local function reportRejection(action)
    requestWanted(action.." rejection",action=="Cash" and 2 or 1)
end
-- A profile can hold one card product, independently of its check.
-- Negative values reserve the quoted amount until the card is printed.
function Gear.card(id)
    return tonumber(wallet.receipts["@card"..id]) or 0
end
function Gear.hot(id)
    return tonumber(wallet.receipts["@hot"..id])
end
function Gear.cardStock()
    return tonumber(wallet.receipts["@blankCards"]) or 0
end
function Gear.printDuration()
    local a,b=Gear.condition(Gear.items[1]),Gear.condition(Gear.items[2])
    if a~=b then return 10 end
    return a=="Used" and 14 or 7
end
function Gear.dealerOwned(id,product)
    if product==2 then return Gear.card(id)~=0 end
    return unavailable(id)
end
local function transact(action,id,person)
    if locked or catching then return "Ledger busy" end
    local item=(action=="PrintCard" and Gear.cardProfiles or profiles)[id]
    if not item then return "Unavailable" end
    local w=copyWallet()
    local q=0
    if action=="Dealer" or action=="DealerCard" then
        local card=action=="DealerCard"
        if not seller or person~=seller or context(person)~="Dealer" then return "Move closer to seller" end
        if Gear.dealerOwned(id,card and 2 or 1) then return "Unavailable" end
        local price=sellerPrice(id,card)
        local balance=walletCash(0)
        if not balance or balance<0 then return "Cash unavailable" end
        if balance<price then return "Not enough cash" end
        if card then
            w.receipts["@card"..id]=tostring(Gear.cardValue(item.amount))
            w.receipts["@hot"..id]=nil
        else w.bag[id+36]+=1 end
        return commit(w,action..id,0,-price*MICRO,0,balance)
    elseif action=="Info" or action=="CardInfo" then
        local card=action=="CardInfo"
        if (card and Gear.card(id)~=0) or (not card and unavailable(id)) then return "Unavailable" end
        if not person or Gear.laptop()~=person then return "Move closer to laptop" end
        local left=Gear.wifi()
        if left<1 then return "Buy a Wi-Fi adapter at an electronics store or Equipment Plug" end
        w.receipts["@wifi"]=left>1 and tostring(left-1) or nil
        q=infoPrice(id)
        if bag[1]<q then return "Need more BKC" end
        dispose(w,q,0,false)
        if card then
            w.receipts["@card"..id]=tostring(-Gear.cardValue(item.amount))
        else
            w.bag[id+1]+=1
        end
    elseif action=="Print" or action=="PrintCard" then
        local card=action=="PrintCard"
        if not desk(player()) then return "Need desk and info" end
        if card then
            if Gear.card(id)>=0 then return "Need card information" end
            if Gear.cardStock()<1 then return "Out of blank cards" end
            w.receipts["@blankCards"]=tostring(Gear.cardStock()-1)
            w.receipts["@card"..id]=tostring(-Gear.card(id))
        else
            if bag[id+1]<1 then return "Need desk and info" end
            local left=Gear.remaining()
            if left<1 then return "Out of ink" end
            if Gear.blanks()<1 then return "Out of blank checks" end
            w.receipts["@blanks"]=tostring(Gear.blanks()-1)
            local count=math.ceil((left-1)/Gear.printsPerCartridge)
            w.receipts["@ink"]=tostring(count)
            w.receipts["@inkUsed"]=tostring(count*Gear.printsPerCartridge-(left-1))
            w.bag[id+1]-=1
            w.bag[id+36]+=1
        end
        Gear.wear(w)
    elseif action=="Cash" or action=="Staff" then
        if action=="Staff" and item.amount>STAFF_LIMIT then return "Staff limit $1,000 per check" end
        if context(person)~=action or bag[id+36]<1 then return "Need teller and check" end
        local balance=walletCash(0)
        if not balance or balance<0 or balance+item.amount>999999999 then
            return "Cash wallet unavailable or full"
        end
        w.bag[id+36]-=1
        if drawChance()>levels[item.tier][6] then
            local result=commit(w,"Rejected"..id,0,0,0)
            if result=="Done" then
                reportRejection(action)
                local ok,err=pcall(alertGuards,person,action)
                if not ok then log("Guard response failed: "..tostring(err)) end
            end
            return result=="Done" and "Check rejected" or result
        end
        return commit(w,"Wallet"..id,0,item.amount*MICRO,0,balance)
    else return "Unavailable" end
    return commit(w,action..id,q,0,0)
end

local checkFlash
local function trade(action,id,person)
    local before=bag[id+36]
    local result=transact(action,id,person)
    if (action=="Print" or action=="PrintCard") and result=="Done" then
        Gear.flash(action=="Print" and "blankFlash" or "blankCardFlash",false)
        Gear.clearBroken()
    end
    if result=="Done" and (action=="DealerCard" or action=="PrintCard") then Gear.flash("cardFlash",true) end
    if before and bag[id+36]~=before then
        checkFlash={added=bag[id+36]>before,untilTime=vise.time.clock()+5}
    end
    return result
end

local Phone={colors={}}
local themes={
    {bg="061912FF",accent="46EA98FF",muted="A3CBB8FF",card="10281FFF",focus="1A4635FF"},
    {bg="0C0C11FF",accent="F560A0FF",muted="A5A7B4FF",card="1C1F2CFF",focus="46243AFF"},
}
local screen = {open=false}
local presets={100,500,1000,10000}
local function bankAmount(order)
    local amount=string.format("%.0f",math.abs(order.bank))
    local grouped=string.reverse(amount):gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return "$"..grouped..".00"
end
local function inventoryRows(tier)
    local ids={}
    if tier=="cards" then
        for id=1,#Gear.cardProfiles do
            if Gear.card(id)~=0 then table.insert(ids,id) end
        end
    elseif tier then
        for id=(tier-1)*7+1,tier*7 do
            if unavailable(id) then table.insert(ids,id) end
        end
    else
        for i,item in ipairs(Gear.all) do
            if wallet.receipts[item.key] and (not item.device or not item.pos or near(player(),item.pos,2.8)) then table.insert(ids,-i) end
        end
        if Gear.wifi()>0 or wallet.receipts[Gear.items[1].key] then table.insert(ids,"wifi") end
        if Gear.blanks()>0 then table.insert(ids,"blanks") end
        if Gear.cardStock()>0 then table.insert(ids,"stock") end
        if #inventoryRows("cards")>0 then table.insert(ids,"cards") end
        if Gear.ink()>0 or wallet.receipts["@ink"] or wallet.receipts["@gear2"] then table.insert(ids,0) end
        for i=1,#levels do
            if countTier(i,1)+countTier(i,36)>0 then table.insert(ids,i) end
        end
    end
    return ids
end
local function held(info,checks)
    local a=info>0 and info.." Info" or ""
    local b=checks>0 and checks.." Check"..(checks>1 and "s" or "") or ""
    return a..(info*checks>0 and " / " or "")..b
end
local function compose()
    local theme=themes[screen.tab]
    local bg,accent,grey,card,white=theme.bg,theme.accent,theme.muted,theme.card,"FFFFFFFF"
    local bands={}
    local lines
    local function box(x,y,w,h,c,r)
        table.insert(lines,{x=x,y=y,w=w,h=h,color=c,r=r or 0})
    end
    local function pill(x,y,w,h,c) box(x,y,w,h,c,4) end
    local function text(x,y,s,c,size,align,limit)
        table.insert(lines,{x=x,y=y,text=tostring(s),color=c or white,size=size or 1,
            align=align or 0,limit=limit or 225-x})
    end
    local function right(y,s,c,size,limit) text(214,y,s,c,size or 1,2,limit or 98) end
    local function band(y,h)
        lines={}
        table.insert(bands,lines)
        box(0,y,230,h,bg)
    end
    local green,red="56DFADFF","FF718AFF"
    local hi,lo,volume,change=daily(market)
    local chrome,bar="1C2133FF","080A10FF"
    local function focus(y,h,selected)
        box(7,y,216,h,selected and theme.focus or card)
        if selected then box(7,y,3,h,accent) end
    end
    local function row(y,a,b,selected,hot)
        band(y,25)
        if a=="" and (not b or b=="") then return end
        focus(y,24,selected)
        local arrow=b==">"
        text(15,y+8,a,selected and accent or white,selected and 1.13 or 1,0,
            b and b~="" and not arrow and 100 or 181)
        if hot then text(116,y+8,"(HOT)","FF4141FF",1,0,38) end
        right(y+8,b or "",selected and white or grey,arrow and 1.2 or 1,hot and 57 or 94)
    end
    local page=screen.page
    band(0,39)
    box(0,0,230,14,bar)
    text(12,4,screen.clock or "",white,.87)
    -- Decorative signal bars and battery outline, independent of game state.
    for i=1,4 do box(174+i*3,11-i*2,2,i*2,white) end
    text(191,4,"5G",white,.81)
    box(205,4,13,7,white)
    box(206,5,11,5,bar)
    box(207,6,9,3,white)
    box(218,6,1,3,white)
    box(0,14,230,25,chrome)
    text(115,20,"ScammingVice",white,1.52,1,202)
    band(39,23)
    box(0,39,230,22,chrome)
    for i,label in ipairs({"Inventory","BuckCoin"}) do
        local x=(i-1)*115
        local active=screen.tab==3-i
        text(x+57.5,45,label,active and accent or "BAC1D4FF",1.04,1,102)
        if active then box(x+7,59,101,2,accent) end
    end
    if page=="market" then
        band(62,27)
        text(13,69,money(market.price/100),white,1.35,0,107)
        right(71,string.format("%+.2f%% 24H",change),change>=0 and green or red,1,91)
        band(89,84)
        box(7,89,216,84,card)
        local bars=market.bars[screen.frame]
        local low,high=math.huge,0
        for _,b in ipairs(bars) do low=math.min(low,b[4]) high=math.max(high,b[3]) end
        local function y(p) return 164-66*(p-low)/math.max(1,high-low) end
        for i,b in ipairs(bars) do
            local x=round(216-(#bars-i)*203/cfg.candles)
            local color=b[5]>=b[2] and green or red
            box(x, y(b[3]),1,math.max(1,y(b[4])-y(b[3])),color)
            box(x-2,math.min(y(b[2]),y(b[5])),5,math.max(2,math.abs(y(b[2])-y(b[5]))),color)
        end
        local options={"Buy Buck Coin","Timeframe","Sell BKC","Sell all","Portfolio","Market stats","News"}
        for i,name in ipairs(options) do
            row(173+(i-1)*25,name,i==1 and ">" or i==2 and labels[screen.frame] or ">",screen.row==i)
        end
        band(348,25)
    elseif page=="quick" then
        -- Keep the entire preset list in one draw submission.
        band(62,140)
        for i,usd in ipairs(presets) do
            local y=62+(i-1)*35
            local selected=screen.row==i
            local label=string.sub(bankAmount({bank=usd}),1,-4)
            pill(7,y+2,216,31,selected and accent or card)
            text(115,y+10,label,selected and bg or white,2,1,206)
        end
        row(202,"Custom amount",">",screen.row==#presets+1)
        local usd=presets[screen.row] or 100
        local preview=quote("USD",tostring(usd))
        band(227,62)
        text(115,236,presets[screen.row] and "YOU RECEIVE" or "STARTS WITH",grey,.95,1,200)
        local amount=preview and fmt(preview.q).." BKC" or "Unavailable"
        local scale=math.min(2.35,210/(#amount*6))
        text(115,256,amount,green,scale,1,206)
        row(289,"BKC price",money(market.price/100))
        row(314,"Fee included",preview and money(preview.fee/MICRO) or "--")
        row(339,"You pay",preview and bankAmount(preview) or "--")
        band(364,9)
    elseif page=="inventory" or page=="owned" then
        local detail=page=="owned"
        local ids=inventoryRows(detail and screen.tier or nil)
        if #ids==0 then
            band(62,311)
            text(115,212,"Buy Profiles to view here",grey,1.08,1,205)
        else
            screen.row=math.clamp(screen.row,1,#ids)
            local top=detail and 87 or 62
            local cards=detail and screen.tier=="cards"
            if detail then row(62,cards and "Cards" or levels[screen.tier][1],cards and (screen.row.."/"..#ids) or "OWNED") end
            local first=cards and math.max(1,screen.row-6) or 1
            local last=cards and math.min(#ids,first+6) or #ids
            for i=first,last do
                local id=ids[i]
                local y=top+(i-first)*25
                if cards then
                    local amount=Gear.card(id)
                    row(y,Gear.cardProfiles[id].name,amount<0 and "Card info" or "$"..amount,screen.row==i,amount>0 and Gear.hot(id))
                elseif id=="stock" then
                    row(y,"Blank cards","x"..Gear.cardStock(),screen.row==i)
                elseif id=="cards" then
                    row(y,"Card inventory",tostring(#inventoryRows("cards"))..(Gear.queued()>0 and " +"..Gear.queued().." queued" or ""),screen.row==i)
                elseif detail then
                    row(y,profiles[id].name,held(bag[id+1],bag[id+36]),screen.row==i)
                elseif id=="wifi" then
                    local left=Gear.wifi()
                    row(y,"Wi-Fi adapter",left>0 and "Equipped" or "Empty",screen.row==i)
                    box(15,y+21,199,1.5,grey)
                    if left>0 then box(15,y+21,199*math.min(left/Gear.wifiLife,1),1.5,green) end
                elseif id=="blanks" then
                    row(y,"Blank checks","x"..Gear.blanks(),screen.row==i)
                elseif id==0 then
                    local left=Gear.remaining()
                    row(y,"Ink remaining",left..(left==1 and " print" or " prints"),screen.row==i)
                    box(15,y+21,199,1.5,grey)
                    if left>0 then box(15,y+21,math.ceil(199*((left-1)%Gear.printsPerCartridge+1)/Gear.printsPerCartridge),1.5,green) end
                elseif id<0 then
                    local item=Gear.all[-id]
                    if item.device then
                        local caption=item.pos and "Pick up" or Gear.uses(item)==0 and "Broken" or "Place"
                        if not item.pos and not item.auto and #Gear.stored()>0 then
                            caption=caption.." | "..#Gear.stored().."/"..item.storage
                        end
                        row(y,item.auto and "BT Skimmer" or "Skimmer",caption,screen.row==i)
                        continue
                    end
                    row(y,Gear.condition(item).." "..item.name,Gear.uses(item)==0 and "Broken" or item.pos and "Pick up" or "Place",screen.row==i)
                else
                    row(y,levels[id][1],held(countTier(id,1),countTier(id,36)),screen.row==i)
                end
            end
            local y=top+(last-first+1)*25
            if detail then
                local item=Gear.cardProfiles[ids[screen.row]]
                if y<262 then band(y,262-y) end
                if cards then
                    local amount=Gear.card(ids[screen.row])
                    row(262,"Tier",levels[item.tier][1])
                    row(287,"Product",amount<0 and "Card info" or "Cloned card")
                    row(312,amount<0 and "Value" or "Balance","$"..math.abs(amount))
                else
                    row(262,"Routing",item.routing)
                    row(287,"Checking",item.checking)
                    row(312,"Check amount","$"..item.amount)
                end
                y=337
            end
            band(y,373-y)
        end
    else
        local rows={}
        local function add(a,b) table.insert(rows,{a,b or ""}) end
        local p=portfolio()
        if page=="portfolio" then
            add("BKC",fmt(p.holdings))
            add("Value",money(p.worth))
            add("Avg cost",money(p.average))
            add("Invested",money(p.invested))
            add("Realized",money(p.realized))
            add("Unrealized",money(p.unrealized))
            add("Return",string.format("%.2f%%",p.returns))
            add("Best sale",money(p.best))
            add("Worst sale",money(p.worst))
            add("Change",string.format("$%.6f",wallet.change/MICRO))
            add("Lifetime actions",tostring(p.total))
            add("A  Transaction history",">")
        elseif page=="stats" then
            add("24H high",money(hi/100)) add("24H low",money(lo/100))
            add("All-time high",money(market.high/100)) add("All-time low",money(market.low/100))
            add("24H volume",volume.." BKC")
            add("Circulating",string.format("%.2f",market.supply))
            add("Max",tostring(cfg.maxSupply))
            add("Market cap",string.format("$%.3fB",market.supply*market.price/1e11))
            add("Sentiment",market.pressure>.12 and "Buying" or market.pressure<-.12 and "Selling" or "Neutral")
            add("Regime",market.regime)
            add("Daily vol",string.format("%.2f%%",market.sigma*100))
            add("Bank sell rate",string.format("%.1f%%",cfg.legacy70 and 70 or 100*(1-cfg.sellFee)))
        elseif page=="news" or page=="history" then
            local items=page=="news" and market.news or wallet.history
            add(page=="news" and "BKC NEWS" or "HISTORY","Up / Down")
            for i=screen.row,math.min(#items,screen.row+4) do
                if page=="news" then
                    local parts=string.split(items[i],":")
                    add(string.sub(parts[2],1,32))
                    add(string.sub(parts[2],33),floor((market.time-tonumber(parts[1]))/60).."m ago")
                else
                    local parts=string.split(items[i],",")
                    add("#"..parts[1].." "..parts[3],fmt(tonumber(parts[4])).." BKC")
                    local payout=parts[3]:match("^ATM%d+$") or parts[3]:match("^CardStock%d+$") or parts[3]:match("^Resale%d+$") or parts[3]:match("^Wallet%d+$") or parts[3]:match("^Dealer%d+$") or parts[3]:match("^DealerCard%d+$") or parts[3]:match("^Gear%d+$") or parts[3]:match("^Ink%d+$") or parts[3]=="Wifi1" or parts[3]:match("^Blanks%d+$") or parts[3]:match("^Repair%d+$")
                    add(payout and tonumber(parts[7])==0 and ("Cash $"..floor(tonumber(parts[5])/MICRO)) or ("BuckMe $"..parts[7]),money(tonumber(parts[6])/100))
                end
            end
        elseif page=="entry" then
            add(screen.side=="Sell" and "SELL BKC" or screen.side=="USD" and "BUY WITH USD" or "BUY BKC")
            local usd=screen.side=="USD"
            add("Amount",usd and bankAmount({bank=screen.units}) or screen.amount.." BKC")
            add("Left - / Right +",usd and "$10" or "0.0001 BKC")
            add("Down - / Up +",usd and "$100" or "0.001 BKC")
            local preview=quote(screen.side,screen.amount)
            add(screen.side=="Sell" and "You receive" or "You pay",preview and bankAmount(preview) or "--")
            if screen.side~="Sell" then
                add("You receive",preview and fmt(preview.q).." BKC" or "--")
                add("X Switch units","USD / BKC")
            end
            add("Available BKC",fmt(bag[1]))
            add("1 BKC",money(market.price/100))
        end
        for i=1,12 do
            local r=rows[i] or {"",""}
            row(62+(i-1)*25,r[1],r[2],page=="entry" and i==2)
        end
        band(362,11)
    end
    band(373,29)
    box(0,373,230,29,bar)
    local hint=locked and "Ledger locked" or catching and "Updating market" or screen.status
    text(115,379,hint,"CFD5E3FF",.96,1,209)
    box(87,395,56,2,white)
    return bands
end

-- VISE 1.2.2 rasterizes the page. Only the handset receives the resulting sprite.
Phone.name="tl_handset_v2"
function Phone.detach()
    if not screen.rt then return end
    if vise.native.handle_valid(screen.entity) then
        local active=native("HUD::_GET_ENTITY_RENDER_TARGET_ID","h,i32->i32",screen.entity,0)
        if active==screen.rt or active==0 or active==screen.original then
            native("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY","h,i32,i32->i32",screen.entity,0,screen.original)
        end
    end
    native("GRAPHICS::_DEALLOCATE_RENDER_TARGET","i32->",screen.rt)
    log("Handset released")
    screen.rt=nil
    screen.entity=nil
end
function Phone.bind(ped)
    local model=native("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED","h->u32",ped)
    if not model or model==0 then return false end
    for _,side in ipairs({"RIGHT","LEFT"}) do
        local obj=native("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_"..side.."_HAND","h->h",ped)
        if not obj or not vise.native.handle_valid(obj) or native("ENTITY::GET_ENTITY_MODEL","h->u32",obj)~=model then continue end
        local old=native("HUD::_GET_ENTITY_RENDER_TARGET_ID","h,i32->i32",obj,0)
        if not old or old<=0 then return false end
        local rt=call("GRAPHICS::_ALLOCATE_RENDER_TARGET","i32,i32,i32,b->i32",690,1206,28,false)
        assert(rt and rt>0 and rt~=old,"private screen unavailable")
        screen.rt,screen.entity,screen.original=rt,obj,old
        log("Handset drawing "..rt.." over "..old)
        return true
    end
    return false
end
function Phone.raster()
    local D=Phone.kit
    if D.backend()~="raster" then D.use("raster") end
    D.begin_frame()
    D.set_screen(230,402)
    -- The kit emits positions in 512x1024 pixels. Scale both the commands
    -- and the output extent together to stay inside the raster time budget.
    local ratio=screen.compact and .5 or .75
    local scale=D.height()/402*ratio
    for _,band in ipairs(screen.bands) do
        for _,op in ipairs(band) do
            local c=op.color
            local ink={tonumber(c:sub(1,2),16),tonumber(c:sub(3,4),16),tonumber(c:sub(5,6),16),tonumber(c:sub(7,8),16)/255}
            local x,y=op.x*scale,op.y*scale
            if op.w then
                D.rect(x,y,op.w*scale,op.h*scale,ink)
            elseif op.text~="" then
                local size=10*scale*op.size
                local face=op.size>1 and "bold" or "plain"
                local width=D.measure(op.text,size,face)
                -- The rasterizer scales glyphs by height, but columns by width.
                local limit=op.limit*scale
                local fit=limit*(402/230)/2*.96
                if width>fit then size*=fit/width end
                -- Undo the kit's pre-alignment so the rasterizer anchors the
                -- actual glyph run at the intended center or right margin.
                x+=D.measure(op.text,size,face)*op.align/2
                D.text(op.text,x,y+3.5*op.size*scale-D.line_height(size,face)/2,
                    {size=size,face=face,color=ink,max_width=limit,
                     align=op.align==2 and "right" or op.align==1 and "center" or "left"})
            end
        end
    end
    -- Capture the kit's command buffer before it emits a screen-space sprite.
    local prev=D.hooks.raster_frame
    local data
    D.hooks.raster_frame=function(_,w,h,buf)
        data={w*ratio,h*ratio,buf}
        return nil,"retained"
    end
    local ok,err=pcall(D.end_frame)
    D.hooks.raster_frame=prev
    assert(ok,err)
    assert(data,"empty phone raster")
    local slot=((Phone.slot or 0)%3)+1
    local name=Phone.name.."_"..data[1].."_"..slot
    local key,why=vise.gameui.raster_frame(name,table.unpack(data))
    if type(key)~="string" or why=="retained" then
        screen.retries=(screen.retries or 0)+1
        if screen.retries==1 then log("Handset retry "..screen.page.." "..tostring(why)) end
        screen.compact=true
        if screen.retries>=4 then error("Handset frame unavailable "..screen.page) end
        return false
    end
    screen.retries=0
    Phone.slot=slot
    screen.pictureName=name
    screen.picture=key
    local selection=screen.page.." row "..screen.row
    if selection~=screen.lastSelection then
        log("Handset "..selection.." buffer "..slot)
        screen.lastSelection=selection
    end
    return true
end
function Phone.present(now,ped)
    if not screen.picture or screen.pending then
        screen.readyAt=nil
        if not Phone.raster() then return end
        screen.pending=false
    end
    if not screen.rt and not Phone.bind(ped) then
        if now-screen.start>90 then error("handset unavailable") end
        return
    end
    local obj=screen.entity
    assert(vise.native.handle_valid(obj),"handset removed")
    local current=native("HUD::_GET_ENTITY_RENDER_TARGET_ID","h,i32->i32",obj,0)
    assert(current==screen.rt or current==screen.original or current==0,"handset ownership changed")
    if current~=screen.rt and (not screen.assigned or now-screen.assigned>=3) then
        call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY","h,i32,i32->i32",obj,0,screen.rt)
        screen.assigned=now
    end
    local hash=vise.joaat(screen.pictureName)
    local default=call("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID","->i32")
    assert(default and default>=0 and default~=screen.rt)
    call("HUD::SET_TEXT_RENDER_ID","i32->",screen.rt)
    local ok,err=pcall(call,"GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV",
        "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->",
        screen.picture,hash,.5,.5,1,1,0,255,255,255,255,0,0,1,1)
    call("HUD::SET_TEXT_RENDER_ID","i32->",default)
    assert(ok,err)
    if not screen.reported then log("Handset submitted "..screen.page.." "..screen.picture.." "..hash) screen.reported=true end
    screen.readyAt=now
end
local function closePhone()
    screen.open=false
    Phone.detach()
    if screen.claim then
        pcall(screen.release,screen.claim,false)
        screen.claim=nil
    end
end
function Phone.render(ui,x,y,w,h)
    local sx,sy=w/230,h/402
    local scale=math.min(sx,sy)
    for _,band in ipairs(screen.bands) do
        for _,op in ipairs(band) do
            local c=op.color
            if not Phone.colors[c] then
                local rgba={}
                for i=1,8,2 do table.insert(rgba,tonumber(c:sub(i,i+1),16)/255) end
                Phone.colors[c]=rgba
            end
            local r,g,b,a=table.unpack(Phone.colors[c])
            local left,top=x+op.x*sx,y+op.y*sy
            if op.w then
                assert(ui.draw_rect(left,top,op.w*sx,op.h*sy,r,g,b,a,op.r*scale)~=false)
            elseif op.text~="" then
                local px=11*scale*op.size
                local weight=op.size>1 and 2 or 1
                local width,height=ui.measure_text_px(op.text,px,weight)
                if width>op.limit*sx then
                    px*=op.limit*sx/width
                    width,height=ui.measure_text_px(op.text,px,weight)
                end
                top+=3.5*op.size*sy-height/2
                assert(ui.draw_text_px(left,top,op.text,px,r,g,b,a,weight,op.align)~=false)
            end
        end
    end
end
function Phone.draw()
    if screen.glass or not screen.open or not screen.bands or screen.failed then return end
    local ui=vise.ui
    local clipped=false
    local ok,err=pcall(function()
        local vw,vh=ui.viewport_size()
        local rect=screen.rect
        local x,y,w,h=rect[1]*vw,rect[2]*vh,rect[3]*vw,rect[4]*vh
        assert(w>0 and h>0 and x>=0 and y>=0 and x+w<=vw+1 and y+h<=vh+1)
        assert(ui.push_clip_rect(x,y,w,h)~=false)
        clipped=true
        Phone.render(ui,x,y,w,h)
    end)
    if clipped then ui.pop_clip_rect() end
    if ok then screen.readyAt=screen.now
    else screen.failed=tostring(err) end
end
local function paint(now,ped)
    screen.now=now
    if not screen.clockTick or now-screen.clockTick>=60 then
        screen.clockTick=now
        local h=native("CLOCK::GET_CLOCK_HOURS","->i32")
        local m=native("CLOCK::GET_CLOCK_MINUTES","->i32")
        if type(h)=="number" and type(m)=="number" and h>=0 and h<24 and m>=0 and m<60 then
            local clock=string.format("%02d:%02d",h,m)
            if clock~=screen.clock then screen.clock=clock screen.dirty=true end
        end
    end
    local phone=vise.gameui and vise.gameui.phone
    screen.rect=phone and phone.screen_rect and {phone.screen_rect()} or {.775,.445,.175,.485}
    if screen.dirty then
        screen.bands=compose()
        screen.pending=true
        screen.dirty=false
    end
    if screen.glass then Phone.present(now,ped) end
end
local function navigate(page,msg)
    if screen.open then log("Page "..page) end
    if screen.page~=page then
        screen.awaitRelease=true
        screen.readyAt=nil
    end
    screen.page=page
    screen.tab=(page=="inventory" or page=="owned") and 2 or 1
    screen.row=1
    screen.status=msg or "< > Tabs   A Select   B Back"
    screen.dirty=true
end
local SELECT_DELAY = 1.0 -- seconds, independent of frame rate
local function openPhone(tick,token)
    if screen.open then closePhone() end
    screen={open=true,token=token,nextSelect=vise.time.clock()+SELECT_DELAY,frame=1,start=tick,now=tick}
    if vise.gameui and type(vise.gameui.raster_frame)=="function" then
        Phone.kit=Phone.kit or require("ui_kit_draw")
        screen.glass=true
    end
    if token and type(vise.gameui.phone.overlay_set)=="function" then
        local ok,claimed=pcall(vise.gameui.phone.overlay_set,token,true,"ScammingVice")
        if ok and claimed then screen.claim=token screen.release=vise.gameui.phone.overlay_set end
    end
    navigate("inventory")
    if token and not screen.claim then closePhone() return end
    log("ScammingVice opened")
end
local function setAmount(n)
    local usd=screen.side=="USD"
    local minimum=usd and 1 or cfg.minimum
    local maximum=usd and 9999999 or (screen.side=="Sell" and bag[1] or floor(market.supply*UNIT)-bag[1])
    screen.units=maximum<minimum and 0 or clamp(n,minimum,maximum)
    screen.amount=usd and tostring(screen.units) or fmt(screen.units)
    screen.dirty=true
end
local function enterAmount(side)
    screen.side=side
    setAmount(side=="USD" and 100 or 100000)
    navigate("entry",side=="Sell" and "A Sell   B Cancel" or "A Buy   B Cancel")
end
local function tradeNow(order)
    local result=settle(order)
    if result=="Confirming BuckMe payment" then
        CashBridge.pending.finish=function(status)
            screen.dirty=true
            if status=="Done" and screen.open and screen.page=="quick" then navigate("market") end
        end
    end
    if result=="Done" then
        notify(order.buy and "Purchase complete" or "Sale complete")
        navigate("market")
    else
        notify(result)
    end
end
local function viceNotify(message) notify(message,"ScammingVice") end
-- Fictional profiles only. Each wallet write includes the timer and its rewards.
Gear.all=table.clone(Gear.items)
Gear.all[3]={name="Standard Skimmer",key="@std",price=7500,life=45,storage=15,device=true,newModel="0x72DF3410EC0621EA"}
Gear.all[4]={name="Bluetooth Skimmer",key="@bt",price=15000,life=75,storage=30,device=true,auto=true,newModel="0x4C7F10E64AF49A2E"}
Gear.all[3].icon={key="sv_std",label="Standard Skimmer",color=0xA6510A,rim=0xFFD385,skimmer=true}
Gear.all[4].icon={key="sv_bt",label="Bluetooth Skimmer",color=0x1756A6,rim=0x8BDFFF,skimmer=true}

-- Use the saved location even when the physical prop is streamed out.
function Gear.syncSkimmerIcons(tick)
    for i=3,4 do
        local item=Gear.all[i]
        local icon=item.icon
        if icon.at~=item.pos then
            if icon.at then
                removeMarker(icon)
                icon.id,icon.verified,icon.style,icon.row,icon.sprite=nil,nil,nil,nil,nil
            end
            icon.at=item.pos
        elseif icon.verified and tick%300~=20 then continue
        elseif not icon.verified and tick%30~=0 then continue end
        if item.pos then
            local ok,err=pcall(updatePlug,icon,item.pos)
            if not ok then log(item.name.." marker error "..tostring(err)) end
        end
    end
end

Gear.fixtures={
    ["0XD237C7BF35EA6E69"]=true, -- prop_am_self_service_till_01a
    ["0X6A54FCE6354A2F0D"]=true, -- prop_am_till_01a
    ["0X2D01ACA2B83EC5A9"]=true, -- prop_am_till_01b
    ["0XF617273349FC8CD9"]=true, -- prop_am_till_02a
    ["0X7BA37DEC1485C5B0"]=true, -- prop_am_till_02b
    ["0X2F2FFA11161ED137"]=true, -- prop_am_till_03a
    ["0X4306C6398CC9A8B8"]=true, -- prop_am_till_04a
    ["0X7DB8C4D4A2163E56"]=true, -- prop_am_marina_gaspump_01a
    ["0X6A61E4423A0A6A79"]=true, -- prop_am_gaspump_01a
    ["0X71B4F0705E39AEE7"]=true, -- prop_am_gaspump_247_01a
    ["0X9BE05F1D13C82519"]=true, -- prop_am_gaspump_arrow_01a
    ["0X8333F4B84AE5634E"]=true, -- prop_am_gaspump_ltd_01a
    ["0XF2556000A1AAB612"]=true, -- prop_am_gaspump_ron_01a
    ["0X21CBA98B08AC645F"]=true, -- prop_am_gaspump_vintage_01a
    ["0XC3A5C99056006201"]=true, -- prop_am_gaspump_vintage_02a
    ["0X7B264D1A2B57EC04"]=true, -- prop_am_gaspump_xero_01a
}
Gear.staff={
    ["0X730BC1ACDBE180FD"]=true, -- a_f_x_kl_genshopkeeper_00
    ["0XDA82F898AF0D7473"]=true, -- a_m_x_kl_genshopkeeper_00
    ["0X365BC2CCB8FAF1F3"]=true, -- s_f_x_aa_gasstation_uniform_mixed_mid_00
    ["0XCC2CBFF93FF06366"]=true, -- s_f_x_aa_shopkeeperartisanal_00
    ["0X4DDB80509ECA7DE7"]=true, -- s_f_x_aa_shopkeeperbodega_00
    ["0X2C03011A2E8361CA"]=true, -- s_f_x_aa_shopkeepercarsales_00
    ["0X411F60DF330793B9"]=true, -- s_f_x_aa_shopkeepercarsales_high_00
    ["0X3630780135C9757B"]=true, -- s_f_x_aa_shopkeeperclothinghigh_00
    ["0X4915467C3777D901"]=true, -- s_f_x_aa_shopkeeperclothingmid_00
    ["0XC3945D131277EC66"]=true, -- s_f_x_aa_shopkeeperclothingstorefashion_00
    ["0XE20B19E5DA026C07"]=true, -- s_f_x_aa_shopkeeperconveniencestorefranchise_00
    ["0XB699F6873437CD94"]=true, -- s_f_x_aa_shopkeeperconveniencestoremarket_00
    ["0XBD85972276A829D0"]=true, -- s_f_x_aa_shopkeepereris_00
    ["0XAE96CFAE5B896B61"]=true, -- s_f_x_aa_shopkeeperfleamarket_00
    ["0X1822623CB24EA25D"]=true, -- s_f_x_aa_shopkeeperjewelryhigh_00
    ["0XC466DF88A10A9A17"]=true, -- s_f_x_aa_shopkeeperjewelrymid_00
    ["0X1C05EF405FEA8E1E"]=true, -- s_f_x_aa_shopkeepershoestafflow_00
    ["0X558D230196546703"]=true, -- s_f_x_aa_shopkeepershoestaffmall_00
    ["0X20475260A0FE9FC9"]=true, -- s_f_x_aa_shopkeeperthrifthip_00
    ["0XF3BFD1424BB6885D"]=true, -- s_m_x_aa_gasstation_uniform_mixed_mid_00
    ["0X6D3A69E9DF2C549D"]=true, -- s_m_x_aa_shopkeeperartisanal_00
    ["0XCBBE9E407F67D2CC"]=true, -- s_m_x_aa_shopkeeperbodega_00
    ["0X6E1532FDBD31239D"]=true, -- s_m_x_aa_shopkeepercarsales_00
    ["0XBA1C7B4D6B384894"]=true, -- s_m_x_aa_shopkeepercarsaleshigh_00
    ["0X0C6541E878FC52B6"]=true, -- s_m_x_aa_shopkeepercarsaleslow_00
    ["0XC55B5468D13FE2B0"]=true, -- s_m_x_aa_shopkeeperclothinghigh_00
    ["0XB15D1E8A56DEADC4"]=true, -- s_m_x_aa_shopkeeperclothingmid_00
    ["0X002732C49A2B3B85"]=true, -- s_m_x_aa_shopkeeperclothingstorefashion_00
    ["0X89CE90F5A669ABBC"]=true, -- s_m_x_aa_shopkeeperconveniencestorefranchise_00
    ["0XDF0E54B4C4DB2A5C"]=true, -- s_m_x_aa_shopkeeperconveniencestoremarket_00
    ["0X0114A9D1B1D61380"]=true, -- s_m_x_aa_shopkeepereris_00
    ["0XC3A38B1650588A41"]=true, -- s_m_x_aa_shopkeeperfleamarket_00
    ["0XECD770D0DDD2BD57"]=true, -- s_m_x_aa_shopkeeperjewelryhigh_00
    ["0XB7CDC72BA413E96E"]=true, -- s_m_x_aa_shopkeeperseafoodvendor_00
    ["0X4E835491B13947AA"]=true, -- s_m_x_aa_shopkeepershoestafflow_00
    ["0XBBA8930AC1864120"]=true, -- s_m_x_aa_shopkeepershoestaffmall_00
    ["0XFFFEE4DEEF28B002"]=true, -- s_m_x_aa_shopkeeperthrifthip_00
}

function Gear.stored()
    return wallet.receipts["@pool"] or ""
end

function Gear.tier(r)
    if r<=50 then return 1 elseif r<=90 then return 2 elseif r<=120 then return 3 elseif r<=140 then return 4 end
    return 5
end

-- Append-only IDs 36-65. Shops, checks and mailbox drops use only profiles.
Gear.cardProfiles=table.clone(profiles)
do
    local function skim(tier,entries)
        for _,entry in ipairs(entries) do
            table.insert(Gear.cardProfiles,{tier=tier,name=entry[1],amount=entry[2]})
        end
    end
    skim(1,{{"Dara Quinn",525},{"Sol Vega",610},{"Ty Lane",705},{"Faye Costa",810},{"Mack Ellis",915},{"Ivy Holt",990}})
    skim(2,{{"Nico Reed",510},{"Rosa Kent",595},{"Dax Monroe",675},{"Eden Nash",765},{"Theo Hyde",875},{"Maya Flint",985}})
    skim(3,{{"Kai Benton",535},{"June Rios",625},{"Luca Gray",710},{"Aria Dean",795},{"Owen Frost",885},{"Nora Cade",995}})
    skim(4,{{"Seth Blake",1050},{"Lola Wells",1225},{"Axel Luna",1400},{"Asha Penn",1590},{"Finn Shaw",1765},{"Mina Dale",1950}})
    skim(5,{{"Noel Parks",1600},{"Sia Marsh",1940},{"Levi Cole",2290},{"Zoe Ames",2675},{"Eli Brooks",3060},{"Tess Wynn",3400}})
end

-- Fill exclusive slots first, then the original slots, then queue by tier.
function Gear.credit(r,tier)
    for offset=1,#Gear.cardProfiles do
        local id=(#profiles+offset-1)%#Gear.cardProfiles+1
        if Gear.cardProfiles[id].tier==tier and not r["@card"..id] then
            r["@card"..id]=tostring(-Gear.cardValue(Gear.cardProfiles[id].amount))
            return
        end
    end
    local key="@wait"..tier
    r[key]=tostring((tonumber(r[key]) or 0)+1)
end

function Gear.promote(r,id)
    local key="@wait"..Gear.cardProfiles[id].tier
    local n=tonumber(r[key]) or 0
    if n>0 and not r["@card"..id] then
        r[key]=n>1 and tostring(n-1) or nil
        r["@card"..id]=tostring(-Gear.cardValue(Gear.cardProfiles[id].amount))
    end
end

function Gear.queued()
    local n=0
    for i=1,5 do n+=tonumber(wallet.receipts["@wait"..i]) or 0 end
    return n
end

function Gear.persist(w)
    if not put(w) then return false end
    wallet,bag=w,w.bag
    screen.dirty=true
    return true
end

function Gear.transfer()
    local pool=Gear.stored()
    if locked or catching or wallet.receipts["@std"]~="bag" or #pool==0 then return "No retrieved profiles" end
    local w=copyWallet()
    local tier=tonumber(pool:sub(1,1))
    Gear.credit(w.receipts,tier)
    w.receipts["@pool"]=#pool>1 and pool:sub(2) or nil
    if not Gear.persist(w) then return "Storage busy" end
    return levels[tier][1].." card info added"
end

-- Use the same clock as captures. Process missed milestones in order on reload.
Gear.policeOdds={5,10,15,20}
function Gear.captureDue(item,wall,random,policeRoll)
    local k=item.key
    local due=tonumber(wallet.receipts[k.."Next"])
    if locked or catching or not item.pos then return end
    local placed=tonumber(wallet.receipts[k.."Placed"])
    local checks=tonumber(wallet.receipts[k.."Checks"]) or 0
    if not placed then
        -- Older saves have no reliable placement timestamp. No retroactive seizure.
        local migrated=copyWallet()
        migrated.receipts[k.."Placed"]=tostring(wall)
        if not Gear.persist(migrated) then return false end
        placed=wall
    end
    local inspection=Gear.policeOdds[checks+1] and placed+600*(checks+1)
    -- Resume a deployed unit that paused at the former storage cap.
    if not due and not item.auto and (#Gear.stored()==7 or #Gear.stored()==10) and Gear.uses(item)>0 then
        local resumed=copyWallet()
        resumed.receipts[k.."Next"]=tostring(wall+210)
        if not Gear.persist(resumed) then return false end
        due=wall+210
    end
    if (not due or wall<due) and (not inspection or wall<inspection) then return end
    local w=copyWallet()
    local r=w.receipts
    local left=Gear.uses(item)
    local pool=Gear.stored()
    -- Older Bluetooth saves tracked lifetime only. Count prior successes on an active placement.
    local used=item.auto and (tonumber(r["@btRun"]) or item.life-left) or #pool
    local count=0
    -- Bound work on a long absence. The saved deadline remains authoritative.
    local seized=false
    for i=1,120 do
        if item.auto and left<=0 then break end
        local capture=due and left>0 and used<item.storage and due<=wall
        if inspection and inspection<=wall and (not capture or inspection<=due) then
            checks+=1
            if (policeRoll or random)(1,100)<=Gear.policeOdds[checks] then
                seized=true
                break
            end
            r[k.."Checks"]=tostring(checks)
            inspection=Gear.policeOdds[checks+1] and placed+600*(checks+1)
            continue
        end
        if not capture then break end
        due+=210
        if random(1,100)>80 then continue end
        local tier=Gear.tier(random(1,150))
        if item.auto then Gear.credit(r,tier) else pool..=tostring(tier) end
        count+=1
        used+=1
        left-=1
    end
    local full=used>=item.storage
    r[k.."Next"]=due and left>0 and not full and tostring(due) or nil
    r[k.."Life"]=tostring(left)
    r[k.."Cap"]=tostring(item.life)
    if item.auto then r["@btRun"]=left>0 and tostring(used) or nil end
    if not item.auto then r["@pool"]=#pool>0 and pool or nil end
    local broken=item.auto and left==0
    if broken or seized then
        r[k],r[k.."Site"],r[k.."Next"],r[k.."Placed"],r[k.."Checks"]=nil,nil,nil,nil,nil
        if item.auto then r["@btRun"]=nil else r["@pool"]=nil end
        r[k.."Life"]="0"
    end
    if not Gear.persist(w) then return false end
    if broken or seized then
        item.pos=nil
        Gear.drop(item)
        if not item.request then Gear.finishModel(item,false) end
        if seized then
            log(item.name.." confiscated at minute "..checks*10)
            viceNotify("Police confiscated your "..item.name)
        else
            viceNotify("Final profile transferred | Bluetooth Skimmer broke")
        end
    elseif item.auto and full and count>0 then
        viceNotify("Bluetooth Skimmer full | Pick up and redeploy")
    elseif count>0 then
        viceNotify(item.auto and "Card info +"..count or "Skimmer "..#pool.."/"..item.storage.." | "..(left==0 and "Retrieve broken device" or "Stored"))
    end
end

function Gear.mount(p,at,normal,entity,yaw)
    local h=buffer.tostring(entity)
    if not vise.native.handle_valid(h) or native("ENTITY::IS_ENTITY_AN_OBJECT","h->b",h)~=true then return end
    local hash=native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    local fixture=type(hash)=="string" and Gear.fixtures[hash:upper()]
    if not fixture then return end
    local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    if not z then return end
    local site=string.format("%d,%d,%d",math.round(x*100),math.round(y*100),math.round(z*100))
    if fixture=="atm" then site="atm,"..site end
    if wallet.receipts["@stdSite"]==site or wallet.receipts["@btSite"]==site then return end
    local a,b,c=buffer.readf32(normal,0),buffer.readf32(normal,4),buffer.readf32(normal,8)
    local pos={at[1]+a*0.025,at[2]+b*0.025,at[3]+c*0.025,yaw,site=site}
    if near(p,pos,3.9) then return pos end
end

function Gear.observed(p,me)
    for _,h in ipairs(World.get_all_peds()) do
        if h==me or h==seller or h==Gear.vendor then continue end
        local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
        if not z or not near(p,{x,y,z},18) or native("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false then continue end
        local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        if not (model and Gear.staff[model:upper()]) and native("PED::_IS_PED_A_COP","h->b",h)~=true then continue end
        local dx,dy=p[1]-x,p[2]-y
        local yaw=native("ENTITY::GET_ENTITY_HEADING","h->f32",h)
        if not yaw or dy*math.cos(yaw)-dx*math.sin(yaw)<0.5*math.sqrt(dx*dx+dy*dy) then continue end
        local ray=native("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE","v3,v3,i32,h,i32->i32",
            x,y,z+0.55,p[1],p[2],p[3]+0.4,-1,h,7)
        if not ray or ray==0 then continue end
        local hit,entity=buffer.create(16),buffer.create(16)
        local done=native("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",ray,hit,buffer.create(16),buffer.create(16),entity,false)
        if done==2 and (buffer.readi32(hit,0)==0 or buffer.tostring(entity)==me) then return true end
    end
    return false
end

-- Private receipt keys cannot collide with partner transfers.
-- Existing items have no wear record and start with their full lifespan.
function Gear.condition(item)
    return wallet.receipts[item.key.."Condition"] or "New"
end

function Gear.capacity(item)
    return Gear.condition(item)=="Used" and item.usedLife or item.life
end

function Gear.uses(item)
    local left=tonumber(wallet.receipts[item.key.."Life"])
    if item.device and left then
        -- A discarded unit stays broken. Preserve completed captures on owned units.
        if left==0 then return 0 end
        local original=tonumber(wallet.receipts[item.key.."Cap"]) or (item.auto and 60 or 90)
        return math.clamp(item.life-(original-left),0,item.life)
    end
    return left or Gear.capacity(item)
end

-- Record both counters in the same commit as the printed check and supplies.
function Gear.wear(w)
    for _,item in ipairs(Gear.items) do
        local left=Gear.uses(item)-1
        w.receipts[item.key.."Life"]=tostring(left)
        if left==0 then w.receipts[item.key]="bag" end
    end
end

function Gear.clearBroken()
    for _,item in ipairs(Gear.items) do
        if Gear.uses(item)==0 then
            item.pos=nil
            Gear.drop(item)
            if not item.request then Gear.finishModel(item,false) end
        end
    end
end

function Gear.placementModel(item)
    if Gear.condition(item)=="Used" and item.usedModel then return item.usedModel end
    return item.newModel
end

function Gear.restore()
    for _,item in ipairs(Gear.all) do
        item.model=Gear.placementModel(item)
        local value=wallet.receipts[item.key]
        item.pos=nil
        if value and value~="bag" and (item.device or Gear.uses(item)>0) then
            local coords=string.split(value,",")
            assert(#coords==4,"Invalid equipment position")
            for i,v in ipairs(coords) do coords[i]=assert(tonumber(v),"Invalid coordinate") end
            item.pos=coords
        end
    end
end
Gear.restore()

function Gear.buy(i,used,person)
    local item=Gear.all[i]
    local seller=used and person or Gear.vendor
    if not item or not seller or context(seller)~=(used and "Ink" or "Equipment") then return "Move closer to seller" end
    if wallet.receipts[item.key] and Gear.uses(item)>0 then return "Already owned" end
    if item.device and (item.pos or (not item.auto and #Gear.stored()>0)) then return "Retrieve stored profiles first" end
    local w=copyWallet()
    w.receipts[item.key]="bag"
    if item.device then w.receipts[item.key.."Cap"]=tostring(item.life) end
    w.receipts[item.key.."Condition"]=used and "Used" or "New"
    w.receipts[item.key.."Life"]=tostring(used and item.usedLife or item.life)
    return Gear.payStore(w,"Gear"..i,used and item.usedPrice or item.price,not used)
end

function Gear.salePrice(item)
    local price=Gear.condition(item)=="Used" and item.usedPrice or item.price
    return math.floor((price*35+50)/100)
end

function Gear.sell(person,i)
    if not person or context(person)~="Ink" then return "Move closer to the clerk" end
    local item=Gear.items[i]
    if not item or not wallet.receipts[item.key] then return "Not owned" end
    if item.pos or wallet.receipts[item.key]~="bag" then return "Pick up first" end
    local amount=Gear.salePrice(item)
    local balance=walletCash(0)
    if not balance or balance<0 or balance+amount>999999999 then return "Cash wallet unavailable or full" end
    local w=copyWallet()
    w.receipts[item.key]=nil
    w.receipts[item.key.."Life"]=nil
    w.receipts[item.key.."Condition"]=nil
    return commit(w,"Resale"..i,0,amount*MICRO,0,balance),amount
end

function Gear.repairStatus(item)
    if not item or not wallet.receipts[item.key] then return "Not owned" end
    if item.pos or wallet.receipts[item.key]~="bag" then return "Pick up first" end
    if Gear.uses(item)>=Gear.capacity(item) then return "No repair needed" end
end

function Gear.repair(person,i)
    if not person or context(person)~="Ink" then return "Move closer to the clerk" end
    local item=Gear.items[i]
    local reason=Gear.repairStatus(item)
    if reason then return reason end
    local w=copyWallet()
    w.receipts[item.key.."Life"]=tostring(Gear.capacity(item))
    return Gear.payStore(w,"Repair"..i,item.repair)
end

function Gear.shop(t,p)
    local cast=Gear.cast
    if cast and cast:pending_count()>0 then
        local now=vise.time.clock()
        cast:tick(now-Gear.last)
        Gear.last=now
        return
    end
    if not p or t%60~=1 then return end
    local s=Gear.spot
    if Gear.vendor then
        if not vise.native.handle_valid(Gear.vendor) then
            cast:untrack(Gear.vendor)
            Gear.vendor=nil
        elseif not near(p,s,90) then
            cast:cleanup("delete")
            Gear.vendor=nil
        end
        return
    end
    if not near(p,s,65) or (cast and t%600~=1) then return end
    if near(p,s,0.85) then
        if not Gear.warned then viceNotify("Step back to meet the equipment seller") Gear.warned=true end
        return
    end
    Gear.cast=cast or Director.Director.new()
    Gear.last=vise.time.clock()
    Gear.cast:spawn_async({
        model=sellerModel,x=s[1],y=s[2],z=s[3],heading=s[4],tag="equipment",
        block_non_temp_events=true,search_radius=3,async_candidates=sellerCandidates,timeout_ms=8000,
    },function(h,err)
        if not h then log("Equipment seller unavailable "..tostring(err)) return end
        Gear.vendor=h
        native("TASK::TASK_STAND_STILL","h,i32->",h,-1)
        log("Equipment seller ready")
    end)
end

-- Preview never touches the object pool. Only confirmed saved positions may spawn.
-- A persisted pending marker prevents a crash from causing another spawn at startup.
for i,item in ipairs(Gear.all) do
    item.guard="equipmentModel"..i
    local record=vise.storage.get(item.guard)
    if record then
        local ok,value=pcall(decode,record)
        item.failed=not ok or value~="idle"
        if item.failed then log(item.name.." interrupted model request, using outline") end
    end
end

function Gear.owns(item,h)
    if type(h)~="string" or #h~=16 or not vise.native.handle_valid(h) then return false end
    local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    return type(model)=="string" and model:upper()==item.model:upper()
end

function Gear.drop(item)
    if Gear.owns(item,item.handle) then
        native("OBJECT::DELETE_OBJECT","buf->",buffer.fromstring(item.handle))
        log(item.name.." model removed")
    end
    item.handle=nil
    item.checked=nil
end

function Gear.finishModel(item,failed)
    if item.request then native("VISE::_CREATE_RELEASE","u32->b",item.request) end
    item.request,item.target,item.settle=nil,nil,nil
    item.failed=failed
    if not store(item.guard,"idle") then log("Model guard write failed") end
    if failed then log(item.name.." model unavailable, using outline") end
end

function Gear.modelTick(item,p,t)
    local now=vise.time.clock()
    local wanted=near(p,item.pos,35)
    if item.request then
        local state,h=native("VISE::_CREATE_RESULT","u32->i32,h",item.request)
        if state==1 then
            if now>item.timeout and not item.late then
                item.late=true
                log(item.name.." model delayed, retaining outline")
            end
            return
        end
        if state~=2 or not Gear.owns(item,h) then Gear.finishModel(item,true) return end
        item.handle=h
        if not wanted or item.target~=item.pos then
            Gear.drop(item)
            Gear.finishModel(item,false)
            return
        end
        local placed=item.pos
        native("ENTITY::SET_ENTITY_HEADING","h,f32->",h,placed[4])
        native("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,true)
        native("VISE::_CREATE_RELEASE","u32->b",item.request)
        item.request=nil
        item.settle=now+1
        log(item.name.." tracked model received")
        return
    end
    if item.handle then
        if not wanted then
            Gear.drop(item)
            if item.settle then Gear.finishModel(item,false) end
        elseif (item.settle and now>=item.settle) or (not item.settle and t%60==0) then
            if not Gear.owns(item,item.handle) then
                item.handle=nil
                Gear.finishModel(item,true)
            elseif item.settle then
                local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",item.handle,true)
                if not z or not near({x,y,z},item.pos,0.35) then
                    Gear.drop(item)
                    Gear.finishModel(item,true)
                else
                    item.checked=true
                    Gear.finishModel(item,false)
                    log(item.name.." model position verified")
                end
            end
        end
        return
    end
    if not wanted or item.failed or Gear.edit or screen.open or t%15~=0 then return end
    if not Gear.tracked or not store(item.guard,"pending") then item.failed=true return end
    local pos=item.pos
    item.model=Gear.placementModel(item)
    log(item.name.." requesting static model")
    local req=native("VISE::_CREATE_OBJECT_TRACKED","u64,v3,b->u32",item.model,pos[1],pos[2],pos[3],false)
    if not req or req==0 then Gear.finishModel(item,true) return end
    item.request,item.target,item.timeout,item.late=req,pos,now+8,false
end

Gear.draw=require("debug_draw")
function Gear.ready(p)
    local a,b=Gear.items[1],Gear.items[2]
    return Gear.uses(a)>0 and Gear.uses(b)>0 and near(a.pos,b.pos,1.5) and near(p,a.pos,2.8) and near(p,b.pos,2.8)
end

function Gear.outline(item,pos,preview)
    local opts={heading=math.deg(pos[4]),color=preview and "cyan" or "white",thickness=preview and 2 or 1}
    local function box(y,z,w,d,h)
        Gear.draw.box({pos[1]-math.sin(pos[4])*y,pos[2]+math.cos(pos[4])*y,pos[3]+z},{w,d,h},opts)
    end
    if item.device then
        box(0,0,0.09,0.045,0.15)
    elseif item==Gear.items[1] then
        box(0,0.012,0.38,0.26,0.024)
        box(0.12,0.14,0.38,0.018,0.24)
    else
        box(0,0.10,0.45,0.34,0.20)
        box(0,0.22,0.43,0.32,0.04)
        box(-0.20,0.045,0.27,0.12,0.02)
    end
end

function Gear.save(item,pos)
    if locked or catching or (Gear.uses(item)==0 and (pos or not item.device)) or not wallet.receipts[item.key] then return false end
    local w=copyWallet()
    if item.device then
        if pos and (not pos.site or item.pos or wallet.receipts[item.key]~="bag" or
            wallet.receipts["@stdSite"]==pos.site or wallet.receipts["@btSite"]==pos.site) then return false end
        if item.auto then w.receipts["@btRun"]=pos and "0" or nil end
        w.receipts[item.key.."Site"]=pos and pos.site or nil
        local start=now()
        local full=not item.auto and #Gear.stored()>=item.storage
        w.receipts[item.key.."Next"]=pos and not full and tostring(start+330) or nil
        w.receipts[item.key.."Placed"]=pos and tostring(start) or nil
        w.receipts[item.key.."Checks"]=nil
    end
    w.receipts[item.key]=pos and table.concat(pos,",") or "bag"
    if not put(w) then return false end
    wallet,bag=w,w.bag
    item.pos=pos
    return true
end

function Gear.pickupAll(at)
    if locked or catching or not at or Gear.laptop()~=at then return false end
    local w=copyWallet()
    for _,item in ipairs(Gear.items) do
        if item.pos then
            if not w.receipts[item.key] then return false end
            w.receipts[item.key]="bag"
        end
    end
    -- Commit all placements together before removing any tracked objects.
    if not put(w) then return false end
    wallet,bag=w,w.bag
    for _,item in ipairs(Gear.items) do
        if item.pos then
            item.pos=nil
            Gear.drop(item)
            if not item.request then Gear.finishModel(item,false) end
        end
    end
    screen.dirty=true
    Motion.handle(at,false)
    return true
end

function Gear.lockMessage()
    if CashBridge.pending then return "Confirming payment - please wait" end
    if locked then return "Payment needs review - do not retry" end
    if catching then return "Updating market - please wait" end
    return "Storage busy"
end
function Gear.select(i)
    if locked or catching then viceNotify(Gear.lockMessage()) return end
    local item=Gear.all[i]
    local p,me=player()
    if not p or not wallet.receipts[item.key] then return end
    if item.device then
        if item.pos then
            if Gear.captureDue(item,now(),math.random)==false then viceNotify("Storage busy") return end
            local due=tonumber(wallet.receipts[item.key.."Next"])
            if due and due<=now() then viceNotify("Syncing skimmer") return end
        end
        if not wallet.receipts[item.key] then return end
        if not item.pos and not item.auto and #Gear.stored()>0 then
            if Gear.uses(item)==0 then viceNotify("Retrieve stored profiles at your laptop") return end
            if #Gear.stored()>=item.storage then viceNotify("Storage full | Transfer profiles at your laptop to resume captures") end
        end
        if not item.pos and Gear.uses(item)==0 then viceNotify("Replace broken skimmer at Equipment Plug") return end
    elseif Gear.uses(item)==0 then viceNotify("Repair "..item.name.." at an electronics store") return end
    if item.pos then
        if not near(p,item.pos,2.8) then viceNotify("Move closer to "..item.name) return end
        local at=item.pos
        if not Gear.save(item,nil) then viceNotify("Storage busy") return end
        Gear.drop(item)
        if not item.request then Gear.finishModel(item,false) end
        screen.dirty=true
        Motion.handle(at,false)
        viceNotify(item.name.." picked up")
        return
    end
    local yaw=native("ENTITY::GET_ENTITY_HEADING","h->f32",me)
    if not yaw then viceNotify("Placement unavailable") return end
    local x,y,z=p[1]-1.3*math.sin(yaw),p[2]+1.3*math.cos(yaw),p[3]
    local handset=screen.open and me or nil
    closePhone()
    log("Outline placement selected "..item.name)
    Gear.edit={owner=handset,handset=handset,item=item,pos={x,y,z,yaw},yaw=yaw,other=Gear.items[3-i] or {},next=vise.time.clock()+0.4}
end

function Gear.cancel(message)
    Gear.edit=nil
    viceNotify(message)
end

-- VODKA native_actions maps wheel up/down to PREV/NEXT on foot.
Gear.wheelUp,Gear.wheelDown=0xCC1075A7,0xFD0F0C2C
function Gear.capture()
    if not Gear.controls then
        Gear.controls={Gear.wheelUp,Gear.wheelDown}
        for _,name in ipairs({"INPUT_ATTACK","INPUT_AIM","INPUT_MELEE_ATTACK","INPUT_MELEE_ATTACK_LIGHT","INPUT_MELEE_ATTACK_HEAVY"}) do
            table.insert(Gear.controls,vise.joaat(name))
        end
    end
    for _,hash in ipairs(Gear.controls) do
        native("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,hash,false)
    end
end

-- Use the camera crosshair. Accept a completed, nearby upward-facing hit only.
function Gear.surface(p,me,yaw,device)
    local x,y,z=native("CAMERA::GET_GAMEPLAY_CAM_COORD","->v3")
    local pitch,_,heading=native("CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
    if not z or not heading or not me then return end
    local d=12*math.cos(pitch)
    local id=native("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE","v3,v3,i32,h,i32->i32",
        x,y,z,x-d*math.sin(heading),y+d*math.cos(heading),z+12*math.sin(pitch),-1,me,7)
    if not id or id==0 then return end
    local hit,at,normal,entity=buffer.create(16),buffer.create(16),buffer.create(16),buffer.create(16)
    local done=native("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",id,hit,at,normal,entity,false)
    if done~=2 or buffer.readi32(hit,0)==0 or (not device and not (buffer.readf32(normal,8)>=0.9)) then return end
    local target={buffer.readf32(at,0),buffer.readf32(at,4),buffer.readf32(at,8),yaw}
    if device then return Gear.mount(p,target,normal,entity,yaw) end
    if near(p,target,3.9) then return target end
end

function Gear.blockPhone()
    for _,name in ipairs({"INPUT_PHONE","INPUT_CELLPHONE_SELECT"}) do
        native("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,vise.joaat(name),false)
    end
end

-- VODKA emits a held pulse per notch. Sample it before suppressing weapon changes.
function Gear.readWheel(hash)
    return native("PAD::IS_CONTROL_JUST_PRESSED","i32,u32->b",0,hash)
        or native("PAD::IS_CONTROL_PRESSED","i32,u32->b",0,hash)
        or (native("PAD::GET_CONTROL_UNBOUND_NORMAL","i32,u32->f32",0,hash) or 0)>0.5
end

function Gear.spotted(p,me)
    if not Gear.observed(p,me) then return false end
    requestWanted("Skimmer spotted",2)
    Gear.cancel("Spotted | Skimmer returned")
    return true
end

function Gear.tick(t)
    if Gear.quietUntil and vise.time.clock()<Gear.quietUntil then Gear.blockPhone() end
    if Gear.releaseMouse and not Gear.edit then
        Gear.capture()
        Gear.releaseMouse=vise.input.is_key_down(1) or vise.input.is_key_down(2)
    end
    local e=Gear.edit
    if Gear.tracked==nil then
        Gear.tracked=true
        for _,name in ipairs({"VISE::_CREATE_OBJECT_TRACKED","VISE::_CREATE_RESULT","VISE::_CREATE_RELEASE"}) do
            local ok,id=pcall(vise.native.resolve,name)
            if not ok or not id then Gear.tracked=false end
        end
        log("Tracked equipment API "..tostring(Gear.tracked))
    end
    local active=false
    for i=3,4 do
        local item=Gear.all[i]
        if item.pos or item.request then
            active=true
            if t%30==0 then Gear.captureDue(item,now(),math.random) end
        end
    end
    if not e and not active and not Gear.items[1].request and not Gear.items[2].request and not Gear.items[1].pos and not Gear.items[2].pos and t%60~=1
        and not (Gear.cast and Gear.cast:pending_count()>0) then return end
    local p,me=player()
    Gear.shop(t,p)
    for _,item in ipairs(Gear.all) do
        Gear.modelTick(item,p,t)
        if not item.checked and near(p,item.pos,8) then Gear.outline(item,item.pos,false) end
    end
    if not e then return end
    local now=vise.time.clock()
    local down=vise.input.is_key_down
    if not p or (not e.handset and not e.waitBack and down(0x08)) then Gear.cancel("Placement cancelled") return end
    if not down(0x0D) and not down(0x55) then e.released=true end
    -- Let the home controller close its own handset. Never tear down its task.
    if e.owner then
        if me~=e.owner then Gear.cancel("Placement cancelled") return end
        local state=native("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED","h->i32",me)
        if state==7 then Gear.quietUntil=nil Gear.cancel("Placement cancelled") return end
        Gear.blockPhone()
        Gear.quietUntil=now+0.45
        if state~=-1 then
            e.lowered=nil
            if e.started or down(2) or now>e.next+8 then Gear.cancel("Placement cancelled") return end
            e.manual=true
            return
        end
        e.lowered=e.lowered or now
        if now-e.lowered<0.25 then return end
        if e.handset then
            e.handset=nil
            e.waitBack=down(0x08)
            log("Placement phone lowered")
        end
    end
    if not down(0x08) then e.waitBack=false end
    local up,dn=Gear.readWheel(Gear.wheelUp),Gear.readWheel(Gear.wheelDown)
    local direction=(up and 1 or 0)-(dn and 1 or 0)
    local turn=direction~=e.lastWheel and direction or 0
    e.lastWheel=direction
    Gear.capture()
    Gear.releaseMouse=true
    if not down(1) and not down(2) then e.mouseReady=true end
    if now<e.next then return end
    if not e.started then
        e.started=true
        log("Mouse preview active "..e.item.name)
    end
    if e.mouseReady and down(2) then Gear.cancel("Placement cancelled") return end
    if turn~=0 then log("Placement wheel "..turn)
    elseif e.released and now>=(e.keyTime or 0) then
        turn=(down(0x4F) and 1 or 0)-(down(0x55) and 1 or 0)
        if turn~=0 then e.keyTime=now+0.16 log("Placement key rotation "..turn) end
    end
    e.yaw=(e.yaw+turn*math.pi/12)%(2*math.pi)
    local confirm=(down(1) and e.mouseReady) or (down(0x0D) and e.released)
    if confirm or now>=(e.probeTime or 0) then
        e.probeTime=now+1/30
        local hit=Gear.surface(p,me,e.yaw,e.item.device)
        e.valid=hit~=nil
        if hit then e.pos=hit end
    end
    if confirm then e.mouseReady=false e.released=false end
    if not e.valid or not near(p,e.pos,3.9) then return end
    e.pos[4]=e.yaw
    Gear.outline(e.item,e.pos,true)
    if confirm then
        if e.item.device and Gear.spotted(p,me) then return end
        if not Gear.save(e.item,e.pos) then Gear.cancel(Gear.lockMessage()) return end
        Motion.handle(e.pos,true,e.item.device)
        log("Outline placed "..e.item.name)
        Gear.edit=nil
        viceNotify(e.item.device and e.pos.site:sub(1,4)=="atm," and "Skimmer placed | Pick up from phone inventory"
            or not e.item.device and Gear.ready(p) and "Workstation ready" or e.item.name.." placed")
    end
end

function Gear.hud()
    local e=Gear.edit
    local ui=vise.ui
    local w,h=ui.viewport_size()
    local label=e.item.name
    if e.handset then label=e.manual and "Backspace to lower phone" or "Closing phone..."
    elseif e.started then
        ui.draw_rect(w/2-2,h/2-2,4,4,1,1,1,1,2)
        label..=string.format("   %d deg",math.floor(math.deg(e.yaw)+0.5)%360)
        if not e.valid then label..=e.item.device and "   Aim at an unused ATM, pump or register" or "   Aim at a nearby flat surface" end
    end
    local a,b=e.pos,e.other.pos
    if b and e.valid then
        local d=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
        label..=string.format("   %.2f m   %s",d,d<=1.5 and "In range" or "Move within 1.5 m")
    end
    for i,line in ipairs({label,"Mouse aim   U/O rotate   Left click place   Right click cancel"}) do
        local width,height=ui.measure_text(line)
        local x,y=(w-width)/2,h*0.08+(i-1)*(height+8)
        ui.draw_rect(x-10,y-4,width+20,height+8,0,0,0,0.8,2)
        ui.draw_text(x,y,line,1,1,1,1)
    end
end
function Gear.cleanup()
    for _,item in ipairs(Gear.all) do
        if item.icon then removeMarker(item.icon) end
        if item.request then
            local state,h=native("VISE::_CREATE_RESULT","u32->i32,h",item.request)
            if state==1 then
                -- Releasing pending work cannot cancel creation. Do not auto-duplicate on reload.
                native("VISE::_CREATE_RELEASE","u32->b",item.request)
                item.request=nil
            elseif state==2 then item.handle=h end
        end
        Gear.drop(item)
        if item.request or item.settle then Gear.finishModel(item,false) end
    end
    if Gear.cast then Gear.cast:cleanup("delete") end
end

local function act(cmd,tick,delta)
    local page=screen.page
    local i=screen.row
    screen.dirty=true
    if cmd=="back" then
        if page=="owned" then
            navigate("inventory")
            screen.row=table.find(inventoryRows(),screen.tier) or 1
        elseif page=="market" or page=="inventory" then closePhone()
        elseif page=="history" then navigate("portfolio")
        else navigate("market") end
        return
    end
    if page=="entry" and cmd~="select" then
        local fine=cmd=="tab"
        local direction=fine and delta or (cmd=="up" and 1 or -1)
        local step=screen.side=="USD" and 10 or 10000
        local change=direction*step*(fine and 1 or 10)
        local n=screen.units
        if change>0 and n==(screen.side=="USD" and 1 or cfg.minimum) then n=0 end
        setAmount(n+change)
        return
    end
    if cmd=="tab" then
        local destination=delta<0 and "inventory" or "market"
        if screen.page==destination then return end
        navigate(destination)
        log(screen.page.." tab")
        return
    end
    if page=="owned" and cmd=="select" then return end
    if cmd~="select" then
        local count=({market=7,quick=#presets+1,history=#wallet.history,news=#market.news})[page] or 1
        if page=="inventory" then count=#inventoryRows()
        elseif page=="owned" then count=#inventoryRows(screen.tier) end
        if count==0 then return end
        screen.row=(i-1+(cmd=="up" and -1 or 1))%math.max(1,count)+1
        screen.status=(page=="quick" and presets[screen.row]) and "A Buy   B Back" or "A Select   B Back"
        return
    end
    if page=="market" then
        if i==1 then navigate("quick","A Buy   B Back")
        elseif i==2 then screen.frame=screen.frame%9+1 log("Chart "..labels[screen.frame])
        elseif i>=5 then navigate(({"portfolio","stats","news"})[i-4],"B Back")
        elseif i==4 then
            local o,why=quote("All","")
            if o then tradeNow(o)
            else notify(why) end
        else
            enterAmount("Sell")
        end
    elseif page=="quick" then
        if presets[i] then
            local o,why=quote("USD",tostring(presets[i]))
            if not o then notify(why) return end
            tradeNow(o)
        else
            enterAmount("USD")
        end
    elseif page=="portfolio" then navigate("history","B Back")
    elseif page=="entry" then
        local o,why=quote(screen.side,screen.amount)
        if not o then notify(why) return end
        tradeNow(o)
    elseif page=="inventory" then
        local tier=inventoryRows()[i]
        if not tier then return end
        if tier=="wifi" then
            viceNotify(Gear.wifi()>0 and "Wi-Fi adapter equipped for laptop purchases" or "Wi-Fi adapter: Electronics $75 / Equipment Plug $100")
            return
        end
        if tier==0 or tier=="blanks" or tier=="stock" then return end
        if type(tier)=="number" and tier<0 then Gear.select(-tier) return end
        screen.tier=tier
        navigate("owned","Up/down details   B Back")
    end
end
local function phoneTick(now)
    screen.now=now
    -- The native phone clears our claim on close or a home grid rebuild.
    -- Check before repairing the display or accepting another purchase.
    if screen.claim and type(vise.gameui.phone.screen_state)=="function" then
        local ok,state=pcall(vise.gameui.phone.screen_state)
        if ok and type(state)=="table" then
            if state.home_active==false or (state.overlay_token~=nil and state.overlay_token~=screen.claim) then
                log("Native phone reclaimed display")
                closePhone()
                return
            end
        end
    end
    if screen.failed then log("Phone HUD failed "..screen.failed) closePhone() return end
    local ped=native("PLAYER::PLAYER_PED_ID","->h")
    if not ped then closePhone() return end
    local state=native("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED","h->i32",ped)
    if state~=screen.state then
        screen.state=state
        log("Handset state "..tostring(state))
    end
    local foot=native("PED::IS_PED_ON_FOOT","h->b",ped)
    local away=state==-1 and not (foot==false and native("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK","h,b->b",ped,false))
    screen.away=away and (screen.away or 0)+1 or 0
    if screen.away>=3 and now-screen.start>25 then
        closePhone() return
    end
    if away or (screen.glass and state~=9) then screen.readyAt=nil return end
    if screen.glass and screen.rt then
        assert(vise.native.handle_valid(screen.entity),"handset removed")
        local current=native("HUD::_GET_ENTITY_RENDER_TARGET_ID","h,i32->i32",screen.entity,0)
        assert(current==screen.rt or current==screen.original or current==0,"phone changed")
    end
    local input=vise.input
    if screen.glass and input.just_pressed("F7") then
        Phone.detach()
        screen.glass=false
        screen.readyAt=nil
        screen.awaitRelease=true
        log("Overlay fallback requested")
    end
    local function hit(k,p,alt)
        return input.just_pressed(k) or input.pad_just_pressed(p) or input.is_key_down(alt) and not screen.keys[alt]
    end
    screen.keys=screen.keys or {}
    local held=(input.pad_is_down and input.pad_is_down("A")) or input.is_key_down(0x55) or input.is_key_down(0x0D)
    local accept=hit("ENTER","A",0x55)
    -- Drain native Select echoes while painting, including the opening press.
    local seconds=vise.time.clock()
    if seconds<screen.nextSelect and (accept or held) then
        screen.awaitRelease=true
    end
    if screen.awaitRelease then
        if screen.readyAt and not held and not accept then
            screen.awaitRelease=false
        end
        accept=false
    end
    -- Leave the native handset up. Home takes priority over a pending Select.
    if input.just_pressed("R") or (input.is_key_down(0x52) and not screen.keys[0x52]) then
        closePhone()
        log("Home requested, phone display released")
        return
    end
    if hit("BACKSPACE","B",0x08) then act("back",now)
    elseif screen.page=="entry" and screen.side~="Sell" and hit("X","X",0x58) then
        enterAmount(screen.side=="USD" and "BKC" or "USD")
    elseif screen.page~="entry" and (input.just_pressed("1") or input.is_key_down(0x31) and not screen.keys[0x31]) then act("tab",now,-1)
    elseif screen.page~="entry" and (input.just_pressed("2") or input.is_key_down(0x32) and not screen.keys[0x32]) then act("tab",now,1)
    elseif hit("LEFT","DPAD_LEFT",0x4A) then act("tab",now,-1)
    elseif hit("RIGHT","DPAD_RIGHT",0x4C) then act("tab",now,1)
    elseif hit("UP","DPAD_UP",0x49) then act("up",now)
    elseif hit("DOWN","DPAD_DOWN",0x4B) then act("down",now)
    elseif accept and screen.readyAt and now-screen.readyAt<=3 and seconds>=screen.nextSelect then
        screen.nextSelect=seconds+SELECT_DELAY
        screen.awaitRelease=true
        act("select",now)
    end
    for _,k in ipairs({0x31,0x32,0x55,0x08,0x52,0x58,0x4A,0x4C,0x49,0x4B}) do screen.keys[k]=input.is_key_down(k) end
    if screen.open then paint(now,ped) end
end

local function icon()
    local p=buffer.create(64*64*4)
    local glyph={"01111","10000","10000","01110","00001","00001","11110"}
    for y=0,63 do
        for x=0,63 do
            local r=(x-31.5)^2+(y-31.5)^2
            local gx,gy=math.floor((x-20)/5)+1,math.floor((y-14)/5)+1
            local ink=glyph[gy] and gx>0 and string.sub(glyph[gy],gx,gx)=="1"
            local color=if r>990 then 0 elseif r>780 or ink then 0xffffabdb else 0xff541333
            buffer.writeu32(p,(y*64+x)*4,color)
        end
    end
    return vise.gameui.picture_rgba("tl_sv_icon",64,64,p)
end
local apps={
    {key="tl_scammingvice",label="ScammingVice"},
}
local function registerApps(g)
    for _,app in ipairs(apps) do
        if not app.tile then
            app.pic=app.pic or icon()
            if app.pic then
                local n,why=g.phone.app_add(app.key,app.label,app.pic)
                if type(n)=="number" then app.tile=n log("Tile registered "..app.label)
                else log("Tile waiting "..app.label.." "..tostring(why)) end
            end
        end
    end
end
local mode,prompt,menuPerson
local tick=0
local promptId,anchor
function Gear.laptop()
    local a=Gear.items[1]
    local receipt=wallet.receipts[a.key]
    if not locked and not catching and receipt and receipt~="bag" and Gear.uses(a)>0
        and a.pos and near(player(),a.pos,2.8) then return a.pos end
end
Gear.rootLabels={Laptop="USE LAPTOP",Ink="ELECTRONICS & REPAIRS",Equipment="BUY EQUIPMENT",
    Dealer="SCAMMER PLUG",Cash="CASH CHECKS",Staff="CASH CHECKS"}
function Gear.projectRoot(action,target)
    Gear.rootX=nil
    if not Gear.rootLabels[action] or Gear.rootFailed then return end
    local x,y,z
    if action=="Laptop" then x,y,z=target[1],target[2],target[3]
    else x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",target,true) end
    if not z then return end
    local a=Gear.atm
    local visible=native("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",
        x,y,z+0.55,a.screenX,a.screenY)
    if visible and not native("CAMERA::IS_CINEMATIC_CAM_RENDERING","->b") then
        local sx,sy=buffer.readf32(a.screenX,0),buffer.readf32(a.screenY,0)
        if sx>=0 and sx<=1 and sy>=0 and sy<=1 then Gear.rootX,Gear.rootY=sx,sy end
    end
    return visible~=nil
end
local function clearPrompt()
    Gear.rootX=nil
    if promptId and promptId~=Gear.rootLabels then Prompt.remove(promptId) end
    promptId,anchor=nil,nil
end
local function updatePrompt(action,target)
    local label=action=="Laptop" and "Use Laptop" or action=="Skimmer" and "Pick Up Skimmer" or action=="Mailbox" and "Search Mailbox" or nil
    if Gear.laptopLabel~=label then clearPrompt() Gear.laptopLabel=label end
    if anchor~=target or prompt~=action or (promptId and promptId~=Gear.rootLabels and not Prompt.exists(promptId)) then clearPrompt() end
    prompt=action
    if not target or promptId then return end
    local id
    if Gear.projectRoot(action,target) then
        promptId,anchor=Gear.rootLabels,target
        log(action.." menu prompt active")
        return
    elseif label then
        id=Prompt.at(target[1],target[2],target[3]+0.55,label)
    else
        id=Prompt.on(target,action=="Ink" and "Electronics & Repairs" or action=="Equipment" and "Buy Equipment" or action=="Dealer" and "Scammer Plug" or "Cash Checks",0,0,0.55)
    end
    if type(id)=="number" then
        promptId,anchor=id,target
        log(action.." prompt active")
        if action=="Cash" then
            local ok,guards=pcall(eligibleGuards,target,action)
            if ok and guards then log("Bank guard detection only: "..#guards) end
        end
    end
end
-- Native lists allow 12 rows. Show only owned items, eight per page.
local choices,pageStart={},1
local nextMenu
-- Give adjacent native lists different label slots. Restore the helper pool
-- immediately after open so vendors and other callers keep their usual labels.
function Gear.showList(rows,options,offset)
    local pool=List.LABEL_POOL
    if not pool or #pool==0 then return List.open(rows,options) end
    local labels={}
    for i=1,#pool do labels[i]=pool[1+(i-1+offset)%#pool] end
    List.LABEL_POOL=labels
    local ok,opened,why=pcall(List.open,rows,options)
    List.LABEL_POOL=pool
    if not ok then return false,tostring(opened) end
    return opened,why
end
-- Store navigation only. Rebuild rows and quotes on every reopen.
function Gear.rememberBranch(row)
    if mode~="Category" and mode~="Club" and mode~="Print" then return end
    if Gear.backtracking or not Gear.clubDesk then return end
    Gear.lastBranch={
        at=vise.time.clock(),desk=Gear.clubDesk,action=mode,card=Gear.cardMode,
        from=mode=="Category" and Gear.categoryFrom or nil,
        start=mode=="Club" and Gear.clubTier or (mode=="Print" and pageStart or nil),
        highlight=row or (List.highlighted and List.highlighted()) or 1
    }
end
function Gear.branchEvent(event,row)
    if event=="picked" then Gear.backtracking=false end
    Gear.rememberBranch(row)
    if event=="back" then Gear.backtracking=true end
end
function Gear.restoreBranch(at)
    local last=Gear.lastBranch
    Gear.backtracking=false
    if not last or not at or last.desk~=at or Gear.laptop()~=at then return false end
    local age=vise.time.clock()-last.at
    if age<0 or age>=15 then Gear.lastBranch=nil return false end
    if (last.action=="Print" or last.from=="Print") and not desk(player()) then
        Gear.lastBranch=nil
        return false
    end
    Gear.clubDesk=at
    Gear.cardMode=last.card
    nextMenu={desk=at,action=last.action,from=last.from,start=last.start,highlight=last.highlight}
    log("Laptop resume "..last.action.." row="..last.highlight)
    return true
end
function Gear.resumeLaptop(at)
    if at and not locked and Gear.laptop()==at then
        nextMenu={action="Laptop",desk=at}
    end
end
-- Keep the laptop list independent of the printer and phone input.
function Gear.clubOpen(at,tier,highlight)
    if not at or Gear.laptop()~=at then return end
    local rows={}
    choices={}
    Gear.quotes={}
    if tier then
        for i=1,7 do
            local id=(tier-1)*7+i
            local p=profiles[id]
            local price=infoPrice(id)
            local owned=(Gear.cardMode and Gear.card(id)~=0) or (not Gear.cardMode and unavailable(id))
            Gear.quotes[id]=price
            choices[i]=id
            rows[i]={text=p.name.." | $"..(Gear.cardMode and (owned and math.abs(Gear.card(id)) or Gear.cardValue(p.amount)) or p.amount).." | "..(owned and "Owned" or fmt(price).." BKC"),enabled=not owned}
        end
    else
        for i,t in ipairs(levels) do
            choices[i]=i
            rows[i]={text=t[1]..(Gear.cardMode and " | Cloned Cards" or " | Checks $"..t[4].."-"..t[5]),enabled=true}
        end
    end
    local opened,why=Gear.showList(rows,{stay_open=true,highlight=highlight or 1},tier and 8 or 3)
    if opened then
        mode="Club"
        Gear.clubDesk, Gear.clubTier=at,tier
        Gear.clubReady=vise.time.clock()+(tier and .45 or 0)
        log("Laptop Brians Club "..(tier and levels[tier][1] or "tiers"))
    else
        log("Laptop menu unavailable "..tostring(why))
    end
end
function Gear.clubUpdate()
    local at,tier=Gear.clubDesk,Gear.clubTier
    if not at or Gear.laptop()~=at then List.close() mode=nil return end
    local event,i=List.update()
    Gear.branchEvent(event,i)
    if event=="back" or not List.is_open() then
        mode=nil
        if event=="back" then
            if tier then nextMenu={action="Club",desk=at,highlight=tier}
            else nextMenu={action="Category",desk=at,from="Club",highlight=Gear.cardMode and 2 or 1} end
        end
        return
    end
    if event~="picked" or not choices[i] or vise.time.clock()<Gear.clubReady then return end
    local id=choices[i]
    if not tier or infoPrice(id)>Gear.quotes[id] then
        if tier then viceNotify("BKC price changed. Prices refreshed.") end
        List.close()
        mode=nil
        nextMenu={action="Club",desk=at,start=tier or id,highlight=tier and i or 1}
        return
    end
    if (Gear.cardMode and Gear.card(id)~=0) or (not Gear.cardMode and unavailable(id)) then List.set_enabled(i,false) return end
    Gear.clubReady=vise.time.clock()+1
    local result=trade(Gear.cardMode and "CardInfo" or "Info",id,at)
    if result=="Done" then
        List.close()
        mode=nil
        nextMenu={action="Club",desk=at,start=tier,highlight=i}
        if Gear.wifi()==0 then
            viceNotify("Profile purchased. Wi-Fi adapter worn out")
            return
        end
    end
    if Gear.cardMode then
        if result~="Done" then Gear.atm.tip(result) end
        return
    end
    viceNotify(result=="Done" and "Profile purchased: "..profiles[id].name or result)
end
function Gear.wifiRow(rows,action)
    local wifiOwned=Gear.wifi()>0
    table.insert(rows,{text="Wi-Fi adapter  |  "..(wifiOwned and "Owned" or "$"..Gear.wifiPrice[action]..(action=="Equipment" and " cash" or "")),enabled=not wifiOwned})
    table.insert(choices,0)
end
function Gear.openLaptop(at,from)
    if not at or Gear.laptop()~=at then return end
    Gear.cardMode=false
    local rows,actions={},{}
    local highlight=1
    local function add(text,action)
        table.insert(rows,{text=text,enabled=true})
        table.insert(actions,action)
        if action==from then highlight=#rows end
    end
    add("Brians Club","Club")
    if desk(player()) then add("Print Products","Print") end
    if wallet.receipts["@std"]=="bag" and #Gear.stored()>0 then
        add("Retrieve Card Info | "..#Gear.stored().." stored","Transfer")
    end
    add("Pick Up Equipment","Pickup")
    if Gear.showList(rows,{stay_open=true,highlight=highlight},0) then
        mode,menuPerson="Laptop",nil
        Gear.clubDesk,Gear.clubTier,Gear.laptopActions=at,nil,actions
        choices={}
        log("Use Laptop menu "..table.concat(actions,",").." row="..highlight)
    end
end
function Gear.laptopUpdate()
    local at=Gear.clubDesk
    if not at or Gear.laptop()~=at then List.close() mode=nil return end
    local event,i=List.update()
    if event=="back" or not List.is_open() then mode=nil return end
    local action=Gear.laptopActions[i]
    if event~="picked" or not action then return end
    Gear.lastBranch,Gear.backtracking=nil,false
    log("Laptop selected row="..i.." action="..action)
    List.close()
    mode=nil
    if action=="Transfer" then
        viceNotify(Gear.transfer())
        nextMenu={action="Laptop",desk=at,from="Transfer"}
        return
    end
    if action=="Pickup" then
        Gear.clubDesk=nil
        if Gear.pickupAll(at) then
            clearPrompt()
            prompt=nil
            viceNotify("Equipment returned to Inventory")
        else
            viceNotify("Storage busy")
            Gear.resumeLaptop(at)
        end
        return
    end
    if action=="Print" and not desk(player()) then viceNotify("Printer unavailable") Gear.resumeLaptop(at) return end
    nextMenu={action="Category",from=action,desk=at}
end
function Gear.category(pending)
    local info=pending.from=="Club"
    local rows={{text=info and "Check Information" or "Print Checks",enabled=true},
        {text=info and "Card Information" or "Print Cards",enabled=true}}
    if Gear.showList(rows,{stay_open=true,highlight=pending.highlight or 1},10) then
        mode,Gear.categoryFrom,Gear.clubDesk="Category",pending.from,pending.desk
    end
end
function Gear.categoryUpdate()
    local at=Gear.clubDesk
    if not at or Gear.laptop()~=at then List.close() mode=nil return end
    local event,i=List.update()
    Gear.branchEvent(event,i)
    if event=="picked" and (i==1 or i==2) then
        Gear.cardMode=i==2
        nextMenu={action=Gear.categoryFrom,desk=at}
    elseif event=="back" then
        Gear.cardMode=false
        nextMenu={action="Laptop",desk=at,from=Gear.categoryFrom}
    elseif List.is_open() then return end
    List.close()
    mode=nil
end
function Gear.dealerOpen(person,tier,highlight,product)
    if not person or context(person)~="Dealer" then return end
    Motion.warmReach()
    local rows,ids={},{}
    if not product then
        rows={{text="Buy Printed Checks",enabled=true},{text="Buy Cloned Cards",enabled=true}}
        ids={1,2}
    elseif tier then
        for id,item in ipairs(profiles) do
            if item.tier==tier and not Gear.dealerOwned(id,product) then
                table.insert(ids,id)
                table.insert(rows,{text=item.name.."  |  $"..(product==2 and Gear.cardValue(item.amount) or item.amount).."  |  Pay $"..sellerPrice(id,product==2).." cash",enabled=true})
            end
        end
        if #rows==0 then
            viceNotify("Sold out in this tier")
            return Gear.dealerOpen(person,nil,tier,product)
        end
    else
        for index,level in ipairs(levels) do
            local count=0
            for id,item in ipairs(profiles) do
                if item.tier==index and not Gear.dealerOwned(id,product) then count+=1 end
            end
            rows[index]={text=level[1].."  |  "..(count==0 and "Sold out" or count.." available"),enabled=count>0}
            ids[index]=index
        end
    end
    if Gear.showList(rows,{stay_open=true,highlight=highlight or 1},tier and 5 or 0) then
        mode,menuPerson,choices,Gear.dealerTier="Dealer",person,ids,tier
        Gear.dealerProduct=product
        log("Scammer Plug "..(product==2 and "cards" or product and "checks" or "products"))
    end
end
local function offer(start,action,person,highlight)
    action=action or prompt
    if action=="Dealer" then Gear.dealerOpen(person,start,nil,start and 1) return end
    if action=="Ink" then
        Motion.warmReach()
        local rows={}
        choices={}
        local function add(text,id,enabled)
            table.insert(rows,{text=text,enabled=enabled})
            table.insert(choices,id)
        end
        if start==1 then
            for _,n in ipairs({1,5}) do
                add("Ink x"..n.."  |  "..(n*Gear.printsPerCartridge).." prints  |  $"..n*Gear.inkPrice,n,true)
            end
            Gear.wifiRow(rows,action)
        elseif start then
            for i,item in ipairs(Gear.items) do
                local owned=wallet.receipts[item.key]
                if start==2 then
                    local usable=owned and Gear.uses(item)>0
                    add("Used "..item.name.."  |  "..(usable and "Owned" or "$"..item.usedPrice),i,not usable)
                elseif owned and start==3 then
                    local reason=Gear.repairStatus(item)
                    add(item.name.."  |  "..(reason or "$"..item.repair),i,not reason)
                elseif owned and start==4 then
                    local ready=not item.pos and owned=="bag"
                    local quote=ready and ("$"..Gear.salePrice(item).." cash") or "Pick up first"
                    add(Gear.condition(item).." "..item.name.."  |  "..quote,i,ready)
                end
            end
            if #rows==0 then return offer(nil,action,person,start) end
        else
            local owned=false
            for _,item in ipairs(Gear.items) do
                if wallet.receipts[item.key] then owned=true break end
            end
            add("Buy Supplies",1,true)
            add("Buy Used Equipment",2,true)
            add("Repair Equipment",3,owned)
            add("Sell Equipment",4,owned)
        end
        if Gear.showList(rows,{stay_open=true,highlight=highlight or 1},start and 5 or 0) then
            mode,menuPerson,Gear.shopSection=action,person,start
        end
        return
    end
    if action=="CardStore" or action=="CheckStore" then
        local card=action=="CardStore"
        local name=card and "Card" or "Check"
        choices={1,Gear.blankPack}
        local rows={}
        for i,count in ipairs(choices) do
            local cost=tostring(Gear.supplyPrice(count,card)):gsub("^(%d+)(%d%d%d)$","%1,%2")
            rows[i]={text="Buy "..count.." Blank "..name..(count==1 and "" or "s").."  |  $"..cost..(count>1 and "  |  Save $100" or ""),enabled=true}
        end
        if Gear.showList(rows,{stay_open=true},7) then mode,menuPerson=action,person end
        return
    end
    if action=="Equipment" then
        Motion.warmReach()
        local rows={}
        choices={}
        for i,item in ipairs(Gear.items) do
            local broken=Gear.uses(item)==0
            local owned=wallet.receipts[item.key] and not broken
            rows[i]={text=(broken and "Replace " or "").."New "..item.name..(owned and "  |  Owned" or "  |  $"..item.price.." cash"),enabled=not owned}
            choices[i]=i
        end
        Gear.wifiRow(rows,action)
        table.insert(rows,{text="Buy Blank Cards",enabled=true})
        table.insert(choices,100)
        table.insert(rows,{text="Buy Blank Checks",enabled=true})
        table.insert(choices,101)
        for i=3,4 do
            local item=Gear.all[i]
            local owned=wallet.receipts[item.key] and (Gear.uses(item)>0 or item.pos or (not item.auto and #Gear.stored()>0))
            table.insert(rows,{text=item.name..(owned and " | Owned" or " | $"..item.price.." cash"),enabled=not owned})
            table.insert(choices,i)
        end
        if List.open(rows,{stay_open=true}) then mode,menuPerson=action,person end
        return
    end
    local ids={}
    local oversized=false
    local printCard=action=="Print" and Gear.cardMode
    for id,item in ipairs(printCard and Gear.cardProfiles or profiles) do
        if (printCard and Gear.card(id)<0) or (not printCard and bag[id+(action=="Print" and 1 or 36)]>0) then
            if action=="Staff" and item.amount>STAFF_LIMIT then oversized=true
            else table.insert(ids,id) end
        end
    end
    if #ids==0 then
        if action=="Print" then nextMenu={action="Category",desk=Gear.clubDesk,from="Print",highlight=Gear.cardMode and 2 or 1} end
        if action=="Print" and Gear.cardMode then Gear.atm.tip("No card information to print") return end
        viceNotify(oversized and "Staff limit $1,000 per check" or action=="Print" and "No info to print" or "No checks to cash")
        return
    end
    pageStart=math.min(start or 1,1+8*floor((#ids-1)/8))
    choices={}
    local rows={}
    for j=pageStart,math.min(pageStart+7,#ids) do
        local id=ids[j]
        local p=Gear.cardProfiles[id]
        table.insert(choices,id)
        local label=(action=="Staff" and "Cash" or action).." "..p.name.." $"..(action=="Print" and Gear.cardMode and -Gear.card(id) or p.amount)
        table.insert(rows,{text=label,enabled=true})
    end
    if pageStart>1 then table.insert(choices,-8) table.insert(rows,{text="Previous",enabled=true}) end
    if pageStart+7<#ids then table.insert(choices,-9) table.insert(rows,{text="Next",enabled=true}) end
    local opened
    if action=="Print" then
        opened=Gear.showList(rows,{stay_open=false,highlight=math.clamp(highlight or 1,1,#rows)},3)
    else
        opened=List.open(rows,{stay_open=false})
    end
    if opened then mode,menuPerson=action,person log(action.." menu") end
end
-- The native open call does not acknowledge visibility. Allow the prior
-- list to close and drain keyboard/controller holds before lending labels.
function Gear.menuHeld()
    if vise.input.is_key_down(0x0D) or vise.input.is_key_down(0x08) then return true end
    Gear.acceptControl=Gear.acceptControl or vise.joaat("INPUT_GAME_MENU_ACCEPT")
    Gear.cancelControl=Gear.cancelControl or vise.joaat("INPUT_GAME_MENU_CANCEL")
    return native("PAD::IS_CONTROL_PRESSED","i32,u32->b",0,Gear.acceptControl)==true
        or native("PAD::IS_CONTROL_PRESSED","i32,u32->b",0,Gear.cancelControl)==true
end
function Gear.listReady(pending)
    local t=vise.time.clock()
    pending.ready=pending.ready or t+0.45
    if Gear.menuHeld() then
        pending.released=nil
        return
    end
    pending.released=pending.released or t
    return t>=pending.ready and t-pending.released>=0.10
end
function Gear.loadDealerMenu(pending)
    if context(pending.person)~="Dealer" then nextMenu=nil return end
    if not Gear.listReady(pending) then return end
    nextMenu=nil
    Gear.dealerOpen(pending.person,pending.tier,pending.highlight,pending.product)
end
function Gear.loadLaptopMenu(pending)
    local at=pending.desk
    if not at or Gear.laptop()~=at then nextMenu=nil return end
    if not Gear.listReady(pending) then return end
    local t=vise.time.clock()
    nextMenu=nil
    if pending.action=="Category" then Gear.category(pending)
    elseif pending.action=="Club" then Gear.clubOpen(at,pending.start,pending.highlight)
    elseif pending.action=="Print" and desk(player()) then offer(pending.start,"Print",nil,pending.highlight)
    else Gear.openLaptop(at,pending.from) end
    if not mode and not nextMenu then
        pending.tries=(pending.tries or 0)+1
        if pending.tries<3 then
            pending.ready=t+0.30
            nextMenu=pending
        else
            log("Laptop list failed: "..pending.action)
            viceNotify("Laptop menu unavailable. Try again.")
        end
    end
end
local printing
local PRINT_SECONDS=7
function Gear.pickupTime(job)
    return (job.duration or PRINT_SECONDS)-2.45/Motion.rate
end
-- Visuals only. Never reposition the player or clear unrelated tasks.
Gear.reaches={
    "ambient@scenarios@carry@pickup@magazine@table@male_a@average@base",
    "ambient@scenarios@carry@pickup@tablet@counter@male_a@average@base",
}
function Gear.preparePickup(job)
    local api=vise.anim
    if not api or not api.request_dict or not api.release_dict then return end
    job.loaded={}
    for _,dict in ipairs(Gear.reaches) do
        local ok,owned=pcall(api.request_dict,dict)
        if ok and owned then job.loaded[dict]=true end
    end
end
function Gear.finishPickup(job)
    if job then Motion.endPaper(job) end
    Gear.stopPrintClip(job)
    if job and job.loaded then
        for dict in pairs(job.loaded) do pcall(vise.anim.release_dict,dict) end
        job.loaded=nil
    end
end
function Gear.stopPrintClip(job)
    local clip=job and job.motion
    if not clip then return end
    job.motion=nil
    pcall(vise.anim.stop,clip.ped,clip.dict,"base",clip.ground and 1 or 4)
end
function Gear.printMotion(job,elapsed)
    local anim=vise.anim
    if not anim or not anim.play or not anim.stop then return end
    local pickupAt=Gear.pickupTime(job)
    local phase=elapsed<pickupAt and "typing" or "pickup"
    if phase~=job.phase then
        if phase=="pickup" and job.keepKneeling and job.motion then
            job.attempted,job.confirmed=2,true
        else
            Gear.stopPrintClip(job)
            job.attempted=false
        end
        job.phase=phase
    end
    local typing=phase=="typing"
    local at=typing and Gear.items[1].pos or job.target
    local p,ped=player()
    local yaw=ped and native("ENTITY::GET_ENTITY_HEADING","h->f32",ped)
    if not at or not p or not yaw then Gear.stopPrintClip(job) return end
    local dx,dy=at[1]-p[1],at[2]-p[2]
    local distance=math.sqrt(dx*dx+dy*dy)
    if distance>1.35 or math.abs(at[3]-p[3])>1.65 or
        dy*math.cos(yaw)-dx*math.sin(yaw)<distance*0.30 or
        (job.motion and job.motion.ped~=ped) then
        Gear.stopPrintClip(job)
        return
    end
    if job.motion and job.motion.ground and elapsed>=job.motion.releaseAt then
        -- Let the finite task blend out. Only stop a late queued clip if the
        -- engine still reports playback after the expiry grace period.
        if elapsed>=job.motion.releaseAt+0.25 and anim.is_playing then
            local ok,active=pcall(anim.is_playing,ped,job.motion.dict,"base")
            if ok and not active then
                job.motion=nil
            elseif ok and active then
                Gear.stopPrintClip(job)
            end
        end
        return
    end
    if not typing and job.motion and not job.confirmed and anim.is_playing and elapsed>=job.probe then
        job.probe=elapsed+0.10
        local ok,playing=pcall(anim.is_playing,ped,job.motion.dict,"base")
        if ok and playing then
            job.confirmed=true
            log("Print pickup playback confirmed clip="..job.attempted)
        end
    end
    if not typing and job.motion and (elapsed-pickupAt)*Motion.rate>=0.75 then
        Motion.paperInHand(job,job.card and "card" or "printed",ped,ped)
    end
    if job.attempted then
        if typing or job.confirmed or job.attempted==2 or elapsed<job.retry then return end
        if job.motion and not anim.is_playing then return end
        Gear.stopPrintClip(job)
    end
    local ms=floor(((typing and pickupAt or job.duration or PRINT_SECONDS)-elapsed)*1000)
    if ms<300 then return end
    local index=job.attempted and 2 or 1
    if not typing and index==1 and anim.has_dict_loaded then
        local ok,ready=pcall(anim.has_dict_loaded,Gear.reaches[1])
        local alt,loaded=pcall(anim.has_dict_loaded,Gear.reaches[2])
        if ok and not ready and alt and loaded then index=2 end
    end
    job.attempted=index
    job.probe,job.retry=elapsed+0.10,elapsed+0.85
    local dict=Gear.reaches[index]
    local fullBody=false
    if typing then
        dict,fullBody=Motion.pose(ped,at[3]<p[3]-0.5,false)
        if not dict then return end
        if fullBody and job.target and job.target[3]<p[3]-0.5 then
            job.keepKneeling=true
            ms=floor(((job.duration or PRINT_SECONDS)-elapsed)*1000)
        end
        log("Laptop motion "..dict)
    elseif at[3]<p[3]-0.5 then
        local ground,kneel=Motion.pose(ped,true,false)
        if kneel then
            dict,fullBody=ground,true
            job.attempted=2
            ms=floor(((job.duration or PRINT_SECONDS)-elapsed)*1000)
        end
    end
    local releaseAt
    if fullBody then
        releaseAt=(typing and not job.keepKneeling and pickupAt or job.duration or PRINT_SECONDS)-0.85
        ms=floor((releaseAt-elapsed)*1000)
        if ms<200 then return end
    end
    local ok,result=pcall(anim.play,ped,dict,"base",{
        blend_out=fullBody and 0.05 or 4,loop=typing or fullBody,rate=fullBody and 1 or Motion.rate,secondary=not fullBody,upper_body=not fullBody,duration_ms=ms,auto_request=not (job.loaded and job.loaded[dict])})
    local status=ok and type(result)=="table" and result.status or "unavailable"
    -- A negative playback probe must not interrupt a clip already started by VISE.
    job.confirmed=not typing and status=="playing"
    if status=="queued" or status=="playing" then job.motion={ped=ped,dict=dict,ground=fullBody,releaseAt=releaseAt} end
    if not job.motion then job.retry=elapsed end
    log("Print motion "..phase.." "..tostring(status).." clip="..index.." ms="..ms)
end
local function beginPrint(id,card)
    local target=desk(player())
    if printing or locked or not target or not id then return end
    if card then
        if Gear.card(id)>=0 then Gear.atm.tip("Need card information") return end
        if Gear.cardStock()<1 then Gear.atm.tip("Out of blank cards - visit the Equipment Plug") return end
    else
        if bag[id+1]<1 then return end
        if Gear.remaining()<1 then viceNotify("Out of ink - visit the electronics store") return end
        if Gear.blanks()<1 then viceNotify("Out of blank checks - visit the Equipment Plug") return end
    end
    Motion.cancel()
    printing={id=id,card=card,target=target,laptop=Gear.clubDesk,start=vise.time.clock(),duration=Gear.printDuration()}
    Gear.preparePickup(printing)
    prompt=nil
    clearPrompt()
end
local function advancePrint()
    local job=printing
    local cancelled=locked or desk(player())~=job.target
    local elapsed=vise.time.clock()-job.start
    if not cancelled and elapsed<job.duration then
        Gear.printMotion(job,elapsed)
        return
    end
    Gear.finishPickup(job)
    clearPrompt()
    printing=nil
    local result=cancelled and "Printing cancelled" or trade(job.card and "PrintCard" or "Print",job.id)
    if not cancelled and not Gear.restoreBranch(job.laptop) then Gear.resumeLaptop(job.laptop) end
    if result~="Done" then viceNotify(result) return end
    local broken={}
    for _,item in ipairs(Gear.items) do
        if Gear.uses(item)==0 then table.insert(broken,item.name) end
    end
    if job.card then
        if #broken>0 then viceNotify(table.concat(broken," and ").." broke") end
        return
    end
    viceNotify(#broken>0 and "Check printed - "..table.concat(broken," and ").." broke" or "Check printed")
end
local inspection
local INSPECT_SECONDS=7
local function beginInspection(action,id,selected)
    if inspection or printing or locked then return end
    local current,person=context(selected)
    if not person or current~=action or bag[id+36]<1 then
        viceNotify("Need teller and check")
        return
    end
    if action=="Staff" and profiles[id].amount>STAFF_LIMIT then
        viceNotify("Staff limit $1,000 per check")
        return
    end
    inspection={id=id,action=action,person=person,start=vise.time.clock()}
    Motion.present(inspection)
    prompt=nil
    clearPrompt()
end
local Timer={retry=0}
local function advanceInspection()
    local job=inspection
    local action,person=context(job.person)
    if locked or action~=job.action or person~=job.person then
        clearPrompt()
        Motion.endReview(job)
        inspection=nil
        viceNotify("Inspection cancelled")
        return
    end
    local elapsed=vise.time.clock()-job.start
    if elapsed<INSPECT_SECONDS then
        Motion.review(job,elapsed,INSPECT_SECONDS)
        return
    end
    Motion.endReview(job)
    inspection=nil
    clearPrompt()
    local result=trade(job.action,job.id,job.person)
    local function finish(status,viaPlugin)
        if status=="Done" then
            if viaPlugin then checkFlash={added=false,untilTime=vise.time.clock()+5}
            else Timer.showGain(profiles[job.id].amount) end
        else viceNotify(status) end
        Motion.outcome(job,status)
    end
    if result=="Pending" then CashBridge.pending.finish=finish else finish(result,true) end
end
-- Condensed HUD capitals. Measured prompt cap height is 18 px at 1080p.
-- Cache each fixed label once, then scale the complete line with the viewport.
-- Read VISE's game font on the script tick, never from the HUD callback.
function Timer.prepare()
    if Timer.font or tick<Timer.retry or not vise.gameui.game_atlas then return end
    Timer.retry=tick+60
    local ok,atlas=pcall(vise.gameui.game_atlas)
    if not ok or type(atlas)~="table" then return end
    for _,f in ipairs(atlas.fonts or {}) do
        if (f.face=="condensed" or f.face=="heavy") and f.cap and f.cap>0 then
            local slot=f.face=="heavy" and "cashFont" or "font"
            if not Timer[slot] or f.cap>Timer[slot].cap then
                local index={}
                for i=1,#f.glyphs,7 do index[f.glyphs[i]]=i end
                Timer[slot]=f
                if slot=="font" then Timer.index=index else Timer.cashIndex=index end
            end
        end
    end
    Timer.width,Timer.height=atlas.width,atlas.height
end
function Timer.draw(ui,text,cx,y,height,tint,alpha,cash,green,blue)
    tint=tint or 1
    local f=cash and Timer.cashFont or Timer.font
    local index=cash and Timer.cashIndex or Timer.index
    if not f or not ui.draw_game_atlas then return false end
    local g,scale=f.glyphs,height/f.cap
    local width=0
    for n=1,#text do
        local i=index[string.byte(text,n)]
        if not i then return false end
        width+=g[i+6]
    end
    local x=cx-width*scale/(cash and 1 or 2)
    local top=y-(f.cap_top or f.pad or 0)*scale
    for n=1,#text do
        local i=index[string.byte(text,n)]
        local u,v,w,h=g[i+1],g[i+2],g[i+3],g[i+4]
        if w>0 and h>0 and not ui.draw_game_atlas(x+g[i+5]*scale,top,w*scale,h*scale,
            u/Timer.width,v/Timer.height,(u+w)/Timer.width,(v+h)/Timer.height,tint,green or tint,blue or tint,alpha or 1) then return false end
        x+=g[i+6]*scale
    end
    return true
end
function Timer.showGain(amount)
    Timer.prepare()
    local digits=tostring(math.floor(amount))
    local grouped=digits:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    Timer.gain={text="+$"..grouped,start=vise.time.clock()}
end
function Timer.drawGain()
    local gain=Timer.gain
    if not gain then return end
    local age=vise.time.clock()-gain.start
    if age>=3 then Timer.gain=nil return end
    local ui=vise.ui
    local w,h=ui.viewport_size()
    local scale=math.min(w/1920,h/1080)
    local alpha=math.clamp((3-age)/0.4,0,1)
    local x,y=w-76*scale,(105+8*math.max(0,1-age/0.2)^2)*scale
    local function paint(dx,dy,r,g,b)
        local px,py=x+dx*scale,y+dy*scale
        if not Timer.draw(ui,gain.text,px,py,21*scale,r,alpha,true,g,b) then
            ui.draw_text_px(px,py-5*scale,gain.text,29*scale,r,g,b,alpha,2,2)
        end
    end
    paint(-1.5,0,0,0,0)
    paint(1.5,0,0,0,0)
    paint(0,-1.5,0,0,0)
    paint(0,2,0,0,0)
    paint(0,0,0.32,0.92,0.36)
end
function Timer.label()
    local job=inspection or printing
    if not job then return end
    local elapsed=math.max(0,vise.time.clock()-job.start)
    local left=math.ceil((inspection and INSPECT_SECONDS or job.duration or PRINT_SECONDS)-elapsed)
    if left<=0 then return end
    local action=inspection and "INSPECTING CHECK" or elapsed<Gear.pickupTime(job) and "TYPING" or job.card and "PRINTING CARD" or "PRINTING CHECK"
    return string.format("%s   0:%02d",action,left)
end
-- Reuse the interaction anchor and native typeface. No input is polled during a job.
function Timer.update()
    local label=Timer.label()
    if not label then Timer.fallback=false return end
    if promptId and (promptId==Gear.rootLabels or not Prompt.exists(promptId)) then clearPrompt() end
    if promptId and Timer.last==label then return end
    if promptId and not Prompt.set_text(promptId,label) then clearPrompt() end
    if not promptId then
        local at=Gear.items[1].pos
        if inspection then
            promptId=Prompt.on(inspection.person,label,0,0,0.55)
        elseif at then
            promptId=Prompt.at(at[1],at[2],at[3]+0.55,label)
        end
        if type(promptId)~="number" then promptId=nil Timer.prepare() end
    end
    Timer.fallback=not promptId
    Timer.last=label
end
local function drawProgress()
    if promptId then return end
    local label=Timer.label()
    if not label then return end
    local ui=vise.ui
    local w,h=ui.viewport_size()
    local x,y=floor(w/2),floor(h*.08)
    local height=math.max(1,math.round(h/60))
    if Timer.draw(ui,label,x,y,height) then return end
    local size=math.round(height*1.35)
    local shadow=math.max(1,math.round(h/1080))
    ui.draw_text_px(x+shadow,y+shadow,label,size,0,0,0,1,2,1)
    ui.draw_text_px(x,y,label,size,1,1,1,1,2,1)
end
local function drawCheckFlash()
    if not checkFlash and not Gear.cardFlash and not Gear.blankCardFlash and not Gear.blankFlash and not Gear.inkFlash then return end
    local now=vise.time.clock()
    local w,h=vise.ui.viewport_size()
    local x,y=floor(w*0.94)-48,floor(h*0.22)
    local function draw(flash,kind)
        if not flash or flash.untilTime<=now then return nil end
        local alpha=math.min(1,(flash.untilTime-now)*4)
        local function box(dx,dy,bw,bh,c)
            vise.ui.draw_rect(x+dx,y+dy,bw,bh,c,c,c,alpha,1)
        end
        if kind=="ink" then
            -- Cartridge with a stepped cyan droplet and contact strip.
            box(5,-4,24,28,0.06)
            box(6,-3,22,26,0.96)
            box(10,-6,14,3,0.06)
            box(9,0,16,17,0.12)
            for i,width in ipairs({2,4,6,8,10,8,4}) do
                vise.ui.draw_rect(x+17-width/2,y+i*2,width,2,0.12,0.8,1,alpha,0)
            end
            for i=0,3 do box(10+i*4,19,2,3,0.15) end
        elseif kind=="card" or kind=="blankCard" then
            vise.ui.draw_rect(x-1,y-1,36,22,0.06,0.06,0.06,alpha,4)
            vise.ui.draw_rect(x,y,34,20,0.96,0.96,0.96,alpha,3)
            box(0,3,34,4,0.10)
            if kind=="card" then
                box(4,9,7,5,0.22)
                for i=0,3 do box(4+i*7,16,5,1,0.16) end
                box(24,10,6,3,0.32)
            end
        elseif kind=="blank" then
            box(-1,-1,36,22,0.06)
            box(0,0,34,20,0.96)
            box(22,3,9,6,0.34)
            box(23,4,7,4,0.96)
            box(3,8,16,1,0.34)
            box(3,13,28,1,0.34)
            for i=0,4 do box(3+i*3,16,2,2,0.25) end
        else
            box(-1,-1,36,22,0.06)
            box(0,0,34,20,0.96)
            box(3,4,15,2,0.15)
            box(23,3,8,5,0.22)
            box(3,10,28,1,0.32)
            box(17,14,13,2,0.25)
        end
        local added=flash.added
        box(35,7,16,6,0.06)
        if added then box(40,2,6,16,0.06) end
        vise.ui.draw_rect(x+36,y+8,14,4,added and 0.3 or 1,added and 1 or 0.26,0.36,alpha,1)
        if added then vise.ui.draw_rect(x+41,y+3,4,14,0.3,1,0.36,alpha,1) end
        y+=36
        return flash
    end
    checkFlash=draw(checkFlash,"printed")
    Gear.cardFlash=draw(Gear.cardFlash,"card")
    Gear.blankCardFlash=draw(Gear.blankCardFlash,"blankCard")
    Gear.blankFlash=draw(Gear.blankFlash,"blank")
    Gear.inkFlash=draw(Gear.inkFlash,"ink")
end
-- The floating printer prompt is visual only. Its native activation accepts other inputs.
local function arrowActive()
    local input=vise.input
    return input.is_key_down(0x25) or input.is_key_down(0x26) or input.is_key_down(0x27) or input.is_key_down(0x28)
        or input.just_pressed("LEFT") or input.just_pressed("UP") or input.just_pressed("RIGHT") or input.just_pressed("DOWN")
end
local function interactionPressed(action)
    if arrowActive() then return false end
    if action=="ATM" then return vise.input.just_pressed("E") end
    return (action=="Skimmer" or action=="Mailbox" or action=="Laptop" or action=="Cash" or action=="Staff" or action=="Dealer" or action=="Equipment" or action=="Ink") and vise.input.just_pressed("F")
end
-- Use the saved position even if the model is still streaming in.
function Gear.skimmerPrompt(p)
    local index,best=nil,2.8^2
    if p and not locked and not catching then
        for i=3,4 do
            local item=Gear.all[i]
            local at=item.pos
            local owned=wallet.receipts[item.key]
            -- Native ATM banking owns F. Keep phone pickup available here.
            local site=wallet.receipts[item.key.."Site"] or ""
            if at and owned and owned~="bag" and site:sub(1,4)~="atm," then
                local distance=(at[1]-p[1])^2+(at[2]-p[2])^2+(at[3]-p[3])^2
                if distance<=best then index,best=i,distance end
            end
        end
        local laptop=index and Gear.laptop()
        if laptop and near(p,laptop,math.sqrt(best)) then index=nil end
    end
    if not index then
        if prompt=="Skimmer" then updatePrompt(nil,nil) end
        return false
    end
    local at=Gear.all[index].pos
    updatePrompt("Skimmer",at)
    if promptId and anchor==at and interactionPressed("Skimmer") then
        updatePrompt(nil,nil)
        Gear.select(index)
    end
    return true
end
-- Fictional story-mode withdrawals. This module never calls GTA's bank debit/credit API.
do
local A={cursor=1,models={
    "0xEC5FCEF29EDFCC56", -- 03a
    "0x08D148587BC7400B", -- 05a
    "0x291C1A572E738170", -- 05b
    "0x12A9C71EF5A236F6", -- bankofliberty_01a
    "0xFE7B62C0C593BF6A", -- bluecourt_01a
    "0xB04DC47D9F146A23", -- conv_01a
    "0x183998352D4368E9", -- drivethru_03a
    "0xEC2A75F561AF78CB", -- fircroft_01a
    "0x8F05406F0830A899", -- fleeca_01a
    "0x77075C152980E949", -- fleeca_02a
    "0xBE6C72B30FB3C7AD", -- generic_01a
    "0x430205103BDA3F68", -- generic_02a
    "0xCFCD2FA09114D45B", -- heath_01a
    "0x90EBB0E6D0ECE775", -- hobbsmilford_01a
    "0x16A132DC4E40C690", -- int_06a
    "0xEFB39D51127C980C", -- int_bankofliberty_01a
    "0xB1DBD8E135A8BA41", -- int_fleeca_01a
    "0xCE0955C4EDBF3B0A", -- int_lombank_01a
    "0x849CBA833C6842C1", -- int_mazebank_01a
    "0xF132DE70322B66AB", -- int_shorefront_01a
    "0xC2E5D41E2B2D89DC", -- int_snb_01a
    "0x9330962B0BF3814C", -- leonida_01a
    "0x3D07DC0EFCE084B5", -- lombank_01a
    "0x8F5E4E9FECD583E2", -- mazebank_01a
    "0x8CCBFA66762A9277", -- shorefront_01a
}}
Gear.atm=A
for _,model in ipairs(A.models) do Gear.fixtures[model:upper()]="atm" end
A.tip=viceNotify
function A.date()
    local y=native("CLOCK::GET_CLOCK_YEAR","->i32")
    local m=native("CLOCK::GET_CLOCK_MONTH","->i32")
    local d=native("CLOCK::GET_CLOCK_DAY_OF_MONTH","->i32")
    if not y or not m or not d or y<0 or m<0 or m>12 or d<0 or d>31 then return end
    return y*10000+m*100+d
end
function A.key(x,y,z)
    -- Coordinates survive streaming and replacement of a damaged object.
    return string.format("@atm%d,%d,%d",math.round(x*4),math.round(y*4),math.round(z*4))
end
A.interior={
    ["0X16A132DC4E40C690"]=true, -- prop_am_atm_int_06a
    ["0XEFB39D51127C980C"]=true, -- prop_am_atm_int_bankofliberty_01a
    ["0XB1DBD8E135A8BA41"]=true, -- prop_am_atm_int_fleeca_01a
    ["0XCE0955C4EDBF3B0A"]=true, -- prop_am_atm_int_lombank_01a
    ["0X849CBA833C6842C1"]=true, -- prop_am_atm_int_mazebank_01a
    ["0XF132DE70322B66AB"]=true, -- prop_am_atm_int_shorefront_01a
    ["0XC2E5D41E2B2D89DC"]=true, -- prop_am_atm_int_snb_01a
}
function A.limit(machine)
    return A.interior[machine.model:upper()] and 10000 or 2500
end
function A.allowance(machine,day)
    local limit=A.limit(machine)
    local saved=tonumber(wallet.receipts["@day"]) or -1
    if not day or day<saved then return nil end
    if day>saved then return limit end
    return math.max(0,limit-(tonumber(wallet.receipts[machine.key]) or 0))
end
function A.inRange(machine,p)
    if not machine or not p or not Gear.owns(machine,machine.handle) then return false end
    local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",machine.handle,true)
    return z and near(p,{x,y,z},2.2) and A.key(x,y,z)==machine.key
end
function A.working(machine)
    local h=machine.handle
    if native("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false then return false end
    local hp=native("ENTITY::GET_ENTITY_HEALTH","h->i32",h)
    local maximum=native("ENTITY::GET_ENTITY_MAX_HEALTH","h,b->i32",h,false)
    return hp and maximum and maximum>0 and hp>=maximum
end
-- Keep the last anchor for fade-out. Only a current match allows interaction.
A.sites={
    {-1369.008,802.169,5.052,model="0XBE6C72B30FB3C7AD",name="Generic"},
    {-1351.805,803.504,4.942,model="0XB04DC47D9F146A23",name="Conv"},
    {-730.258,-170.988,3.389,model="0XB1DBD8E135A8BA41",name="Interior Fleeca"},
    {-1292.239,988.769,5.247,model="0XB04DC47D9F146A23",name="Conv"},
    {-1162.551,1030.580,6.935,model="0XCFCD2FA09114D45B",name="Heath"},
    {-1359.644,1010.996,4.431,model="0XBE6C72B30FB3C7AD",name="Generic"},
}
A.site=A.sites[1]
function A.atSite(p)
    if not p then return false end
    local closest,best=nil,0.8^2
    for _,a in ipairs(A.sites) do
        local d=(p[1]-a[1])^2+(p[2]-a[2])^2
        if math.abs(p[3]-a[3])<=1.3 and d<=best then closest,best=a,d end
    end
    if not closest then return false end
    if A.site~=closest then
        A.site=closest
        A.logged,A.projected,A.cameraTime=nil,false,nil
    end
    return true
end
A.screenX,A.screenY=buffer.create(8),buffer.create(8)
function A.cameraFade(active,now)
    local dt=now-(A.cameraTime or now)
    A.cameraTime=now
    if not A.cameraLevel or dt>0.5 or dt<0 then
        A.cameraLevel=0
    else
        A.cameraLevel=math.clamp(A.cameraLevel+(active and -dt/0.3 or dt/0.5),0,1)
    end
    local t=A.cameraLevel
    return t*t*(3-2*t)
end
function A.project(p,leaving)
    local cinematic=native("CAMERA::IS_CINEMATIC_CAM_RENDERING","->b")==true
    local fade=A.cameraFade(cinematic or leaving,vise.time.clock())
    A.canInteract=not leaving and not cinematic and fade>0
    A.alpha=fade
    if A.alpha<=0 then return false end
    -- Keep the last gameplay position while the camera cuts away.
    if cinematic then return A.projected==true end
    A.projected=false
    local a=A.site
    if not native("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",
        a[1],a[2],a[3]+0.45,A.screenX,A.screenY) then return false end
    A.sx,A.sy=buffer.readf32(A.screenX,0),buffer.readf32(A.screenY,0)
    A.projected=A.sx>=0 and A.sx<=1 and A.sy>=0 and A.sy<=1
    return A.projected
end
function A.register(point,model,key)
    if type(model)~="string" then return "Aim at an ATM screen" end
    model=model:upper()
    local known=false
    for _,hash in ipairs(A.models) do
        if hash:upper()==model then known=true break end
    end
    if not known then return "Unrecognized ATM model" end
    for _,site in ipairs(A.sites) do
        if site.model==model and ((key and site.key and site.key==key) or
            ((not key or not site.key) and near(point,site,0.55))) then
            site.key=site.key or key
            return "ATM already registered"
        end
    end
    table.insert(A.sites,{point[1],point[2],point[3],model=model,key=key,name="Captured"})
    log("ATM registered "..model.." at "..table.concat(point,","))
    return "ATM registered for this session"
end
A.mailRadius=3.0
A.mailModels={
    ["0X5129AD29CF72581D"]="mint_mailbox_wall_01a",
    ["0X1EF03C9295496300"]="mint_mailbox_wall_01b",
    ["0XC382E25E295921DD"]="mint_mailbox_wall_02a",
    ["0XCA69DCAE8C29411B"]="mint_mailbox_wall_03a",
    ["0X0852BD89A3FB6E41"]="mint_mailbox_wall_05a",
    ["0X95466ED0AF620A5C"]="mint_mailbox_wall_06a",
    ["0XC76E5D3CEE6741D7"]="prop_am_mailbox_res_02b",
    ["0X97F68E194188CB49"]="prop_am_mailbox_res_07a",
    ["0XCBA43B526C61BA7A"]="prop_am_mailbox_res_08a",
    ["0X0C66F84864285E2B"]="prop_am_mailbox_res_09a",
    ["0XB393B237D01E5BDB"]="prop_am_mailbox_res_13a",
    ["0XFA061B0E00C362EA"]="prop_am_mailbox_res_18a",
    ["0XFD8A59A60F5E5D13"]="prop_am_mailbox_res_19a",
    ["0XE9F3613C972B84B0"]="prop_am_mailbox_res_22a",
    ["0XE6AF3F2ABF8E155F"]="prop_am_mailbox_res_24a",
    ["0XD50589986615E43B"]="prop_am_mailbox_rural_02a",
    ["0X339846D537DB3765"]="prop_am_mailbox_01a",
    ["0XCE4D8BDB0E56A596"]="prop_am_mailbox_02a",
    ["0XD08CE86A218502AD"]="prop_am_mailbox_res_01a",
    ["0XA9525A12CF2F87E5"]="prop_am_mailbox_res_01b",
    ["0X55949A2398D07ED8"]="prop_am_mailbox_res_02a",
    ["0XB6013766E54F4072"]="prop_am_mailbox_res_03a",
    ["0X3D23D7D71591ADBB"]="prop_am_mailbox_res_04b",
    ["0X83E779C7BBB3D626"]="prop_am_mailbox_res_06a",
    ["0XFF5E2932314F4FF4"]="prop_am_mailbox_res_21b",
    ["0X651D11D01E4F77F8"]="prop_am_mailbox_rural_01a",
}
-- Previously verified scenery hit. Never learn positions from anonymous surfaces.
A.mailSites={{85.13117,3806.07935,4.25336}}
A.mailHashes={}
for hash in pairs(A.mailModels) do table.insert(A.mailHashes,"0x"..hash:sub(3)) end
-- One exact-model query per eligible tick, no pool traversal or camera requirement.
function A.findMail(p,t)
    if not p or A.mailbox or t<(A.nextMail or 0) then return end
    A.nextMail=t+0.03
    A.mailIndex=(A.mailIndex or 0)%#A.mailHashes+1
    local hash=A.mailHashes[A.mailIndex]
    local h=native("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",
        p[1],p[2],p[3],A.mailRadius,hash,0,false)
    if type(h)~="string" or #h~=16 or not vise.native.handle_valid(h)
        or native("ENTITY::DOES_ENTITY_EXIST","h->b",h)~=true then return end
    local box={model=hash:upper(),handle=h}
    if not Gear.owns(box,h) then return end
    local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    if not z then return end
    box[1],box[2],box[3]=x,y,z
    if not near(p,box,A.mailRadius) then return end
    A.mailbox=box
    log("Mailbox nearby "..A.mailModels[box.model])
end
function A.mailTarget(p)
    if not p then return end
    local box=A.mailbox
    if box and (not near(p,box,A.mailRadius) or not Gear.owns(box,box.handle)) then A.mailbox=nil box=nil end
    if not box then
        for _,site in ipairs(A.mailSites) do
            if near(p,site,A.mailRadius) then box=site break end
        end
    end
    if box and native("CAMERA::IS_CINEMATIC_CAM_RENDERING","->b")~=true then return box end
end
-- Tier weights follow levels (Bronze through Premium), not independent rolls.
A.mailOdds={
    standard={chance=50,40,30,25,10,10},
    residential={chance=30,50,35,20,8,5},
    rural={chance=30,60,25,10,4,2},
    wall={chance=30,60,25,10,4,2},
}
function A.mailCategory(box)
    local name=A.mailModels[box.model]
    if not name or name:find("_res_",1,true) then return "residential" end
    if name:find("_rural_",1,true) then return "rural" end
    if name:find("_wall_",1,true) then return "wall" end
    return "standard"
end
function A.mailRoll(odds,random)
    if random(100)>odds.chance then return end
    local card=random(100)>70
    local total=0
    for _,weight in ipairs(odds) do total+=weight end
    local roll=random(total)
    for tier,weight in ipairs(odds) do
        roll-=weight
        if roll<=0 then return tier,card end
    end
end
A.emptyMail={"Empty","No Checks Found","Bunch of Junk"}
-- Use the object origin for both discovery paths, never the changing camera hit.
function A.mailKey(box)
    local x,y,z=box[1],box[2],box[3]
    if box.handle then
        x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",box.handle,true)
        if not z or not near(box,{x,y,z},2) then return end
    end
    for _,site in ipairs(A.mailSites) do
        if near({x,y,z},site,1) then x,y,z=site[1],site[2],site[3] break end
    end
    return string.format("@mb%d,%d,%d",math.round(x*10),math.round(y*10),math.round(z*10))
end
A.spotChance={standard=45,residential=35,rural=25,wall=35}
function A.mailSpot(category)
    local chance=A.spotChance[category] or 0
    if chance>0 and drawChance()<=chance then
        requestWanted("Mailbox spotted",2)
        A.tip("Spotted searching mailbox")
    end
end
-- No verified owner-to-mailbox mapping. Limit responses to one nearby
-- stationary civilian with an unobstructed view of the actual theft.
function A.mailWitness(box)
    local p,me=player()
    if not p or native("VISE::_IS_MISSION_ACTIVE","->b")~=false then return end
    local room=native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",me)
    if not room then return end
    local candidates={}
    for _,h in ipairs(World.get_all_peds()) do
        if not h or h==me or h==seller or h==Gear.vendor then continue end
        local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
        if not z or math.abs(z-p[3])>2.5 or not near(box,{x,y,z},18) then continue end
        local dx,dy=p[1]-x,p[2]-y
        local dist=dx*dx+dy*dy
        local yaw=native("ENTITY::GET_ENTITY_HEADING","h->f32",h)
        if not yaw or dist<0.01 or dy*math.cos(yaw)-dx*math.sin(yaw)<0.5*math.sqrt(dist) then continue end
        local speed=native("ENTITY::GET_ENTITY_SPEED","h->f32",h)
        if not speed or speed>0.35 or native("PED::IS_PED_HUMAN","h->b",h)~=true
            or native("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)~=false
            or native("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
            or native("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",h,false)~=false
            or native("PED::_IS_PED_A_COP","h->b",h)~=false
            or native("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",h)~=room
            or not calmTeller(h,me) then continue end
        local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        if type(model)~="string" or guardModels[model:upper():gsub("^0X","")] or tellerRoles[model:upper():gsub("^0X","")] then continue end
        table.insert(candidates,{h=h,x=x,y=y,z=z,d=(x-box[1])^2+(y-box[2])^2})
    end
    table.sort(candidates,function(a,b) return a.d<b.d end)
    for i=1,math.min(3,#candidates) do
        local c=candidates[i]
        local ray=native("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE","v3,v3,i32,h,i32->i32",
            c.x,c.y,c.z+0.55,p[1],p[2],p[3]+0.4,-1,c.h,7)
        if not ray or ray==0 then continue end
        local hit,at,normal,entity=buffer.create(16),buffer.create(16),buffer.create(16),buffer.create(16)
        local done=native("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",ray,hit,at,normal,entity,false)
        if done==2 and (buffer.readi32(hit,0)==0 or buffer.tostring(entity)==me) then
            local reacted=Director.set_combat_target(c.h,me)
            log("Mailbox witness combat requested="..tostring(reacted))
            return reacted
        end
    end
end
function A.searchMailbox(p,box)
    if not box or A.mailTarget(p)~=box then return end
    if locked or catching then A.tip("Ledger busy") return end
    local day,key=A.date(),A.mailKey(box)
    local saved=tonumber(wallet.receipts["@mailDay"]) or -1
    if not day or not key or day<saved then A.tip("Mailbox unavailable") return end
    if day==saved and wallet.receipts[key] then A.tip("Already searched today") return end
    local w=copyWallet()
    if day~=saved then
        for k in pairs(w.receipts) do
            if k:sub(1,3)=="@mb" then w.receipts[k]=nil end
        end
        w.receipts["@mailDay"]=tostring(day)
    end
    w.receipts[key]="1"
    if #pack(w)>7500 then A.tip("Mailbox storage full") return end
    local category=A.mailCategory(box)
    local tier,card=A.mailRoll(A.mailOdds[category],math.random)
    local available={}
    if tier then
        for id,item in ipairs(profiles) do
            if item.tier==tier and not Gear.dealerOwned(id,card and 2 or 1) then
                table.insert(available,id)
            end
        end
    end
    log("Mailbox searched "..(A.mailModels[box.model] or "verified scenery").." "..category)
    if #available==0 then
        -- No transaction history entry for an empty search.
        if not put(w) then A.tip("Mailbox save failed") return end
        wallet,bag=w,w.bag
        A.mailSpot(category)
        A.tip(A.emptyMail[math.random(#A.emptyMail)])
        return
    end
    local id=available[math.random(#available)]
    local amount=profiles[id].amount
    if card then
        amount=Gear.cardValue(amount)
        w.receipts["@card"..id]=tostring(amount)
        w.receipts["@hot"..id]=nil
    else
        w.bag[id+36]+=1
    end
    local result=commit(w,(card and "MailCard" or "MailCheck")..id,0,0,0)
    if result~="Done" then A.tip(result) return end
    local ok,why=pcall(A.mailWitness,box)
    if not ok then log("Mailbox witness unavailable "..tostring(why)) end
    A.mailSpot(category)
    if card then Gear.flash("cardFlash",true) else checkFlash={added=true,untilTime=vise.time.clock()+5} end
    A.tip("Found "..levels[tier][1]..(card and " cloned card" or " printed check").." | $"..amount)
end
function A.capture(p,me,register,manual)
    if not p or (not register and not A.atSite(p)) then return end

    local x,y,z=native("CAMERA::GET_GAMEPLAY_CAM_COORD","->v3")
    local pitch,_,heading=native("CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
    if not z or not heading or not me then return end
    local d=12*math.cos(pitch)
    local id=native("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE","v3,v3,i32,h,i32->i32",
        x,y,z,x-d*math.sin(heading),y+d*math.cos(heading),z+12*math.sin(pitch),-1,me,7)
    if not id or id==0 then return end
    local hit,at,normal,entity=buffer.create(16),buffer.create(16),buffer.create(16),buffer.create(16)
    local done=native("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",id,hit,at,normal,entity,false)
    if done~=2 or buffer.readi32(hit,0)==0 then return end
    local point={buffer.readf32(at,0),buffer.readf32(at,4),buffer.readf32(at,8)}
    if not near(point,register and p or A.site,register and A.mailRadius or 1.1) then return end
    local h=buffer.tostring(entity)
    if not vise.native.handle_valid(h) or native("ENTITY::DOES_ENTITY_EXIST","h->b",h)~=true
        or native("ENTITY::IS_ENTITY_AN_OBJECT","h->b",h)~=true then return end
    local model=native("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    if type(model)~="string" then return end
    if register and not manual and A.mailModels[model:upper()] then
        if not A.mailbox or A.mailbox.handle~=h or A.mailbox.model~=model:upper() then
            point.model,point.handle=model:upper(),h
            A.mailbox=point
            log("Mailbox detected "..A.mailModels[point.model])
        end
        return "Mailbox detected"
    end
    if register and not near(point,p,1.1) then return end
    if not register and model:upper()~=A.site.model then return end
    if register and not table.find(A.models,"0x"..model:sub(3):upper()) then return "Unrecognized ATM model" end
    local a,b,c=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
    if c and near(p,{a,b,c},2.2) then
        local key=A.key(a,b,c)
        if register then return A.register(point,model,key) end
        if A.site.key and A.site.key~=key then return end
        A.site.key=key
        return {pos={a,b,c},model=model,handle=h,key=A.key(a,b,c)}
    end
end
-- One camera ray per interval, never enumerate the world object pool.
function A.discover(p,me,now)
    if not p or not me or now<(A.nextRay or 0) then return end
    A.nextRay=now+0.35
    if native("CAMERA::IS_CINEMATIC_CAM_RENDERING","->b")==true then return end
    A.capture(p,me,true)
end
function A.scanFixture()
    local p,me=player()
    if not p then A.nearby=nil return end
    local yaw=native("ENTITY::GET_ENTITY_HEADING","h->f32",me)
    local function facing(point)
        local dx,dy=point[1]-p[1],point[2]-p[2]
        return yaw and dy*math.cos(yaw)-dx*math.sin(yaw)>0
    end
    if A.nearby and (not A.inRange(A.nearby,p) or not facing(A.nearby.pos)) then A.nearby=nil end
    if A.nearby and tick%4~=0 then return end
    -- Spread catalog queries over several frames. Never claim or alter a world object.
    for _=1,2 do
        local model=A.models[A.cursor]
        A.cursor=A.cursor%#A.models+1
        for _,mission in ipairs({false,true}) do
            local h=native("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",p[1],p[2],p[3],2.2,model,0,mission)
            if h and Gear.owns({model=model},h) then
                local x,y,z=native("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
                if z and near(p,{x,y,z},2.2) and facing({x,y,z}) then
                    local old=A.nearby and A.nearby.pos
                    local dist=(x-p[1])^2+(y-p[2])^2
                    if not old or dist<(old[1]-p[1])^2+(old[2]-p[2])^2 then
                        A.nearby={pos={x,y,z},model=model,handle=h,key=A.key(x,y,z)}
                    end
                    break
                end
            end
        end
    end
end
function A.withdraw(session)
    if session.settled or locked or catching then return "Unable to process" end
    local machine,id=session.machine,session.id
    local pos,me=player()
    if me~=session.me or not Motion.canAct(me) or not A.inRange(machine,pos) or not A.working(machine) then return "ATM out of service" end
    local balance=Gear.card(id)
    if not Gear.cardProfiles[id] or balance~=session.balance or balance<=0 then return "Unable to process" end
    local day=A.date()
    local left=A.allowance(machine,day)
    if not left then return "Unable to process" end
    if left==0 then return "Daily withdrawal limit reached" end
    local hot=Gear.hot(id)
    if hot and now()<hot then return "Card HOT - wait "..(hot-now()).."s" end
    local amount=math.min(balance,left)
    if session.approved and session.amount~=amount then return "ATM allowance changed" end
    session.amount=amount
    local pocket=walletCash(0)
    if not pocket or pocket<0 or pocket+amount>999999999 then return "Unable to process" end
    if CashBridge.active and pocket+amount>20000 then return "Make room in your wallet" end
    local w=copyWallet()
    local key="@card"..id
    if not session.approved and drawChance()>(hot and 50 or levels[Gear.cardProfiles[id].tier][6]) then
        w.receipts[key]=nil
        Gear.promote(w.receipts,id)
        w.receipts["@hot"..id]=nil
        if commit(w,"RejectedCard"..id,0,0,0)~="Done" then return "Unable to process" end
        session.settled=true
        Gear.flash("cardFlash",false)
        reportRejection("Cash")
        return "Retained"
    end
    -- Wait for collection before paying. Recheck limits and ownership then,
    -- without another chance roll. No transaction is pending in storage.
    if not session.approved then
        session.approved=true
        return "Approved"
    end
    if tonumber(w.receipts["@day"])~=day then
        for k in pairs(w.receipts) do
            if k:sub(1,4)=="@atm" then w.receipts[k]=nil end
        end
        w.receipts["@day"]=tostring(day)
    end
    w.receipts[machine.key]=tostring(A.limit(machine)-left+amount)
    w.receipts["@hot"..id]=balance>amount and tostring(now()+60) or nil
    w.receipts[key]=balance>amount and tostring(balance-amount) or nil
    Gear.promote(w.receipts,id)
    -- Same write-ahead intent and balance verification as teller payouts.
    local result=commit(w,"ATM"..id,0,amount*MICRO,0,pocket)
    if result~="Done" and result~="Pending" then return "Unable to process" end
    session.settled=true
    return result
end
function A.endGesture(j)
    if not j.gesture then return end
    Motion.endPaper(j.gesture)
    Motion.stop(j.me)
    j.gesture=nil
end
function A.close()
    local j=A.session
    A.session=nil
    if j and j.list then List.close() end
    if j then A.endGesture(j) end
end
function A.stage(j,stage)
    A.endGesture(j)
    j.stage,j.since=stage,vise.time.clock()
    if stage=="insert" or stage=="remove" or stage=="collect" then
        j.gesture={}
        local dict=stage=="insert" and 0x8402ED7D or 0xEC1487E9
        Motion.play(j.me,dict,0xBEA50DDF,1.6,false)
    end
end
function A.open(machine)
    local pos,me=player()
    if A.session or Motion.cash or Motion.job or Motion.paper or not A.inRange(machine,pos) or not Motion.canAct(me) then return end
    if not A.working(machine) then
        log("ATM unavailable "..machine.model.." health "..tostring(native("ENTITY::GET_ENTITY_HEALTH","h->i32",machine.handle)).." / "..tostring(native("ENTITY::GET_ENTITY_MAX_HEALTH","h,b->i32",machine.handle,false)))
        A.tip("ATM out of service")
        return
    end
    log("ATM menu "..machine.model)
    clearPrompt()
    local j={machine=machine,me=me,row=1,ids={}}
    for id=1,#Gear.cardProfiles do if Gear.card(id)>0 then table.insert(j.ids,id) end end
    if #j.ids==0 then A.tip("No cloned cards") return end
    if A.allowance(machine,A.date())==0 then A.tip("Daily withdrawal limit reached") return end
    A.session=j
    j.stage="tiers"
    A.showBranch(j)
end
function A.showBranch(j)
    local rows={}
    j.options={}
    local function add(text,value)
        table.insert(rows,{text=text,enabled=true})
        table.insert(j.options,value)
    end
    if j.stage=="tiers" then
        for tier,level in ipairs(levels) do
            local count=0
            for _,id in ipairs(j.ids) do
                if Gear.cardProfiles[id].tier==tier then count+=1 end
            end
            if count>0 then add(level[1].."  |  "..count..(count==1 and " card" or " cards"),tier) end
        end
    else
        for _,id in ipairs(j.ids) do
            if Gear.cardProfiles[id].tier==j.tier then add(Gear.cardProfiles[id].name..(Gear.hot(id) and " (HOT)" or "").."  |  $"..Gear.card(id),id) end
        end
    end
    local highlight=j.stage=="tiers" and j.row or 1
    local offset=j.stage=="tiers" and 0 or 10
    if Gear.showList(rows,{stay_open=true,highlight=highlight},offset) then
        log("ATM list "..j.stage.." rows="..#rows)
        j.list=true
        j.pending=nil
        j.retries=0
    elseif (j.retries or 0)<2 then
        j.retries=(j.retries or 0)+1
        j.pending={}
    else
        A.close()
        A.tip("ATM list unavailable")
    end
end
function A.branch(j)
    if j.pending then
        if Gear.listReady(j.pending) then A.showBranch(j) end
        return
    end
    local event,i=List.update()
    local back=event=="back" or vise.input.just_pressed("R") or vise.input.just_pressed("BACKSPACE") or vise.input.pad_just_pressed("B")
    if not back and (event~="picked" or not j.options[i]) then
        if not List.is_open() then A.close() end
        return
    end
    List.close()
    j.list=false
    if back then
        if j.stage=="tiers" then A.close() return end
        j.stage="tiers"
    elseif j.stage=="tiers" then
        j.row,j.tier,j.stage=i,j.options[i],"cards"
    else
        j.id=j.options[i]
        j.balance=Gear.card(j.id)
        local hot=Gear.hot(j.id)
        if hot and now()<hot then
            A.tip("Card HOT - wait "..(hot-now()).."s")
            j.pending={}
            return
        end
        Motion.warmReach()
        A.stage(j,"insert")
        return
    end
    j.pending={}
end
function A.process(j)
    local result=A.withdraw(j)
    if result=="Approved" then A.stage(j,"remove")
    else
        A.close()
        A.tip(result=="Retained" and "Fraud detected. Card retained." or result)
    end
end
function A.tick()
    local j=A.session
    local pos,me=player()
    if me~=j.me or not Motion.canAct(me) or not A.inRange(j.machine,pos) then A.close() return end
    if not j.settled and not A.working(j.machine) then A.close() A.tip("ATM out of service") return end
    if j.stage=="tiers" or j.stage=="cards" then A.branch(j) return end
    local age=vise.time.clock()-j.since
    local input=vise.input
    local back=input.just_pressed("BACKSPACE") or input.pad_just_pressed("B") or input.just_pressed("R")
    if j.gesture then
        if back and not j.settled then A.close() return end
        local phase=age*Motion.rate
        if phase>=1.6 then
            if j.stage=="insert" then A.process(j)
            elseif j.stage=="remove" and j.approved then A.stage(j,"collect")
            elseif j.stage=="collect" then
                local result=A.withdraw(j)
                A.close()
                local function finish(status,viaPlugin)
                    if status~="Done" then A.tip(status) return end
                    local remaining=j.balance-j.amount
                    if remaining==0 then Gear.flash("cardFlash",false) end
                    if not viaPlugin then Timer.showGain(j.amount) end
                    if remaining>0 then A.tip("$"..remaining.." left on card (HOT) - wait 60s") end
                end
                if result=="Pending" then CashBridge.pending.finish=finish else finish(result,true) end
            else A.close() end
        elseif j.stage=="insert" then
            if phase<0.65 then Motion.paperInHand(j.gesture,"card",me,me) else Motion.endPaper(j.gesture) end
        elseif phase>=0.32 then
            Motion.paperInHand(j.gesture,j.stage=="collect" and "cashStack" or "card",me,me)
        end
        return
    end
end
function A.draw()
    local j=A.session
    if j then
        if j.stage=="cards" and j.list and List.highlighted then
            local id=j.options[List.highlighted()]
            local hot=id and Gear.hot(id)
            if hot then
                local ui=vise.ui
                local w,h=ui.viewport_size()
                local wait=math.max(0,hot-now())
                ui.draw_text_px(w/2,h*.76,Gear.cardProfiles[id].name.." (HOT)"..(wait>0 and ("  "..wait.."s") or ""),
                    22*h/720,1,0.18,0.18,1,2,1)
            end
        end
        return
    end
    if not A.hint then return end
    Gear.drawRoot("E","ATM OPTIONS",A.sx,A.sy,A.alpha,-65,120)
end
function Gear.drawRoot(key,label,sx,sy,alpha,ox,oy)
    local ui=vise.ui
    local w,h=ui.viewport_size()
    local scale=math.min(w/1280,h/720)
    local cap=math.round(13*scale)
    local width=#label*9*scale
    if Timer.font and ui.draw_game_atlas then
        local advance=0
        for n=1,#label do
            local i=Timer.index[string.byte(label,n)]
            if not i then advance=0 break end
            advance+=Timer.font.glyphs[i+6]
        end
        if advance>0 then width=advance*cap/Timer.font.cap end
    end
    local x,y=math.round(w*sx+ox*scale-(width+54*scale)/2),math.round(h*sy+oy*scale)
    ui.draw_rect(x,y,20*scale,20*scale,0.97,0.97,0.97,alpha,3*scale)
    ui.draw_text_px(x+10*scale,y+2*scale,key,16*scale,0,0,0,alpha,2,1)
    -- Candy-style branch badge. Keep the key and badge on the same baseline.
    ui.draw_rect(x+30*scale,y,20*scale,20*scale,.13,.13,.14,alpha,10*scale)
    for dy=5,15,5 do
        ui.draw_rect(x+38.5*scale,y+(dy-1.5)*scale,3*scale,3*scale,1,1,1,alpha,1.5*scale)
    end
    local cx=x+54*scale+width/2
    for _,offset in ipairs({{-1,0},{1,0},{0,-1},{0,1}}) do
        Timer.draw(ui,label,cx+offset[1]*scale,y+(4+offset[2])*scale,cap,0,alpha)
    end
    if not Timer.draw(ui,label,cx,y+4*scale,cap,1,alpha) then
        for dx=-1,1 do for dy=-1,1 do
            ui.draw_text_px(cx+dx*scale,y+(2+dy)*scale,label,17*scale,0,0,0,alpha,2,1)
        end end
        ui.draw_text_px(cx,y+2*scale,label,17*scale,1,1,1,alpha,2,1)
    end
end
end

local function updateMenu()
    if mode=="Category" then Gear.categoryUpdate() return end
    if mode=="Laptop" then Gear.laptopUpdate() return end
    if mode=="Club" then Gear.clubUpdate() return end
    if mode=="Print" and (not desk(player()) or Gear.laptop()~=Gear.clubDesk) then
        List.close()
        mode=nil
        return
    end
    if mode then
        local stock=mode=="CardStore" or mode=="CheckStore"
        if menuPerson and context(menuPerson)~=(stock and "Equipment" or mode) then
            List.close()
            mode,menuPerson=nil,nil
            return
        end
        local event,i=List.update()
        if mode=="Print" then Gear.branchEvent(event,i) end
        if event=="picked" and i then
            local id=choices[i]
            if mode=="Equipment" and (id==100 or id==101) then
                nextMenu={action=id==100 and "CardStore" or "CheckStore",person=menuPerson}
                List.close()
                mode,menuPerson=nil,nil
            elseif stock then
                if Motion.cash or not id then return end
                local card=mode=="CardStore"
                local result=Gear.buyBlanks(menuPerson,id,card)
                Motion.exchange(result,"Equipment",menuPerson,false,"Cash",Motion.supplyProp(id,card))
                if result~="Done" then Gear.atm.tip(result)
                elseif not card then viceNotify("Blank checks +"..id.."  |  Owned "..Gear.blanks()) end
                return
            elseif mode=="Ink" and not Gear.shopSection then
                if not id then return end
                nextMenu={action="Ink",person=menuPerson,start=id}
                List.close()
                mode,menuPerson=nil,nil
                return
            elseif id and id<0 then
                nextMenu={start=pageStart+(id==-8 and -8 or 8),action=mode,person=menuPerson,desk=Gear.clubDesk}
            elseif (mode=="Equipment" or mode=="Ink") and id==0 then
                local result,payment=Gear.buyWifi(menuPerson)
                Motion.exchange(result,mode,menuPerson,false,payment,"wifi")
                if result=="Done" then List.set_enabled(i,false) end
                viceNotify(result=="Done" and "Wi-Fi adapter equipped" or result)
                return
            elseif id and mode=="Ink" and Gear.shopSection==4 then
                local index=id
                local seller=menuPerson
                local result,amount=Gear.sell(seller,index)
                local function finishSale(status)
                    if status~="Done" then viceNotify(status) return end
                    Motion.exchange(status,"Ink",seller,false,"Resale")
                    viceNotify(Gear.items[index].name.." sold  |  +$"..amount.." cash")
                    if mode=="Ink" and menuPerson==seller and Gear.shopSection==4 then
                        nextMenu={action=mode,person=seller,start=4}
                        List.close()
                        mode,menuPerson=nil,nil
                    end
                end
                if result=="Pending" then CashBridge.pending.finish=finishSale else finishSale(result) end
                return
            elseif id and mode=="Ink" and Gear.shopSection==2 then
                local index=id
                local result,payment=Gear.buy(index,true,menuPerson)
                Motion.exchange(result,mode,menuPerson,false,payment,index)
                if result=="Done" then
                    List.set_enabled(i,false)
                end
                viceNotify(result=="Done" and "Used "..Gear.items[index].name.." added to Inventory" or result)
                return
            elseif id and mode=="Ink" and Gear.shopSection==3 then
                local index=id
                local result,payment=Gear.repair(menuPerson,index)
                Motion.exchange(result,mode,menuPerson,true,payment)
                if result=="Done" then
                    List.set_enabled(i,false)
                end
                viceNotify(result=="Done" and Gear.items[index].name.." repaired" or result)
                return
            elseif id and mode=="Ink" then
                local result,payment=Gear.buyInk(menuPerson,id)
                Motion.exchange(result,mode,menuPerson,false,payment,"ink")
                viceNotify(result=="Done" and "Printer ink +"..id.."  |  "..Gear.remaining().." prints left" or result)
                return
            elseif id and mode=="Equipment" then
                local result,payment=Gear.buy(id)
                Motion.exchange(result,mode,menuPerson,false,payment,id)
                if result=="Done" then List.set_enabled(i,false) end
                viceNotify(result=="Done" and Gear.all[id].name.." added to Inventory" or result)
                return
            elseif id and mode=="Dealer" then
                local product=Gear.dealerProduct
                if not Gear.dealerTier then
                    List.close()
                    nextMenu={action="Dealer",person=menuPerson,product=product or id,tier=product and id}
                    mode,menuPerson=nil,nil
                    return
                end
                if Gear.dealerOwned(id,product) then
                    List.set_enabled(i,false)
                    return
                end
                local card=product==2
                local result=trade(card and "DealerCard" or "Dealer",id,menuPerson)
                Motion.exchange(result,mode,menuPerson,false,"Cash",card and "card" or "premade")
                if result=="Done" then List.set_enabled(i,false) end
                viceNotify(result=="Done" and ("Bought "..profiles[id].name..(card and " card for $" or " check for $")..sellerPrice(id,card)) or result)
                return
            elseif id and mode=="Print" then
                beginPrint(id,Gear.cardMode)
                if not printing then Gear.resumeLaptop(Gear.clubDesk) end
            elseif id then
                beginInspection(mode,id,menuPerson)
            end
            mode,menuPerson=nil,nil
        elseif event=="back" or not List.is_open() then
            if event=="back" and mode=="Ink" and Gear.shopSection then
                nextMenu={action="Ink",person=menuPerson,highlight=Gear.shopSection}
            end
            if event=="back" and stock then nextMenu={action="Equipment",person=menuPerson,returnStock=true} end
            if event=="back" and mode=="Dealer" and Gear.dealerProduct then
                nextMenu={action="Dealer",person=menuPerson,product=Gear.dealerTier and Gear.dealerProduct,
                    highlight=Gear.dealerTier or Gear.dealerProduct}
            end
            if event=="back" and mode=="Print" then nextMenu={action="Category",desk=Gear.clubDesk,from="Print",highlight=Gear.cardMode and 2 or 1} end
            mode,menuPerson=nil,nil
        end
        return
    end
end
vise.on_tick(function()
    tick+=1
    if tick==1 then CashBridge.start() end
    if tick==30 and wallet.intent~="" then
        local fields=string.split(wallet.intent,",")
        if fields[3]=="Buy" and tonumber(fields[7]) and tonumber(fields[8]) then
            local current=native("VISE::_GET_BANK_BALANCE","u32->i64",0)
            local before=tonumber(fields[8])
            log("Unresolved order "..fields[1].." BuckMe "..(current==before and "unchanged" or
                current==before+tonumber(fields[7]) and "matches debit" or "unconfirmed"))
        end
    end
    if CashBridge.pending then CashBridge.poll() end
    if tick%10==0 then tips.flush() end
    if tick==1 or catching or tick%15==0 then
        if pump() then screen.dirty=true end
    end
    local g=vise.gameui
    if tick%120==1 and g.available() then registerApps(g) end
    if tick==60 then log("PASS ticks=60") end
    if tick%300==20 or tick%30==0 and (not marker.verified or not Gear.marker.verified) then
        for _,m in ipairs({marker,Gear.marker}) do
            local ok,err=pcall(updatePlug,m,m.printer and Gear.spot or sellerSpot)
            if not ok then log(m.label.." marker error "..tostring(err)) end
        end
    end
    Gear.atm.hint=false
    sellerTick(tick)
    Gear.tick(tick)
    Gear.syncSkimmerIcons(tick)
    Motion.tick(printing or inspection or Gear.edit)
    if Gear.atm.session then
        local ok,why=pcall(Gear.atm.tick)
        if not ok then Gear.atm.close() log("ATM closed "..tostring(why)) end
        return
    end
    if Gear.edit or (Gear.quietUntil and vise.time.clock()<Gear.quietUntil) then
        -- Consume delayed tile selections so they cannot reopen the app on exit.
        for _,app in ipairs(apps) do
            if app.tile then
                local _,why=g.phone.app_poll(app.tile)
                if why=="not_found" then app.tile=nil end
            end
        end
        return
    end
    if printing or inspection then
        if printing then advancePrint() else advanceInspection() end
        Timer.update()
        return
    end
    for _,app in ipairs(apps) do
        if app.tile then
            local opened,why=g.phone.app_poll(app.tile)
            if opened==app.tile and not mode and not nextMenu and not screen.open and not arrowActive() then
                clearPrompt()
                openPhone(tick,app.tile)
                return
            elseif why=="not_found" then
                if screen.token==app.tile then closePhone() end
                app.tile=nil
            end
        end
    end
    if screen.open then
        local ok,why=pcall(phoneTick,tick)
        if not ok then closePhone() log("failed phone: "..tostring(why)) end
        return
    end
    if nextMenu then
        local pending=nextMenu
        if pending.action=="CardStore" or pending.action=="CheckStore" or pending.returnStock then
            if not Gear.listReady(pending) then return end
            nextMenu=nil
            if context(pending.person)=="Equipment" then offer(nil,pending.action,pending.person) end
            return
        end
        if pending.action=="Ink" then
            if context(pending.person)~="Ink" then nextMenu=nil return end
            if not Gear.listReady(pending) then return end
            nextMenu=nil
            offer(pending.start,"Ink",pending.person,pending.highlight)
            return
        end
        if pending.action=="Dealer" then Gear.loadDealerMenu(pending) return end
        if pending.action=="Category" or pending.action=="Laptop" or pending.action=="Club" or pending.action=="Print" then
            Gear.loadLaptopMenu(pending)
            return
        end
        nextMenu=nil
        if context(pending.person)==pending.action then offer(pending.start,pending.action,pending.person) end
        return
    end
    if mode then updateMenu() return end
    if locked or (Motion.cash and not Motion.cash.done) then clearPrompt() return end
    local atm=Gear.atm
    local pos,me=player()
    if Gear.skimmerPrompt(pos) then return end
    if vise.input.just_pressed("G") and not promptId and not Gear.laptop() then
        atm.tip(atm.capture(pos,me,true,true) or "Stand close and aim at the ATM screen")
        return
    end
    if (not promptId or prompt=="Mailbox") and not Gear.laptop() then
        atm.discover(pos,me,vise.time.clock())
        atm.findMail(pos,vise.time.clock())
        local box=atm.mailTarget(pos)
        if box and not atm.atSite(pos) then
            updatePrompt("Mailbox",box)
            if promptId and interactionPressed("Mailbox") then atm.searchMailbox(pos,box) end
            return
        end
    end
    if prompt=="Mailbox" then updatePrompt(nil,nil) end
    if not atm.atSite(pos) then
        if pos and (atm.cameraLevel or 0)>0 then atm.hint=atm.project(pos,true) end
    elseif not Gear.laptop() then
        clearPrompt()
        Timer.prepare()
        if not atm.project(pos) then return end
        if not atm.logged then log(atm.site.name.." ATM E hint") atm.logged=true end
        if atm.canInteract and interactionPressed("ATM") then
            local machine=atm.capture(pos,me)
            if machine then atm.open(machine) else atm.tip("Aim at the ATM screen") end
        end
        atm.hint=not atm.session
        return
    end
    if tick%15==0 then
        updatePrompt(context())
    elseif anchor and prompt=="Laptop" then
        if Gear.laptop()~=anchor then updatePrompt(nil,nil) end
    elseif anchor and context(anchor)~=prompt then
        updatePrompt(nil,nil)
    end
    if promptId==Gear.rootLabels then
        if not Gear.projectRoot(prompt,anchor) then clearPrompt() return end
        if not Gear.rootX then return end
        Timer.prepare()
    end
    if prompt=="Laptop" then
        if promptId and interactionPressed("Laptop") then
            local at=anchor
            clearPrompt()
            if not Gear.restoreBranch(at) then Gear.openLaptop(at) end
        end
        return
    end
    if promptId and interactionPressed(prompt) then
        local person=anchor
        if context(person)==prompt then
            clearPrompt()
            offer(nil,prompt,person)
        end
    end
end)
vise.ui.on_hud(function()
    Phone.draw()
    if promptId==Gear.rootLabels and Gear.rootX then
        local ok,why=pcall(Gear.drawRoot,"F",Gear.rootLabels[prompt],Gear.rootX,Gear.rootY,1,0,0)
        if not ok then Gear.rootFailed=true log("Menu prompt fallback "..tostring(why)) end
    end
    if Gear.atm.session or Gear.atm.hint then
        local ok,why=pcall(Gear.atm.draw)
        if not ok then Gear.atm.close() log("ATM display unavailable "..tostring(why)) end
    end
    if (printing or inspection) and Timer.fallback then drawProgress() end
    Timer.drawGain()
    drawCheckFlash()
    if Gear.edit then Gear.hud() end

end)
vise.on_unload(function(reason)
    if screen.open then closePhone() end
    if reason~="shutdown" then Gear.atm.close() Motion.clear() Gear.finishPickup(printing) clearPrompt() removeMarker(marker) removeMarker(Gear.marker) Gear.cleanup() end
    if mode then List.close() end
    if reason~="shutdown" then
        for _,app in ipairs(apps) do
            if app.tile then pcall(vise.gameui.phone.app_remove,app.tile) end
        end
    end
end)
vise.ui.on_menu(inspector)
for name,fn in pairs(api) do vise.exports.provide("traplife.bkc."..name,fn) end
log("Exchange "..market.steps.." "..market.price.." cents")
log("READY inventory-only printing")
