"""The Claude Code pictures that come from a run's transcript (setup, first request).

usage: python3 -I scenes.py <folder of the fresh-test runs>
Every line is checked to be in the transcript, word for word; "…" marks what is left out.
Writes cap/<wide|narrow>-<scene>.json for render.mjs.
"""
import json
import re
import sys

R = sys.argv[1].rstrip("/") + "/"
tr=open(R+'setup-0.8.7/transcript.md').read()
tx=[]
for l in open(R+'2026-11-29-123419-run/sessions/D1A/transcript.jsonl'):
    d=json.loads(l)
    if d.get('type') in('user','assistant'):
        c=(d.get('message') or {}).get('content')
        if isinstance(c,str): tx.append(c)
        else: tx+= [b['text'] for b in c or [] if b.get('type')=='text']
tx='\n'.join(tx)
B='\x1b[1m'; N='\x1b[22m'; DIM='\x1b[38;2;153;153;153m'; AC='\x1b[38;2;177;185;249m'; FG='\x1b[39m'; BG='\x1b[48;2;55;55;55m'; NB='\x1b[49m'
E='\x1b[38;2;78;186;101m'
def v(s,src):
    """verbatim guard: every piece must be in the run"""
    assert s in src, ('NOT IN RUN',s)
    return s
def md(s):
    s=re.sub(r'\[(#?[^\]]+)\]\((?:task|note|milestone):[^)]*\)',lambda m:AC+m[1].lstrip('#')+FG,s)
    s=re.sub(r'\*\*(.+?)\*\*',lambda m:B+m[1]+N,s)
    s=re.sub(r'`([^`]+)`',lambda m:AC+m[1]+FG,s)
    return s
U=lambda s,src:[('u',v(s,src))]
A=lambda s,src:[('a',md(v(s,src)))]
P=lambda s,src:[('p',md(v(s,src)))]
CUT=[('c','…')]
SC={}
SC['setup-start']=U('/genos:setup',tr)+A("Genos is connected: 20 items changed today, nothing waiting on you, nothing due or overdue.",tr)+CUT+A("One question before I draft the rules: what kind of work is this for you?",tr)+[('p','')]+P("1. **Software** (recommended if you write or review code). Adds the pull request and test rules.",tr)+P("2. **Product, project lead or founder.** Adds the planning and reporting rules.",tr)+P("3. **Research or data.**",tr)+P("4. **Work about people**: sales, support, teaching, studying or hiring.",tr)+P("5. **Other or several.** Tell me which.",tr)+U('software',tr)
SC['setup-where']=A("Where should the Genos rules go?",tr)+[('p','')]+P("- **A (recommended):** `~/.claude/rules/genos.md`. It applies to every project you open and loads by itself.",tr)+P("- **B:** a block in `~/.claude/CLAUDE.md`, your main personal instructions file.",tr)+P("- **C:** `./.claude/rules/genos.md` in this repo, shared with everyone who works in it. Only if the team agreed.",tr)+P("- **D:** a block in `./CLAUDE.local.md`, this project only, git-ignored.",tr)+U('A',tr)
SC['setup-write']=A("Here is the file I would write to `~/.claude/rules/genos.md`. It is new, so the full text is shown.",tr)+CUT+P("Write this to `~/.claude/rules/genos.md`? yes/no",tr)+U('yes',tr)+A("Your Genos rules are written to `~/.claude/rules/genos.md`.",tr)+CUT+P("For software work, run this yourself: `/plugin install genos-engineering@genos`.",tr)+CUT+P("To apply the rules now, quit with `/exit` and run `claude` again.",tr)
SC['work-ask']=U('hey. in the inbox, if i scroll down to an unread item and the "unread" chip disappears, the list jumps back to the top by itself.\nsomething triggers it when it sees i read it. could be the same in other lists too, please check. not urgent but annoying',tx)+A("The cause is visible in the code. Genos has no matching task from the search, so I'll check the board for a parent before creating one.",tx)+A("The board is empty, so there's no duplicate and no parent to use. I'll file the task, then reproduce the bug before changing anything.",tx)+A("Both feeds are confirmed: inbox went from 641 to 0, and activity from 1340 to 0. Now the fix.",tx)+A('While testing I found a second bug: "Mark all read" leaves one item unread. It\'s outside this job, so I\'ll file it rather than fix it, and record the choices I made.',tx)
SC['work-done']=A("The jump is fixed in the inbox, and in the activity feed and chat, which had the same problem. It's committed on the local branch `fix/list-scroll-jump` (`9b7a19e`) but **not merged**, so your checkout still has the bug.",tx)+CUT+P("**Choices to check** (also in [#Decision: where lists sit after they redraw](note:task:457)):",tx)+CUT+P("**Your next step:**",tx)+CUT+P("If it looks right, merge `fix/list-scroll-jump` into `main`, or tell me to. [#POC-1](task:3873) is Pending until then.",tx)
import textwrap
ANSI=re.compile(r'\x1b\[[0-9;]*m')
def vis(s): return len(ANSI.sub('',s))
def wrap(s,w):
    out=[]
    for para in s.split('\n'):
        line=''
        for word in para.split(' '):
            t=(line+' '+word) if line else word
            if vis(t)>w and line: out.append(line); line=word
            else: line=t
        out.append(line)
    return out
def render(items,cols):
    L=[]
    for k,x in items:
        if k=='u':
            if L and L[-1]: L.append('')
            for i,l in enumerate(wrap(x,cols-3)):
                l=('❯ ' if i==0 else '  ')+l
                L.append(BG+l+' '*(cols-vis(l))+NB)
            L.append('')
        elif k=='a':
            if L and L[-1]: L.append('')
            for i,l in enumerate(wrap(x,cols-3)): L.append(('● ' if i==0 else '  ')+l)
        elif k=='p':
            m=re.match(r'(- |\d+\. )',x); ind=' '*len(m[1]) if m else ''
            for i,l in enumerate(wrap(x,cols-3-len(ind))): L.append('  '+(ind if i else '')+l)
        elif k=='c':
            if L and L[-1]: L.append('')
            L+=[DIM+'  …'+FG,'']
        elif k=='q':
            L+=[DIM+'─'*cols+FG,' '+BG+' Rules file '+NB,'']+[B+l+N for l in wrap(x,cols-2)]+['']
        elif k=='o':
            i,a,d=x
            pre='❯ ' if i==0 else '  '
            for j,l in enumerate(wrap(f'{i+1}. {a}',cols-4)): L.append((AC if i==0 else '')+(pre if j==0 else '     ')+l+(FG if i==0 else ''))
            for l in wrap(d,cols-7): L.append('     '+DIM+l+FG)
    while L and not L[-1]: L.pop()
    return L
import sys,os
for n,it in SC.items():
    for tag,c in(('wide',88),('narrow',46)):
        L=render(it,c)
        json.dump({'cols':c,'rows':len(L),'raw':'\r\n'.join(L)},open(f'cap/{tag}-{n}.json','w'))
        if tag=='narrow': print(n,len(L), max(vis(l) for l in L))
