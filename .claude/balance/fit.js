// 무작위 조합 결과에서 스킬·룬 하나가 조합의 초당 대미지를 평균 몇 % 바꾸는지 구한다(로그 능형 회귀). 사용: node fit.js 결과.jsonl [요약.json]
const fs=require('fs');const R=fs.readFileSync(process.argv[2],'utf8').trim().split('\n').map(JSON.parse);const out={};
const solve=(A,b)=>{const n=b.length;for(let i=0;i<n;i++){let m=i;for(let r=i+1;r<n;r++)if(Math.abs(A[r][i])>Math.abs(A[m][i]))m=r;[A[i],A[m]]=[A[m],A[i]];[b[i],b[m]]=[b[m],b[i]];for(let r=i+1;r<n;r++){const f=A[r][i]/A[i][i];if(!f)continue;for(let k=i;k<n;k++)A[r][k]-=f*A[i][k];b[r]-=f*b[i]}}const x=Array(n).fill(0);for(let i=n-1;i>=0;i--){let s=b[i];for(let k=i+1;k<n;k++)s-=A[i][k]*x[k];x[i]=s/A[i][i]}return x};
const med=a=>{a=[...a].sort((p,q)=>p-q);return a.length?a[a.length>>1]:0};
const fit=(rows,y)=>{const keys=[...new Set(rows.flatMap(r=>r.f))].sort();const n=keys.length+1,ix=new Map(keys.map((k,i)=>[k,i+1]));const A=Array.from({length:n},()=>Array(n).fill(0)),b=Array(n).fill(0);
 rows.forEach((r,i)=>{const v=[0,...r.f.map(k=>ix.get(k))];for(const p of v){b[p]+=y[i];for(const q of v)A[p][q]++}});for(let i=1;i<n;i++)A[i][i]+=1.5;const x=solve(A,b);let se=0,st=0;const m=y.reduce((a,c)=>a+c,0)/y.length;rows.forEach((r,i)=>{const e=y[i]-x[0]-r.f.reduce((s,k)=>s+x[ix.get(k)],0);se+=e*e;st+=(y[i]-m)**2});return{eff:Object.fromEntries(keys.map((k,i)=>[k,x[i+1]])),r2:1-se/st}};
const pct=v=>Math.round((Math.exp(v)-1)*100);
for(const w of [...new Set(R.map(r=>r.weapon))]){const rs=R.filter(r=>r.weapon===w&&r.id!=='base'),base=R.find(r=>r.weapon===w&&r.id==='base');const D='30_1' in rs[0]?'30':'60';
 const S=r=>r[D+'_1'],G=r=>r[D+'_5'];
 const rows=rs.map(r=>({f:r.id.split(' ').flatMap(e=>{const[s,u]=e.split(':');return u?['S '+s,'R '+u]:['S '+s]})}));
 const one=fit(rows,rs.map(r=>Math.log(Math.max(1,S(r))))),grp=fit(rows,rs.map(r=>Math.log(Math.max(1,G(r)))));
 const norm=(e,p)=>{const k=Object.keys(e).filter(x=>x.startsWith(p));const m=k.reduce((s,x)=>s+e[x],0)/k.length;return Object.fromEntries(k.map(x=>[x.slice(2),e[x]-m]))};
 const s1=norm(one.eff,'S '),s5=norm(grp.eff,'S '),r1=norm(one.eff,'R '),r5=norm(grp.eff,'R ');
 const T=(a,b)=>Object.keys(a).map(k=>[k,pct(a[k]),pct(b[k]),pct((a[k]+b[k])/2)]).sort((p,q)=>q[3]-p[3]);
 out[w]={single:med(rs.map(S)),group:med(rs.map(G)),base:base?[S(base),G(base)]:null,r2:[one.r2,grp.r2].map(v=>+v.toFixed(2)),skills:T(s1,s5),runes:T(r1,r5)};
 console.log(`\n== ${w}: 조합 ${rs.length}, 가운데값 하나 ${out[w].single} 무리 ${out[w].group}, 평타만 ${out[w].base}, 설명력 ${out[w].r2}`);
 console.log('스킬(하나%/무리%/평균%): '+out[w].skills.map(x=>`${x[0]} ${x[1]}/${x[2]}/${x[3]}`).join(', '));console.log('룬: '+out[w].runes.map(x=>`${x[0]} ${x[1]}/${x[2]}`).join(', '))}
if(process.argv[3])fs.writeFileSync(process.argv[3],JSON.stringify(out));
