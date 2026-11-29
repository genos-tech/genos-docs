// Draw cap/*.json with a real terminal renderer (xterm.js in Chrome) and write WebP pictures.
// usage: npm i @xterm/xterm@5.5.0 playwright-core@1.49.0 && node render.mjs <out folder>
// Needs Google Chrome and python3 with Pillow. Copy the pictures to genos-frontend
// public/lp/quickstart/term/ and their sizes (sizes.json) to src/lp/quickstart/shotSizes.json.
import { chromium } from "playwright-core"; import fs from "node:fs"; import {execFileSync} from "node:child_process";
const OUT=process.argv[2]; fs.mkdirSync(OUT,{recursive:true});
const crop={scope:[/Plugins\s+Discover/,/Esc to go back/],installed:[/plugin marketplace add/,/Installed genos/],mcp2:[/plugin:genos:genos/,/Esc to go back/]};
const b=await chromium.launch({executablePath:"/usr/bin/google-chrome",args:["--no-sandbox"]});
const sizes={};
for(const f of fs.readdirSync("cap").filter(f=>/^(wide|narrow)-/.test(f)&&!/-mcp\.json/.test(f))){
 const {cols,rows,raw}=JSON.parse(fs.readFileSync("cap/"+f)); const name=f.replace(".json",""); const [,w,s]=/^(wide|narrow)-(.*)$/.exec(name);
 const p=await b.newPage({viewport:{width:1100,height:1200},deviceScaleFactor:2});
 await p.setContent(`<body style="margin:0;background:#1a1b1e"><div id=t style="display:inline-block"></div></body>`);
 await p.addStyleTag({path:"node_modules/@xterm/xterm/css/xterm.css"}); await p.addScriptTag({path:"node_modules/@xterm/xterm/lib/xterm.js"});
 await p.addStyleTag({content:".xterm-cursor{background:transparent!important;outline:none!important;color:inherit!important}.xterm-viewport{overflow:hidden!important;background:transparent!important}"});
 const lines=await p.evaluate(({cols,rows,raw})=>new Promise(r=>{const t=new Terminal({cols,rows,fontSize:14,lineHeight:1.32,fontFamily:'"DejaVu Sans Mono"',allowTransparency:true,theme:{background:'#1a1b1e',foreground:'#e6e6e6'},cursorStyle:'bar',cursorInactiveStyle:'none',scrollback:500}); t.open(document.getElementById('t')); t.write(raw+'\x1b[?25l',()=>setTimeout(()=>{const o=[];const bf=t.buffer.active;for(let i=0;i<rows;i++)o.push(bf.getLine(bf.viewportY+i)?.translateToString(true)??'');r(o)},400))}),{cols,rows,raw});
 const box=await p.locator('.xterm-screen').boundingBox(); const rh=box.height/rows;
 let a=0,z=rows-1; const c=crop[s]; if(c){a=lines.findIndex(l=>c[0].test(l)); z=lines.findIndex((l,i)=>i>=a&&c[1].test(l)); if(a<0||z<0){console.log('crop miss',name,lines.join('\n'));continue;}}
 // pad: draw by clip then add padding through a wrapper page
 const png=await p.screenshot({clip:{x:box.x,y:box.y+a*rh,width:box.width,height:(z-a+1)*rh}});
 const W=Math.ceil(box.width)+40,H=Math.ceil((z-a+1)*rh)+36;
 const q=await b.newPage({viewport:{width:W,height:H},deviceScaleFactor:2});
 await q.setContent(`<body style="margin:0;background:#1a1b1e"><img style="position:absolute;left:20px;top:18px;width:${box.width}px" src="data:image/png;base64,${png.toString('base64')}">`);
 await q.waitForTimeout(150); const buf=await q.screenshot(); await q.close(); await p.close();
 fs.writeFileSync(`/tmp/_${process.pid}.png`,buf);
 const out=`${OUT}/${s}${w==='narrow'?'-narrow':''}.webp`;
 execFileSync("python3",["-c",`from PIL import Image;Image.open('/tmp/_${process.pid}.png').convert('RGB').save('${out}',quality=86,method=6)`]);
 sizes[s+(w==='narrow'?'-narrow':'')]=[W,H]; console.log(out,W,H,fs.statSync(out).size);
}
fs.writeFileSync(OUT+"/sizes.json",JSON.stringify(sizes,null,1)); await b.close();
