// Use PalCalc.Model/db.json and breeding.json from the commit in PalBreedPlanner/README.md.
// node tools/build-breeding.cjs /path/to/PalCalc.Model
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const read = file => JSON.parse(fs.readFileSync(path.join(process.argv[2],file),'utf8'))
const db = read('db.json')
const recipes = read('breeding.json').Breeding
assert.equal(db.Version,'v29')
const pals = db.Pals.sort((a,b) => a.Id.PalDexNo-b.Id.PalDexNo || Number(a.Id.IsVariant)-Number(b.Id.IsVariant))
assert.equal(pals.length,301)
const ids = new Map(pals.map((p,i)=>[p.InternalName,i+1]))
const blocked = new Set(['WorldTreeDragon','KingWhale'])
const labels = {ChickenPal_Gold:'황금 꼬꼬닭',PlantSlime_Flower:'꽃 초롱이'}
const lines = ['-- Generated from PalCalc v29. See NOTICE.txt and tools/build-breeding.cjs.','return {pals={']
const q = v => JSON.stringify(v)
for(const p of pals) {
  const key=p.InternalName
  const no=String(p.Id.PalDexNo).padStart(3,'0')+(p.Id.IsVariant?'B':'')
  const male=Math.round(db.BreedingGenderProbability[key].MALE*100)
  assert(male>0 && male<100 && p.LocalizedNames.ko && /^[a-z0-9_]+$/i.test(key))
  lines.push(' {key='+q(key)+',name='+q(labels[key]||p.LocalizedNames.ko)+',en='+q(p.Name)+',no='+q(no)+',male='+male+(blocked.has(key)?',blocked=true':'')+'},')
}
// Each integer stores 2 9-bit indices. A negative sign fixes male/female order.
const parents=pals.map(()=>[])
const seen=new Map()
function check(m,f,c) {
  const key=m*512+f
  assert(!seen.has(key),'Duplicate result '+key)
  seen.set(key,c)
}
for (const r of recipes) {
  if (blocked.has(r.Parent1InternalName)||blocked.has(r.Parent2InternalName)) continue
  let a=ids.get(r.Parent1InternalName),b=ids.get(r.Parent2InternalName),c=ids.get(r.ChildInternalName)
  assert(a&&b&&c)
  const free=r.Parent1Gender==='WILDCARD'
  if (free) {
    assert.equal(r.Parent2Gender,'WILDCARD')
    if (a>b) [a,b]=[b,a]
    if (a!==b) check(b,a,c)
  } else {
    assert(['FEMALEMALE','MALEFEMALE'].includes(r.Parent1Gender+r.Parent2Gender))
    if (r.Parent1Gender==='FEMALE') [a,b]=[b,a]
  }
  check(a,b,c)
  parents[c-1].push((free?1:-1)*(a*512+b))
}
assert.equal(seen.size,(pals.length-blocked.size)**2)
lines.push('},parents={')
for(const list of parents) {
  list.sort((a,b)=>Math.abs(a)-Math.abs(b))
  lines.push(' {'+list.join(',')+'},')
}
lines.push('}}','')
const out=path.join(__dirname,'../PalBreedPlanner/Scripts/pb_data.lua')
fs.writeFileSync(out,lines.join('\n'))
console.log(pals.length,'species,',parents.flat().length,'recipes,',seen.size,'ordered pairs')
