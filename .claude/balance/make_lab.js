// 무기마다 스킬 5개 + 룬을 무작위로 섞은 조합을 만든다. 사용: node make_lab.js 출력.json [무기당 조합 수] [씨앗] [스킬 강화]
const fs=require('fs'),path=require('path');const root=path.resolve(__dirname,'../..');const [,,out,num='300',sd='1',sl='0']=process.argv;
let x=+sd*7919+1;const rnd=()=>{x=(x*1103515245+12345)&0x7fffffff;return (x>>8)/0x7fffff};const pick=a=>a[Math.min(a.length-1,Math.floor(rnd()*a.length))];
const W={default:0,staff:1,bow:2,battle_mage:3,sniper:4,scepter:5};
const read=f=>fs.readFileSync(path.join(root,f),'utf8');
const skills=fs.readdirSync(path.join(root,'data/skills')).filter(f=>f.endsWith('.tres')).map(f=>{const s=read('data/skills/'+f),r=s.slice(s.indexOf('[resource]'));const g=k=>(new RegExp('^'+k+' = (.*)$','m').exec(r)||[])[1];
 return{id:f.slice(0,-5),wt:g('weapon_types')?JSON.parse(/\[([\d, ]*)\]\)$/.exec(g('weapon_types'))?'['+/\(\[([\d, ]*)\]\)/.exec(g('weapon_types'))[1]+']':'[]'):null,shards:+(g('trophy_shards')||0),locked:g('element_locked')==='true',mult:g('damage_multiplier')===undefined?1:+g('damage_multiplier')}}).filter(s=>!/_attack$|combo_table/.test(s.id));
const el=fs.readdirSync(path.join(root,'data/elements')).filter(f=>f.endsWith('.tres')&&!f.startsWith('rune_')).map(f=>f.slice(0,-5));
const jobs=[];for(const[w,t]of Object.entries(W)){const pool=skills.filter(s=>s.mult>0&&(s.wt?s.wt.includes(t):s.shards>0));const L=[];
 for(let i=0;i<+num;i++){const ids=[];let lock=false,guard=0;while(ids.length<5&&guard++<200){const s=pick(pool);if(ids.some(e=>e[0]===s.id)||(s.locked&&lock))continue;if(s.locked)lock=true;ids.push([s.id,s.locked||rnd()<0.15?'':pick(el)])}
  L.push({id:ids.map(e=>e.join(':')).join(' '),skills:ids,dists:t===0||t===3?[30]:[60],counts:[1,5],secs:16})}
 L.push({id:'base',skills:[],dists:t===0||t===3?[30]:[60],counts:[1,5],secs:16});
 for(let i=0;i<L.length;i+=10)jobs.push({kind:'lab',weapon:w,level:10,skill_level:+sl,seed:i+1,jobs:L.slice(i,i+10)})}
fs.writeFileSync(out,JSON.stringify(jobs.sort((a,b)=>a.seed-b.seed)));console.log('작업',jobs.length,'무기별 스킬 수',Object.entries(W).map(([w,t])=>w+' '+skills.filter(s=>s.wt?s.wt.includes(t):s.shards>0).length).join(', '),'룬',el.length);
