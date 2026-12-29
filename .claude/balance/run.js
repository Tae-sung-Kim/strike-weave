// 측정 일꾼: 작업 배열(JSON)을 여러 개 동시에 돌리고 결과를 한 줄에 하나씩(jsonl) 쓴다.
// 사용: node .claude/balance/run.js 작업.json 결과.jsonl [동시 실행 수] [한 작업 제한 초]
const {execFile}=require('child_process'),fs=require('fs'),os=require('os'),path=require('path');
const [,,inF,outF,par='8',lim='100']=process.argv;
const godot=process.env.GODOT_BIN||'godot';const root=path.resolve(__dirname,'../..');
const jobs=JSON.parse(fs.readFileSync(inF,'utf8'));let i=0,bad=0,n=0;const t0=Date.now();fs.writeFileSync(outF,'');
const one=()=>new Promise(done=>{if(i>=jobs.length)return done(false);const j=jobs[i++];
 execFile(godot,['--headless','--fixed-fps','60','res://.claude/balance/bal.tscn','--',JSON.stringify(j)],{cwd:root,timeout:+lim*1000,maxBuffer:1e9},(e,o,se)=>{
  const L=((o||'').match(/^BAL .*$/gm)||[]).map(x=>x.slice(4));const err=/SCRIPT ERROR.*/.exec((o||'')+(se||''));
  if(!L.length||err){bad++;if(bad<4)console.log('실패',JSON.stringify(j).slice(0,160),err?err[0]:'결과 없음')}
  for(const l of L){fs.appendFileSync(outF,l+'\n');n++}done(true)})});
Promise.all(Array.from({length:+par},async()=>{while(await one());})).then(()=>{
 const ud=path.join(process.env.APPDATA||os.homedir(),'strike-weave');try{for(const f of fs.readdirSync(ud))if(/^zz_tmp_bal_/.test(f))fs.unlinkSync(path.join(ud,f))}catch{}
 console.log(`작업 ${jobs.length}, 결과 ${n}, 실패 ${bad}, ${((Date.now()-t0)/1000).toFixed(0)}초`)});
