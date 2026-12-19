import fs from "node:fs"; import { chromium } from "/Users/kamikenpro/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/index.mjs";
const S="/private/tmp/claude-501/s/381655482917/scratchpad/",O="/Users/kamikenpro/git/genos-split/_ubbriefs/product-hunt/";
// crop = share of the film picture that is product screen (the film's own caption sits below it)
const G=[
 ["1-headline","Just work with your AI as usual.<br>It keeps the record in <b>Genos</b>.","Chat, tasks and notes for your team. Works with Claude.","shots-en-record",0],
 ["2-next-session","A new session reads<br>what was <b>saved</b>.","Claude answers from a decision note written earlier.","clips-next-session",1270,64],
 ["3-reason","A decision keeps<br>its <b>reason</b>.","Open the note and read why, not only what.","clips-decision-reason",1260,28],
 ["4-two-sessions","Two Claude sessions,<br>one <b>task</b>.","The task shows who was just working on it.","clips-two-agents",1660,500],
 ["5-you-choose","<b>You</b> choose what<br>your AI may do.","Pick the teams it can use. Deleting starts off.","clips-you-choose",1335,97],
];
const html=(h,s,img,crop,shift)=>`<!doctype html><meta charset=utf-8><style>*{box-sizing:border-box;margin:0}body{width:1270px;height:760px;overflow:hidden;position:relative;font-family:-apple-system,"SF Pro Display","Helvetica Neue",Arial,sans-serif;color:#1c1730;background:linear-gradient(120deg,#fff 0%,#f4edff 60%,#e6d8ff 100%)}
h1{position:absolute;left:64px;top:50px;font-size:54px;line-height:1.12;letter-spacing:-1px;font-weight:700}h1 b{color:#7822d0}p{position:absolute;left:66px;top:190px;font-size:25px;color:#5b5675}
.l{position:absolute;right:60px;top:56px;width:92px;height:92px;mix-blend-mode:multiply}.c{position:absolute;left:64px;right:64px;top:254px;bottom:0;display:flex;justify-content:center}
.f{overflow:hidden;border-radius:18px 18px 0 0;box-shadow:0 18px 60px rgba(60,20,120,.22);background:#fff;border:1px solid #e0d4f5;border-bottom:0;height:520px}.f div{overflow:hidden}.f img{display:block}</style>
<h1>${h}</h1><p>${s}</p><img class=l src="file://${S}assets/icon-512.png"><div class=c><div class=f><div id=w><img id=i src="file://${S}ph/${img}.webp"></div></div></div>
<script>const i=document.getElementById("i"),w=document.getElementById("w");i.onload=()=>{const W=${crop||830};i.style.width=W+"px";i.style.marginLeft="-${shift||0}px";w.style.width=Math.min(1142,W)+"px";w.style.height="520px";document.title="ok"}</script>`;
const b=await chromium.launch({executablePath:"/Users/kamikenpro/Library/Caches/ms-playwright/chromium_headless_shell-1223/chrome-headless-shell-mac-arm64/chrome-headless-shell"});
const p=await b.newPage({viewport:{width:1270,height:760}});
for(const [n,h,s,img,crop,shift] of G){fs.writeFileSync(S+"g.html",html(h,s,img,crop,shift));await p.goto("file://"+S+"g.html");await p.waitForFunction(()=>document.title==="ok");await p.waitForTimeout(150);await p.screenshot({path:O+n+".png"});}
await p.setViewportSize({width:240,height:240});fs.writeFileSync(S+"g.html",`<body style="margin:0;background:#fff"><img src="file://${S}assets/icon-512.png" width=240 height=240>`);await p.goto("file://"+S+"g.html");await p.waitForTimeout(200);await p.screenshot({path:O+"logo-240.png"});
await p.setViewportSize({width:1300,height:1240});fs.writeFileSync(S+"g.html","<body style='margin:10px;display:grid;grid-template-columns:1fr 1fr;gap:10px'>"+G.map(g=>`<img src="file://${O}${g[0]}.png" style="width:100%">`).join("")+`<img src="file://${O}logo-240.png">`);await p.goto("file://"+S+"g.html");await p.waitForLoadState("networkidle");await p.screenshot({path:S+"gallery.png"});await b.close();
