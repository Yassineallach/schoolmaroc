// Usage: node tools/reach-patterns.mjs <targets.json>  (targets.json: [[lineLength, target], ...] dumped from generated grids)
// For every line length 2-5 and every digit tuple, which targets can some operator sequence hit?
// Then: for each Pattern, the share of real lines (length, target) it can be made on.
import fs from 'fs';
const lines = JSON.parse(fs.readFileSync(process.argv[2]));
const PRIMES = new Set([2,3,5,7]);
const MIN = {scatter:2,pair:2,two_pair:4,distinct:4,parity:3,triple:3,sequence:3,prime_set:3,full_house:5,progression:3,palindrome:4,quad:4,geometric:3,quint:5};
function counts(d){const c={};for(const x of d)c[x]=(c[x]||0)+1;return Object.values(c).sort((a,b)=>b-a);}
function cstep(d){const s=d[1]-d[0];if(Math.abs(s)<2)return false;for(let i=2;i<d.length;i++)if(d[i]-d[i-1]!==s)return false;return true;}
function cratio(d){if(d[0]===0||d[1]%d[0])return false;const r=d[1]/d[0];if(r<2)return false;for(let i=2;i<d.length;i++)if(d[i]!==d[i-1]*r)return false;return true;}
function pal(d){for(let i=0;i<d.length/2;i++)if(d[i]!==d[d.length-1-i])return false;return true;}
function match(id,d){const t=counts(d);switch(id){
 case 'scatter':return true;case 'pair':return t[0]>=2;case 'two_pair':return t.length>=2&&t[0]>=2&&t[1]>=2;
 case 'distinct':return t[0]===1;case 'triple':return t[0]>=3;case 'parity':return d.every(x=>x%2===0)||d.every(x=>x%2===1);
 case 'sequence':return t[0]===1&&Math.max(...d)-Math.min(...d)===d.length-1;case 'prime_set':return d.every(x=>PRIMES.has(x));
 case 'full_house':return t.length===2&&t[0]===3&&t[1]===2;case 'progression':return cstep(d);
 case 'palindrome':return t.length>1&&pal(d);case 'quad':return t[0]>=4;case 'geometric':return cratio(d)||cratio([...d].reverse());
 case 'quint':return t[0]>=5;}}
function ev(n,o){ // precedence, exact division
 const terms=[];let cur=n[0];const signs=[1];
 for(let i=0;i<o.length;i++){const x=n[i+1];
  if(o[i]==='*')cur*=x;else if(o[i]==='/'){if(x===0||cur%x)return null;cur/=x;}
  else{terms.push(cur);signs.push(o[i]==='+'?1:-1);cur=x;}}
 terms.push(cur);let v=0;for(let i=0;i<terms.length;i++)v+=signs[i]*terms[i];return v;}
const OPS=['+','-','*','/'];
const ids=Object.keys(MIN);
const reach={};
for(let k=2;k<=5;k++){
 reach[k]={};for(const id of ids)reach[k][id]=new Set();
 const seqs=[[]];for(let i=0;i<k-1;i++){const n=[];for(const s of seqs)for(const o of OPS)n.push([...s,o]);seqs.splice(0,seqs.length,...n);}
 const d=new Array(k).fill(1);
 while(true){
  const ms=ids.filter(id=>k>=MIN[id]&&match(id,d));
  for(const s of seqs){const v=ev(d,s);if(v!==null&&v>0)for(const id of ms)reach[k][id].add(v);}
  let i=k-1;while(i>=0&&d[i]===9){d[i]=1;i--;}if(i<0)break;d[i]++;
 }
}
const res={};
for(const id of ids){let ok=0,tot=0;for(const[k,t]of lines){tot++;if(k>=MIN[id]&&reach[k][id].has(t))ok++;}res[id]=(100*ok/tot).toFixed(1);}
console.log(JSON.stringify(res,null,0));
// by length
for(let k=2;k<=5;k++){const ls=lines.filter(l=>l[0]===k);const r={};for(const id of ids){if(k<MIN[id])continue;r[id]=(100*ls.filter(l=>reach[k][id].has(l[1])).length/ls.length).toFixed(0);}console.log(k,JSON.stringify(r));}
