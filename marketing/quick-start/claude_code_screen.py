"""Record the real Claude Code screens of the quick start page (install, /mcp) in an empty home.

usage: python3 claude_code_screen.py <cols> <rows> <wide|narrow>    (88 30 wide, 46 46 narrow)
Needs pexpect and pyte. Signs in to nothing and calls no model: the API key is a placeholder, and it
stops before Authenticate, so no app is registered with Genos. Writes cap/<tag>-<screen>.json.
"""
import json, os, shutil, sys, time

import pexpect
import pyte

H=os.path.abspath('home')
class T:
    def __init__(s,cols,rows):
        s.cols,s.rows=cols,rows
        env={'HOME':H,'PATH':os.environ['PATH'],'TERM':'xterm-256color','COLORTERM':'truecolor','LANG':'en_US.UTF-8','ANTHROPIC_API_KEY':'local-ui-only-not-a-key','CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC':'1','DISABLE_AUTOUPDATER':'1','BROWSER':'/bin/true'}
        s.p=pexpect.spawn('claude',cwd=H+'/pocketboard',env=env,dimensions=(rows,cols),timeout=5)
        s.raw=b''; s.scr=pyte.Screen(cols,rows); s.st=pyte.ByteStream(s.scr)
    def pump(s,sec):
        end=time.time()+sec
        while time.time()<end:
            try:
                b=s.p.read_nonblocking(65536,0.2); s.raw+=b; s.st.feed(b)
            except pexpect.TIMEOUT: pass
            except pexpect.EOF: return
    def send(s,x,sec=1.5): s.p.send(x); s.pump(sec)
    def show(s,tag):
        print(f'--- {tag}'); print('\n'.join(l.rstrip() for l in s.scr.display if l.strip()))
    def save(s,name): open(f'cap/{name}.json','w').write(json.dumps({'cols':s.cols,'rows':s.rows,'raw':s.raw.decode('utf8','replace')}))


os.makedirs('cap', exist_ok=True)
cols=int(sys.argv[1]); rows=int(sys.argv[2]); tag=sys.argv[3]
shutil.rmtree('home',ignore_errors=True); os.makedirs('home/pocketboard')
t=T(cols,rows); t.pump(5); t.send('\x1b[B',0.5); t.send('\r',2); t.send('\x1b[A',0.5); t.send('\r',2); t.send('\r',2.5); t.send('\x1b[B',0.5); t.send('\r',4)
def snap(n): t.show(n); t.save(f'{tag}-{n}')
t.send('/plugin marketplace add genos-tech/genos-claude-plugin',2); t.send('\r',14)
t.send('/plugin install genos@genos',2); t.send('\r',5); snap('scope')
t.send('\r',14); snap('installed')
t.send('/mcp',2); t.send('\r',6); snap('mcp')
t.send('\r',3); snap('mcp2')
t.p.close(force=True)
