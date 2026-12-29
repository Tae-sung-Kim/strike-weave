// 실전 작업: 단계 × 무기 × 강화 × 씨앗. 조합은 lab 작업에서 무작위로 뽑는다(같은 씨앗 = 같은 조합 번호).
// 사용: node make_run.js lab작업.json 출력.json 단계들 강화들 판수 [회피 확률]
const fs=require('fs');const[,,lab,out,ss,ls,n,dodge='0.7']=process.argv;const L={};for(const j of JSON.parse(fs.readFileSync(lab)))(L[j.weapon]??=[]).push(...j.jobs.filter(x=>x.skills.length===5));
const J=[];for(let k=1;k<=+n;k++)for(const s of ss.split(','))for(const l of ls.split(','))for(const w in L){if(['battle_mage','sniper','scepter'].includes(w)&&+l<1)continue;const c=L[w][(k*37+ +s*11)%L[w].length];
 J.push({kind:'run',id:`${k}`,weapon:w,stage:+s,level:+l,skill_level:Math.min(8,Math.floor(+s/6)),seed:k*1000+ +s,dodge:+dodge,loadout:c.skills.map(([a,b])=>({skill:a,rune:b}))})}
fs.writeFileSync(out,JSON.stringify(J));console.log('판',J.length);
