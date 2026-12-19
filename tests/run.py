import sys
import lupa.lua51 as lupa
L = lupa.LuaRuntime(unpack_returned_tuples=True)
here = sys.path[0]; base = sys.argv[1] if len(sys.argv) > 1 else here + "/.."
L.execute(open(here + '/stub.lua').read())
toc = [l.strip() for l in open(base + '/OKSMana.toc') if l.strip().endswith('.lua')]
L.execute('NS = {}; ALLOWED = {OKSManaDB=true, SLASH_OKSMANA1=true, SLASH_OKSMANA2=true, OKSMana_OnCompartmentClick=true, OKSManaFrame=true, OKSManaInput=true, OKSManaMinimapButton=true, EDITS=true, LASTTIMER=true, PICKED=true, OKSManaBar=true, OKSManaFlyout=true, OKSManaCdFont=true, OKSManaBarHolder=true, OKSManaTracker=true, DRIVERS=true, WEAPON=true, TICKER=true, INSTANCE=true, RESTING=true, GROUP=true}; setmetatable(_G, {__newindex=function(t,k,v) if not ALLOWED[k] and not tostring(k):match("^OKSMana%a+Button%d+$") then print("NEWGLOBAL "..tostring(k)) end; rawset(t,k,v) end})')
for f in toc:
    fn = L.execute('return function(src, name) local f, err = loadstring(src, name); if not f then error(err) end; return f end')(open(base + '/' + f).read(), f)
    fn('OKSMana', L.globals().NS)
L.execute(open(here + '/scenario.lua').read())
print("ALL OK")
