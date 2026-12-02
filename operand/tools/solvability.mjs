// Solvability check: standard precedence, exact division, integer intermediates.
const OPS=['+','-','*','/'];
function evalExpr(nums,ops){ // precedence: fold * and / first
  let terms=[nums[0]], signs=[];
  for(let i=0;i<ops.length;i++){const o=ops[i],n=nums[i+1];
    if(o==='*') terms[terms.length-1]*=n;
    else if(o==='/'){const t=terms[terms.length-1]; if(n===0||t%n!==0) return null; terms[terms.length-1]=t/n;}
    else {signs.push(o); terms.push(n);} }
  let r=terms[0]; for(let i=0;i<signs.length;i++) r= signs[i]==='+'? r+terms[i+1] : r-terms[i+1];
  return r;
}
function* opSeqs(k){ if(k===0){yield [];return;} for(const s of opSeqs(k-1)) for(const o of OPS) yield [...s,o]; }
const rnd=n=>Math.floor(Math.random()*n);
function genTarget(len,mode){ for(;;){ const d=Array.from({length:len},()=>1+rnd(9));
  const ops=Array.from({length:len-1},()=> mode==='sum'?'+':OPS[rnd(4)]); const v=evalExpr(d,ops); if(v!==null&&v>0&&v<=200) return {d,v}; } }
function solvable(hand,len,target,fixed){ // fixed: map pos->digit
  const free=[...Array(len).keys()].filter(p=>!(p in fixed));
  const used=new Array(hand.length).fill(false), nums=new Array(len);
  for(const p in fixed) nums[p]=fixed[p];
  const seqs=[...opSeqs(len-1)];
  function rec(i){ if(i===free.length){ for(const s of seqs) if(evalExpr(nums,s)===target) return true; return false; }
    const seen=new Set(); for(let h=0;h<hand.length;h++){ if(used[h]||seen.has(hand[h])) continue; seen.add(hand[h]); used[h]=true; nums[free[i]]=hand[h]; if(rec(i+1)) return true; used[h]=false; } return false; }
  return rec(0);
}
const bag=[];for(let d=1;d<=9;d++)for(let c=0;c<4;c++)bag.push(d);
function hand8(){const b=[...bag];for(let i=b.length-1;i>0;i--){const j=rnd(i+1);[b[i],b[j]]=[b[j],b[i]];}return b.slice(0,8);}
for(const mode of ['sum','mixed']) for(const len of [2,3,4,5]) for(const nfix of [0,1]){
  if(nfix>=len) continue; let ok=0,N=len===5?300:1500;
  for(let t=0;t<N;t++){ const {d,v}=genTarget(len,mode); const fixed={}; if(nfix){const p=rnd(len); fixed[p]=d[p];}
    if(solvable(hand8(),len,v,fixed)) ok++; }
  console.log(`targets=${mode.padEnd(5)} len=${len} junctions=${nfix}  solvable from random 8-tile hand: ${(100*ok/N).toFixed(1)}%`);
}
