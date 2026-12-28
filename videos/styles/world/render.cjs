// node render.cjs OUTDIR FIRST STEP COUNT | node render.cjs OUTDIR at T T T
const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),path=require('path');
(async()=>{const [,,o,...a]=process.argv;fs.mkdirSync(o,{recursive:true});const ty={'.html':'text/html','.js':'text/javascript','.json':'application/json','.png':'image/png','.jpg':'image/jpeg'};
const s=http.createServer((q,r)=>{const f=path.join(__dirname,'..',decodeURIComponent(q.url.split('?')[0]).replace(/\.\./g,''));fs.readFile(f,(e,d)=>{r.writeHead(e?404:200,{'content-type':ty[path.extname(f)]||'text/plain'});r.end(d)})}).listen(0,'127.0.0.1');await new Promise(r=>s.on('listening',r));
const b=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']}),p=await b.newPage({viewport:{width:1920,height:1080}});p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>m.type()=='error'&&console.log(m.text()));
await p.goto(`http://127.0.0.1:${s.address().port}/world/index.html`);await p.waitForFunction('window.ready',null,{timeout:60000});
const T=a[0]=='at'?a.slice(1).map((t,i)=>[i,+t]):[...Array(+a[2])].map((_,i)=>{const n=+a[0]+i*+a[1];return[n,n/24]});
for(const [n,t] of T){const d=await p.evaluate(t=>frame(t),t);fs.writeFileSync(`${o}/${String(n).padStart(4,'0')}.jpg`,Buffer.from(d.split(',')[1],'base64'))}
await b.close();s.close()})();
