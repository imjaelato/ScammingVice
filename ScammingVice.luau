-- ScammingVice | offline story mode
local build = "3dcbbbdcfd6b"
local Prompt = require("prompt_helpers")
local World = require("world_helpers")
local Director = require("npc_director")
local List = require("list_menu_helpers")
local call = vise.native.call
-- Fictional collectibles. Only masked strings exist. Never reorder issued IDs.
local levels={
    {"Bronze",100,250,500,1000,50},
    {"Silver",125,250,500,1000,75},
    {"Gold",175,250,500,1000,90},
    {"Platinum",175,400,1000,2000,75},
    {"Premium",250,500,1500,3500,75},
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
local function notify(message,app)
    if not cfg.notifications or not message then return end
    app=app or "BuckCoin"
    local text=app..": "..tostring(message)
    local gui=vise and vise.gameui
    if gui and gui.notice then
        local ok,id=pcall(gui.notice,"toast",app,text,nil,5)
        if ok and id then return end
    end
    if vise and vise.subtitle and vise.subtitle.show then
        pcall(vise.subtitle.show,text,5000)
    end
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
    locked=true
    if cashBefore~=nil then
        local amount=micro/MICRO
        local intent=copyWallet()
        intent.intent=entry..","..cashBefore
        if not put(intent) then return "Storage locked" end
        local after=walletCash(amount)
        if after~=cashBefore+amount then
            if (after==-1 or after==cashBefore) and walletCash(0)==cashBefore then
                locked=not put(wallet)
                return locked and "Recovery required" or (amount<0 and "Cash purchase declined" or "Cash payout declined")
            end
            return "Cash transfer needs review"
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
        local taken=native(bank<0 and "VISE::_BANK_DEBIT" or "VISE::_BANK_CREDIT","i64->i64",math.abs(bank))
        if taken==0 then locked=not put(wallet) return "BuckMe declined" end
        if taken~=math.abs(bank) then return "Transfer needs review" end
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
    {name="Laptop",life=50,repair=150,price=500,model="0x5541C19936A3746B",key="@gear1"},
    {name="Printer",life=25,repair=225,price=750,model="0xDDEA923AA96FDB5E",key="@gear2"},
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
local function plugPixels(printer)
    local pixels=buffer.create(64*64*4)
    local function rect(x,y,w,h,ink)
        for j=y,y+h-1 do
            for i=x,x+w-1 do buffer.writeu32(pixels,(j*64+i)*4,ink) end
        end
    end
    local paper,dark=0xFFFFFFFF,0xFF281323
    if printer then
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
                log(sellerLabel.." marker verified at seller location")
            end
            return
        end
        if native("MAP::DOES_BLIP_EXIST","i32->b",marker.id)~=false then return end
        marker.id,marker.verified=nil,nil
    end
    if not marker.sprite then
        local id,err=map.sprite_add(marker.key,{rgba=plugPixels(marker.printer),width=64,height=64,shape="circle",fit="cover",ground=marker.color,rim=5,rim_color=marker.rim})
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
local function sellerPrice(id) return profiles[id].cost*2 end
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
        if bank and bank>=price then return commit(w,kind,0,0,-price) end
    end
    local balance=walletCash(0)
    if not balance or balance<0 then return "Cash unavailable" end
    if balance<price then return "Not enough cash" end
    return commit(w,kind,0,-price*MICRO,0,balance)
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
function Gear.buyBlanks(person,count)
    if count~=1 and count~=Gear.blankPack then return "Invalid quantity" end
    local price=count*Gear.blankPrice
    if not person or context(person)~="Equipment" then return "Move closer to seller" end
    local balance=walletCash(0)
    if not balance or balance<0 then return "Cash unavailable" end
    if balance<price then return "Not enough cash" end
    local w=copyWallet()
    w.receipts["@blanks"]=tostring(Gear.blanks()+count)
    local result=commit(w,"Blanks"..count,0,-price*MICRO,0,balance)
    if result=="Done" then Gear.flash("blankFlash",true) end
    return result
end
function Gear.buyInk(person,count)
    if not person or context(person)~="Ink" then return "Move closer to the clerk" end
    if count~=1 and count~=5 then return "Invalid quantity" end
    local price=count*Gear.inkPrice
    local w=copyWallet()
    w.receipts["@ink"]=tostring(Gear.ink()+count)
    local result=Gear.payStore(w,"Ink"..count,price)
    if result=="Done" then Gear.flash("inkFlash",true) end
    return result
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
local function alertGuards(teller,action)
    local guards,me=eligibleGuards(teller,action)
    if not guards then return end
    local ordered=0
    for _,h in ipairs(guards) do
        if Director.set_combat_target(h,me) then ordered+=1 end
    end
    log("Guard response requested="..ordered.." eligible="..#guards)
end
local function reportRejection(action)
    local penalty=action=="Cash" and 2 or 1
    local ped=native("PLAYER::PLAYER_PED_ID","->h")
    local stars=ped and native("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",ped)
    if type(stars)~="number" then log("Wanted level unavailable") return end
    if stars<0 or stars>=penalty then return end
    local ok=pcall(call,"PLAYER::SET_PLAYER_WANTED_LEVEL","h,i32->",ped,penalty)
    log(ok and action.." rejection requested wanted level "..penalty or "Wanted level request failed")
end
local function transact(action,id,person)
    if locked or catching then return "Ledger busy" end
    local item=profiles[id]
    if not item then return "Unavailable" end
    local w=copyWallet()
    local q=0
    if action=="Dealer" then
        if not seller or person~=seller or context(person)~="Dealer" then return "Move closer to seller" end
        if unavailable(id) then return "Unavailable" end
        local price=sellerPrice(id)
        local balance=walletCash(0)
        if not balance or balance<0 then return "Cash unavailable" end
        if balance<price then return "Not enough cash" end
        w.bag[id+36]+=1
        return commit(w,"Dealer"..id,0,-price*MICRO,0,balance)
    elseif action=="Info" then
        if unavailable(id) then return "Unavailable" end
        if not person or Gear.laptop()~=person then return "Move closer to laptop" end
        local left=Gear.wifi()
        if left<1 then return "Buy a Wi-Fi adapter at an electronics store or Equipment Plug" end
        w.receipts["@wifi"]=left>1 and tostring(left-1) or nil
        q=infoPrice(id)
        if bag[1]<q then return "Need more BKC" end
        dispose(w,q,0,false)
        w.bag[id+1]+=1
    elseif action=="Print" then
        if not desk(player()) or bag[id+1]<1 then return "Need desk and info" end
        local left=Gear.remaining()
        if left<1 then return "Out of ink" end
        if Gear.blanks()<1 then return "Out of blank checks" end
        Gear.wear(w)
        w.receipts["@blanks"]=tostring(Gear.blanks()-1)
        local count=math.ceil((left-1)/Gear.printsPerCartridge)
        w.receipts["@ink"]=tostring(count)
        w.receipts["@inkUsed"]=tostring(count*Gear.printsPerCartridge-(left-1))
        w.bag[id+1]-=1
        w.bag[id+36]+=1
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
    if action=="Print" and result=="Done" then
        Gear.flash("blankFlash",false)
        Gear.clearBroken()
    end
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
    if tier then
        for id=(tier-1)*7+1,tier*7 do
            if unavailable(id) then table.insert(ids,id) end
        end
    else
        for i,item in ipairs(Gear.items) do
            if wallet.receipts[item.key] then table.insert(ids,-i) end
        end
        if Gear.wifi()>0 or wallet.receipts[Gear.items[1].key] then table.insert(ids,"wifi") end
        if Gear.blanks()>0 then table.insert(ids,"blanks") end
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
    local function row(y,a,b,selected)
        band(y,25)
        if a=="" and (not b or b=="") then return end
        focus(y,24,selected)
        local arrow=b==">"
        text(15,y+8,a,selected and accent or white,selected and 1.13 or 1,0,
            b and b~="" and not arrow and 100 or 181)
        right(y+8,b or "",selected and white or grey,arrow and 1.2 or 1,94)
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
            if detail then row(62,levels[screen.tier][1],"OWNED") end
            for i,id in ipairs(ids) do
                local y=top+(i-1)*25
                if detail then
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
                    local item=Gear.items[-id]
                    row(y,item.name,Gear.uses(item)==0 and "Broken" or item.pos and "Pick up" or "Place",screen.row==i)
                else
                    row(y,levels[id][1],held(countTier(id,1),countTier(id,36)),screen.row==i)
                end
            end
            local y=top+#ids*25
            if detail then
                local item=profiles[ids[screen.row]]
                if y<262 then band(y,262-y) end
                row(262,"Routing",item.routing)
                row(287,"Checking",item.checking)
                row(312,"Check amount","$"..item.amount)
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
                    local payout=parts[3]:match("^Wallet%d+$") or parts[3]:match("^Dealer%d+$") or parts[3]:match("^Gear%d+$") or parts[3]:match("^Ink%d+$") or parts[3]=="Wifi1" or parts[3]:match("^Blanks%d+$") or parts[3]:match("^Repair%d+$")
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
    if result=="Done" then
        notify(order.buy and "Purchase complete" or "Sale complete")
        navigate("market")
    else
        notify(result)
    end
end
local function viceNotify(message) notify(message,"ScammingVice") end
-- Private receipt keys cannot collide with partner transfers.
-- Existing items have no wear record and start with their full lifespan.
function Gear.uses(item)
    return tonumber(wallet.receipts[item.key.."Life"]) or item.life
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

function Gear.restore()
    for _,item in ipairs(Gear.items) do
        local value=wallet.receipts[item.key]
        item.pos=nil
        if value and value~="bag" and Gear.uses(item)>0 then
            local coords=string.split(value,",")
            assert(#coords==4,"Invalid equipment position")
            for i,v in ipairs(coords) do coords[i]=assert(tonumber(v),"Invalid coordinate") end
            item.pos=coords
        end
    end
end
Gear.restore()

function Gear.buy(i)
    local item=Gear.items[i]
    if not item or not Gear.vendor or context(Gear.vendor)~="Equipment" then return "Move closer to seller" end
    if wallet.receipts[item.key] and Gear.uses(item)>0 then return "Already owned" end
    local balance=walletCash(0)
    if not balance or balance<0 then return "Cash unavailable" end
    if balance<item.price then return "Not enough cash" end
    local w=copyWallet()
    w.receipts[item.key]="bag"
    w.receipts[item.key.."Life"]=tostring(item.life)
    return commit(w,"Gear"..i,0,-item.price*MICRO,0,balance)
end

function Gear.repairStatus(item)
    if not item or not wallet.receipts[item.key] then return "Not owned" end
    if item.pos or wallet.receipts[item.key]~="bag" then return "Pick up first" end
    if Gear.uses(item)>=item.life then return "No repair needed" end
end

function Gear.repair(person,i)
    if not person or context(person)~="Ink" then return "Move closer to the clerk" end
    local item=Gear.items[i]
    local reason=Gear.repairStatus(item)
    if reason then return reason end
    local w=copyWallet()
    w.receipts[item.key.."Life"]=tostring(item.life)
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
for i,item in ipairs(Gear.items) do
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
    if item==Gear.items[1] then
        box(0,0.012,0.38,0.26,0.024)
        box(0.12,0.14,0.38,0.018,0.24)
    else
        box(0,0.10,0.45,0.34,0.20)
        box(0,0.22,0.43,0.32,0.04)
        box(-0.20,0.045,0.27,0.12,0.02)
    end
end

function Gear.save(item,pos)
    if locked or catching or Gear.uses(item)==0 or not wallet.receipts[item.key] then return false end
    local w=copyWallet()
    w.receipts[item.key]=pos and table.concat(pos,",") or "bag"
    if not put(w) then return false end
    wallet,bag=w,w.bag
    item.pos=pos
    return true
end

function Gear.select(i)
    local item=Gear.items[i]
    local p,me=player()
    if not p or not wallet.receipts[item.key] then return end
    if Gear.uses(item)==0 then viceNotify("Repair "..item.name.." at an electronics store") return end
    if item.pos then
        if not near(p,item.pos,2.8) then viceNotify("Move closer to "..item.name) return end
        if not Gear.save(item,nil) then viceNotify("Storage busy") return end
        Gear.drop(item)
        if not item.request then Gear.finishModel(item,false) end
        screen.dirty=true
        viceNotify(item.name.." picked up")
        return
    end
    local yaw=native("ENTITY::GET_ENTITY_HEADING","h->f32",me)
    if not yaw then viceNotify("Placement unavailable") return end
    local x,y,z=p[1]-1.3*math.sin(yaw),p[2]+1.3*math.cos(yaw),p[3]
    local handset=screen.open and me or nil
    closePhone()
    log("Outline placement selected "..item.name)
    Gear.edit={owner=handset,handset=handset,item=item,pos={x,y,z,yaw},yaw=yaw,other=Gear.items[3-i],next=vise.time.clock()+0.4}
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
function Gear.surface(p,me,yaw)
    local x,y,z=native("CAMERA::GET_GAMEPLAY_CAM_COORD","->v3")
    local pitch,_,heading=native("CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
    if not z or not heading or not me then return end
    local d=12*math.cos(pitch)
    local id=native("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE","v3,v3,i32,h,i32->i32",
        x,y,z,x-d*math.sin(heading),y+d*math.cos(heading),z+12*math.sin(pitch),-1,me,7)
    if not id or id==0 then return end
    local hit,at,normal,entity=buffer.create(16),buffer.create(16),buffer.create(16),buffer.create(16)
    local done=native("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",id,hit,at,normal,entity,false)
    if done~=2 or buffer.readi32(hit,0)==0 or not (buffer.readf32(normal,8)>=0.9) then return end
    local target={buffer.readf32(at,0),buffer.readf32(at,4),buffer.readf32(at,8),yaw}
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
    if not e and not Gear.items[1].request and not Gear.items[2].request and not Gear.items[1].pos and not Gear.items[2].pos and t%60~=1
        and not (Gear.cast and Gear.cast:pending_count()>0) then return end
    local p,me=player()
    Gear.shop(t,p)
    for _,item in ipairs(Gear.items) do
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
        local hit=Gear.surface(p,me,e.yaw)
        e.valid=hit~=nil
        if hit then e.pos=hit end
    end
    if confirm then e.mouseReady=false e.released=false end
    if not e.valid or not near(p,e.pos,3.9) then return end
    e.pos[4]=e.yaw
    Gear.outline(e.item,e.pos,true)
    if confirm then
        if not Gear.save(e.item,e.pos) then Gear.cancel("Storage busy") return end
        log("Outline placed "..e.item.name)
        Gear.edit=nil
        viceNotify(Gear.ready(p) and "Workstation ready" or e.item.name.." placed")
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
        if not e.valid then label..="   Aim at a nearby flat surface" end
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
    for _,item in ipairs(Gear.items) do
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
        if tier==0 or tier=="blanks" then return end
        if tier<0 then Gear.select(-tier) return end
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
local function clearPrompt()
    if promptId then Prompt.remove(promptId) end
    promptId,anchor=nil,nil
end
local function updatePrompt(action,target)
    local label=action=="Laptop" and (desk(player()) and "Use Laptop" or "Brians Club") or nil
    if Gear.laptopLabel~=label then clearPrompt() Gear.laptopLabel=label end
    if anchor~=target or prompt~=action or (promptId and not Prompt.exists(promptId)) then clearPrompt() end
    prompt=action
    if not target or promptId then return end
    local id
    if action=="Laptop" then
        id=Prompt.at(target[1],target[2],target[3]+0.55,label)
    else
        id=Prompt.on(target,action=="Ink" and "Ink, Wi-Fi & Repairs" or action=="Equipment" and "Buy Equipment" or action=="Dealer" and "Buy Checks" or "Cash Checks",0,0,0.55)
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
local nextMenu,dealerStock
-- Keep the laptop list independent of the printer and phone input.
function Gear.clubOpen(at,tier)
    if not at or Gear.laptop()~=at then return end
    local rows={}
    choices={}
    Gear.quotes={}
    if tier then
        for i=1,7 do
            local id=(tier-1)*7+i
            local p=profiles[id]
            local price=infoPrice(id)
            local owned=unavailable(id)
            Gear.quotes[id]=price
            choices[i]=id
            rows[i]={text=p.name.." | $"..p.amount.." | "..(owned and "Owned" or fmt(price).." BKC"),enabled=not owned}
        end
    else
        for i,t in ipairs(levels) do
            choices[i]=i
            rows[i]={text=t[1].." | Checks $"..t[4].."-"..t[5],enabled=true}
        end
    end
    local opened,why=List.open(rows,{stay_open=true})
    if opened then
        mode="Club"
        Gear.clubDesk, Gear.clubTier=at,tier
        Gear.clubReady=vise.time.clock()+.45
        log("Laptop Brians Club "..(tier and levels[tier][1] or "tiers"))
    else
        log("Laptop menu unavailable "..tostring(why))
        viceNotify("Laptop menu unavailable. Try again.")
    end
end
function Gear.clubUpdate()
    local at,tier=Gear.clubDesk,Gear.clubTier
    if not at or Gear.laptop()~=at then List.close() mode=nil return end
    local event,i=List.update()
    if event=="back" or not List.is_open() then
        mode=nil
        if event=="back" and (tier or (Gear.clubParent and desk(player()))) then nextMenu={action=tier and "Club" or "Laptop",desk=at} end
        return
    end
    if event~="picked" or not choices[i] or vise.time.clock()<Gear.clubReady then return end
    local id=choices[i]
    if not tier or infoPrice(id)>Gear.quotes[id] then
        if tier then viceNotify("BKC price changed. Prices refreshed.") end
        List.close()
        mode=nil
        nextMenu={action="Club",desk=at,start=tier or id}
        return
    end
    if unavailable(id) then List.set_enabled(i,false) return end
    Gear.clubReady=vise.time.clock()+1
    local result=trade("Info",id,at)
    if result=="Done" then
        List.set_enabled(i,false)
        if Gear.wifi()==0 then
            viceNotify("Profile purchased. Wi-Fi adapter worn out")
            return
        end
    end
    viceNotify(result=="Done" and "Profile purchased: "..profiles[id].name or result)
end
function Gear.wifiRow(rows,action)
    local wifiOwned=Gear.wifi()>0
    table.insert(rows,{text="Wi-Fi adapter  |  "..(wifiOwned and "Owned" or "$"..Gear.wifiPrice[action]..(action=="Equipment" and " cash" or "")),enabled=not wifiOwned})
    table.insert(choices,0)
end
function Gear.openLaptop(at)
    if not at or Gear.laptop()~=at then return end
    Gear.clubParent=not not desk(player())
    if not Gear.clubParent then Gear.clubOpen(at) return end
    local rows={{text="Brians Club",enabled=true},{text="Print Checks",enabled=true}}
    if List.open(rows,{stay_open=true}) then
        mode,menuPerson="Laptop",nil
        Gear.clubDesk=at
        log("Use Laptop menu")
    end
end
function Gear.laptopUpdate()
    local at=Gear.clubDesk
    if not at or Gear.laptop()~=at then List.close() mode=nil return end
    local event,i=List.update()
    if event=="back" or not List.is_open() then mode=nil return end
    if event~="picked" or (i~=1 and i~=2) then return end
    if not desk(player()) then
        List.close()
        mode=nil
        Gear.clubParent=false
        nextMenu={action="Club",desk=at}
        return
    end
    List.close()
    mode=nil
    nextMenu={action=i==1 and "Club" or "Print",desk=at}
end
local function offer(start,action,person)
    action=action or prompt
    if action=="Ink" then
        choices={1,5}
        local rows={}
        for i,n in ipairs(choices) do
            rows[i]={text="Ink x"..n.."  |  "..(n*Gear.printsPerCartridge).." prints  |  $"..n*Gear.inkPrice,enabled=true}
        end
        for i,item in ipairs(Gear.items) do
            local reason=Gear.repairStatus(item)
            table.insert(rows,{text="Repair "..item.name.."  |  "..(reason or "$"..item.repair),enabled=not reason})
            table.insert(choices,5+i)
        end
        Gear.wifiRow(rows,action)
        if List.open(rows,{stay_open=true}) then mode,menuPerson=action,person end
        return
    end
    if action=="Equipment" then
        local rows={}
        choices={}
        for i,item in ipairs(Gear.items) do
            local broken=Gear.uses(item)==0
            local owned=wallet.receipts[item.key] and not broken
            rows[i]={text=(broken and "Replace " or "")..item.name..(owned and "  |  Owned" or "  |  $"..item.price.." cash"),enabled=not owned}
            choices[i]=i
        end
        Gear.wifiRow(rows,action)
        for _,count in ipairs({1,Gear.blankPack}) do
            table.insert(rows,{text="Blank checks x"..count.."  |  $"..(count*Gear.blankPrice).." cash",enabled=true})
            table.insert(choices,#Gear.items+count)
        end
        if List.open(rows,{stay_open=true}) then mode,menuPerson=action,person end
        return
    end
    local ids={}
    local oversized=false
    for id,item in ipairs(profiles) do
        if action=="Dealer" then
            if not unavailable(id) then table.insert(ids,id) end
        elseif bag[id+(action=="Print" and 1 or 36)]>0 then
            if action=="Staff" and item.amount>STAFF_LIMIT then oversized=true
            else table.insert(ids,id) end
        end
    end
    if #ids==0 and not (action=="Dealer" and start and dealerStock) then
        if action=="Print" then nextMenu={action="Laptop",desk=Gear.clubDesk} end
        viceNotify(action=="Dealer" and "No checks available" or oversized and "Staff limit $1,000 per check" or action=="Print" and "No info to print" or "No checks to cash")
        return
    end
    -- Keep the same rows across pages until the player leaves the seller.
    if action=="Dealer" then
        if not start then dealerStock=ids end
        ids=dealerStock or ids
    end
    pageStart=start or 1
    choices={}
    local rows={}
    for j=pageStart,math.min(pageStart+7,#ids) do
        local id=ids[j]
        local p=profiles[id]
        table.insert(choices,id)
        local label=(action=="Staff" and "Cash" or action).." "..p.name.." $"..p.amount
        if action=="Dealer" then
            label=levels[p.tier][1].." $"..p.amount.."  |  Pay $"..sellerPrice(id).." cash"
        end
        table.insert(rows,{text=label,enabled=action~="Dealer" or not unavailable(id)})
    end
    if pageStart>1 then table.insert(choices,-8) table.insert(rows,{text="Previous",enabled=true}) end
    if pageStart+7<#ids then table.insert(choices,-9) table.insert(rows,{text="Next",enabled=true}) end
    if List.open(rows,{stay_open=action=="Dealer"}) then mode,menuPerson=action,person log(action.." menu") end
end
local printing
local PRINT_SECONDS=7
local function beginPrint(id)
    local target=desk(player())
    if printing or locked or not target or bag[id+1]<1 then return end
    if Gear.remaining()<1 then viceNotify("Out of ink - visit the electronics store") return end
    if Gear.blanks()<1 then viceNotify("Out of blank checks - visit the Equipment Plug") return end
    printing={id=id,target=target,start=vise.time.clock()}
    prompt=nil
    clearPrompt()
end
local function advancePrint()
    local job=printing
    local cancelled=locked or desk(player())~=job.target
    if not cancelled and vise.time.clock()-job.start<PRINT_SECONDS then return end
    printing=nil
    local result=cancelled and "Printing cancelled" or trade("Print",job.id)
    if result~="Done" then viceNotify(result) return end
    local broken={}
    for _,item in ipairs(Gear.items) do
        if Gear.uses(item)==0 then table.insert(broken,item.name) end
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
    prompt=nil
    clearPrompt()
end
local function advanceInspection()
    local job=inspection
    local action,person=context(job.person)
    if locked or action~=job.action or person~=job.person then
        inspection=nil
        viceNotify("Inspection cancelled")
        return
    end
    if vise.time.clock()-job.start<INSPECT_SECONDS then return end
    inspection=nil
    local result=trade(job.action,job.id,job.person)
    viceNotify(result=="Done" and "Cash received: $"..profiles[job.id].amount or result)
end
-- Condensed HUD capitals. Measured prompt cap height is 18 px at 1080p.
-- Cache each fixed label once, then scale the complete line with the viewport.
local progressArt={}
local function progressCanvas(label)
    local ui=vise.ui
    if not ui.canvas_create then return end
    if progressArt[label]~=nil then return progressArt[label] end
    progressArt[label]=false
    local widths={I=4,[" "]=4,T=10,Y=10}
    local width=-3
    for i=1,#label do width+=(widths[label:sub(i,i)] or 10)+3 end
    local id=ui.canvas_create(width*2,36)
    if not id then return end
    local pixels=buffer.create(width*2*36*4)
    local offset=0
    for i=1,#label do
        local ch=label:sub(i,i)
        local w=widths[ch] or 10
        for j=0,35 do
            local y=(j+0.5)/2
            for k=0,w*2-1 do
                local x=(k+0.5)/2
                local l,r=x<3.5,x>6.5
                local top,mid,base=y<3,math.abs(y-9)<1.5,y>15
                local edge=math.max(0,4-x,x-6)^2+math.max(0,4-y,y-14)^2<=16
                local bowl=y<10 and (x<6 or (x-6)^2+math.max(0,4-y,y-6)^2<=16)
                    and (y<3 or y>7 or r)
                local ink=false
                if ch=="I" then ink=true
                elseif ch=="A" then ink=math.abs(math.abs(x-5)-(1.25+y*.145))<1.6 or (y>10 and y<13)
                elseif ch=="B" then ink=l or bowl or (y>=8 and (x<6 or (x-6)^2+math.max(0,12-y,y-14)^2<=16) and (mid or base or r))
                elseif ch=="U" then ink=(y<14 and (l or r)) or (y>=14 and edge and (l or r or base))
                elseif ch=="L" then ink=l or base
                elseif ch=="T" then ink=top or math.abs(x-5)<1.75
                elseif ch=="Y" then ink=math.abs(math.abs(x-5)-math.max(0,3.5-y*0.37))<1.75
                elseif ch=="P" then ink=l or bowl
                elseif ch=="R" then ink=l or bowl or (y>=8 and math.abs(x-5.7-(y-8)*0.28)<1.8)
                elseif ch=="N" then ink=x<3 or x>7 or math.abs(x-2-y/3)<1.5
                elseif ch=="H" then ink=l or r or mid
                elseif ch=="E" then ink=l or top or base or (mid and x<9)
                elseif ch=="K" then ink=l or math.abs(x-3-math.abs(y-9)*0.65)<1.9
                elseif ch=="S" then ink=edge and (top or base or (y<7 and l) or (y>11 and r)
                    or (y<5 and r) or (y>13 and l) or math.abs(y-6-x*0.6)<1.9)
                elseif ch=="C" or ch=="G" then
                    ink=edge and (top or base or l or (r and (y<6 or y>12))
                        or (ch=="G" and ((r and y>8) or (x>4.5 and y>8 and y<11))))
                end
                if ink then buffer.writeu32(pixels,((j*width+offset)*2+k)*4,0xFFFFFFFF) end
            end
        end
        offset+=w+3
    end
    if not ui.canvas_update(id,pixels) then ui.canvas_destroy(id) return end
    progressArt[label]={id=id,width=width}
    return progressArt[label]
end
local function drawProgress()
    local job=inspection or printing
    local elapsed=vise.time.clock()-job.start
    local ratio=math.clamp(elapsed/(inspection and INSPECT_SECONDS or PRINT_SECONDS),0,1)
    local label=inspection and "INSPECTING CHECK" or elapsed<4 and "TYPING" or "PRINTING CHECK"
    local ui=vise.ui
    local w,h=ui.viewport_size()
    local x,y=floor(w/2),floor(h*0.08)
    local art=progressCanvas(label)
    local height=math.max(1,math.round(h/60))
    local shadow=math.max(1,math.round(h/1080))
    local drawn=false
    if art then
        local width=math.round(art.width*h/1080)
        local left=math.round(x-width/2)
        ui.canvas_draw(art.id,left+shadow,y+shadow,width,height,0,0,0,1)
        drawn=ui.canvas_draw(art.id,left,y,width,height,1,1,1,1)
    end
    if not drawn then
        local size=math.round(height*1.35)
        ui.draw_text_px(x+shadow,y+shadow,label,size,0,0,0,1,2,1)
        ui.draw_text_px(x,y,label,size,1,1,1,1,2,1)
    end
    local barY=y+height+7
    ui.draw_rect(x-121,barY,242,6,0,0,0,0.8,2)
    if ratio>0 then ui.draw_rect(x-120,barY+1,math.max(1,floor(240*ratio)),4,1,1,1,1,1) end
end
local function drawCheckFlash()
    if not checkFlash and not Gear.blankFlash and not Gear.inkFlash then return end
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
    Gear.blankFlash=draw(Gear.blankFlash,"blank")
    Gear.inkFlash=draw(Gear.inkFlash,"ink")
end
-- The floating printer prompt is visual only. Its native activation accepts other inputs.
local function interactionPressed(action)
    if action=="Laptop" then return vise.input.just_pressed("F") end
    return (action=="Cash" or action=="Staff" or action=="Dealer" or action=="Equipment" or action=="Ink") and (vise.input.just_pressed("E") or vise.input.pad_just_pressed("DPAD_RIGHT"))
end
local function updateMenu()
    if mode=="Laptop" then Gear.laptopUpdate() return end
    if mode=="Club" then Gear.clubUpdate() return end
    if mode=="Print" and (not desk(player()) or Gear.laptop()~=Gear.clubDesk) then
        List.close()
        mode=nil
        return
    end
    if mode then
        if menuPerson and context(menuPerson)~=mode then
            List.close()
            mode,menuPerson=nil,nil
            return
        end
        local event,i=List.update()
        if event=="picked" and i then
            local id=choices[i]
            if id and id<0 then
                if mode=="Dealer" then List.close() end
                nextMenu={start=pageStart+(id==-8 and -8 or 8),action=mode,person=menuPerson,desk=Gear.clubDesk}
            elseif (mode=="Equipment" or mode=="Ink") and id==0 then
                local result=Gear.buyWifi(menuPerson)
                if result=="Done" then List.set_enabled(i,false) end
                viceNotify(result=="Done" and "Wi-Fi adapter equipped" or result)
                return
            elseif id and mode=="Ink" and id>5 then
                local index=id-5
                local result=Gear.repair(menuPerson,index)
                if result=="Done" then List.set_enabled(i,false) end
                viceNotify(result=="Done" and Gear.items[index].name.." repaired" or result)
                return
            elseif id and mode=="Ink" then
                local result=Gear.buyInk(menuPerson,id)
                viceNotify(result=="Done" and "Printer ink +"..id.."  |  "..Gear.remaining().." prints left" or result)
                return
            elseif mode=="Equipment" and id and id>#Gear.items then
                local count=id-#Gear.items
                local result=Gear.buyBlanks(menuPerson,count)
                viceNotify(result=="Done" and "Blank checks +"..count.."  |  Owned "..Gear.blanks() or result)
                return
            elseif id and mode=="Equipment" then
                local result=Gear.buy(id)
                if result=="Done" then List.set_enabled(i,false) end
                viceNotify(result=="Done" and Gear.items[id].name.." added to Inventory" or result)
                return
            elseif id and mode=="Dealer" then
                if unavailable(id) then
                    List.set_enabled(i,false)
                    return
                end
                local result=trade(mode,id,menuPerson)
                if result=="Done" then List.set_enabled(i,false) end
                viceNotify(result=="Done" and ("Bought "..profiles[id].name.." check for $"..sellerPrice(id)) or result)
                return
            elseif id and mode=="Print" then beginPrint(id)
            elseif id then
                beginInspection(mode,id,menuPerson)
            end
            mode,menuPerson=nil,nil
        elseif event=="back" or not List.is_open() then
            if event=="back" and mode=="Print" then nextMenu={action="Laptop",desk=Gear.clubDesk} end
            mode,menuPerson=nil,nil
        end
        return
    end
end
vise.on_tick(function()
    tick+=1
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
    sellerTick(tick)
    Gear.tick(tick)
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
    if printing then advancePrint() return end
    if inspection then advanceInspection() return end
    for _,app in ipairs(apps) do
        if app.tile then
            local opened,why=g.phone.app_poll(app.tile)
            if opened==app.tile and not mode and not nextMenu and not screen.open then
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
        nextMenu=nil
        if pending.action=="Laptop" then Gear.openLaptop(pending.desk) return end
        if pending.action=="Print" then
            if pending.desk and Gear.laptop()==pending.desk and desk(player()) then offer(pending.start,"Print") end
            return
        end
        if pending.action=="Club" then Gear.clubOpen(pending.desk,pending.start) return end
        if context(pending.person)==pending.action then offer(pending.start,pending.action,pending.person) end
        return
    end
    if mode then updateMenu() return end
    if locked then clearPrompt() return end
    if tick%15==0 then
        updatePrompt(context())
    elseif anchor and prompt=="Laptop" then
        if Gear.laptop()~=anchor then updatePrompt(nil,nil) end
    elseif anchor and context(anchor)~=prompt then
        updatePrompt(nil,nil)
    end
    if prompt=="Laptop" then
        if promptId and interactionPressed("Laptop") then
            local at=anchor
            clearPrompt()
            Gear.openLaptop(at)
        end
        return
    end
    if promptId and (Prompt.pressed(promptId) or interactionPressed(prompt)) then
        local person=anchor
        if context(person)==prompt then
            clearPrompt()
            offer(nil,prompt,person)
        end
    end
end)
vise.ui.on_hud(function()
    Phone.draw()
    if printing or inspection then drawProgress() end
    drawCheckFlash()
    if Gear.edit then Gear.hud() end

end)
vise.on_unload(function(reason)
    if screen.open then closePhone() end
    if reason~="shutdown" then clearPrompt() removeMarker(marker) removeMarker(Gear.marker) Gear.cleanup() end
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
