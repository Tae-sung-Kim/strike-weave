// 실전 결과 표. 사용: node table.js 결과.jsonl grid|id
const R=require('fs').readFileSync(process.argv[2],'utf8').trim().split('\n').map(JSON.parse);const ok=r=>r.end==='clear'||r.end==='win';const u=(a,f)=>[...new Set(a.map(f))].sort((p,q)=>p<q?-1:1);const avg=a=>a.length?a.reduce((x,y)=>x+y,0)/a.length:0;
const cell=x=>x.length?`${Math.round(100*avg(x.map(r=>+ok(r))))}% ${Math.round(avg(x.map(r=>r.t)))}s`:'-';
if(process.argv[3]==='grid'){for(const w of u(R,r=>r.weapon)){const A=R.filter(r=>r.weapon===w);console.log('\n'+w+' | '+u(A,r=>r.level).map(l=>'+'+l).join(' | '));for(const s of u(A,r=>r.stage))console.log(s+'단계 | '+u(A,r=>r.level).map(l=>cell(A.filter(r=>r.stage===s&&r.level===l))).join(' | '))}
 console.log('\n끝난 이유',JSON.stringify(u(R,r=>r.end).map(e=>[e,R.filter(r=>r.end===e).length])))}
else for(const k of u(R,r=>r.id)){const x=R.filter(r=>r.id===k);console.log(k.padEnd(28),cell(x),'깬 판 시간',Math.round(avg(x.filter(ok).map(r=>r.t))),'잃은 체력/초',avg(x.map(r=>r.lost/r.t)).toFixed(1),'초당 처치',avg(x.map(r=>r.kills/r.t)).toFixed(2),'이유',u(x,r=>r.end).map(e=>e+x.filter(r=>r.end===e).length).join(' '))}
