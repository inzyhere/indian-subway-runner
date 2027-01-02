import {test} from 'node:test'
import assert from 'node:assert/strict'
import {service,storage} from './server.mjs'
function setup(t) {
  const db=storage(':memory:')
  let ms=Date.parse('2027-01-05T12:00:00Z')
  const {dispatch,server}=service({db,origin:'https://runner.example',clock:()=>ms})
  t.after(()=>{server.close();db.close()})
  const call=(op,u={},d={})=>dispatch('POST','/api/'+op,u.session?{authorization:'Bearer '+u.session}:{},d)
  const login=(key)=>call('device',{}, {key:key.repeat(64)})
  async function member(key,team='Deccan',region='west') {
    const u=await login(key)
    await call('enroll',u,{team,region})
    return u
  }
  const sample=(room,score,action='finish')=>({room,seq:1,score,lane:2,distance:12,y:0,action})
  return {db,call,login,member,advance:dt=>ms+=dt,sample,server}
}
test('live guests race on a shared seed. standings, teams and retries reconcile',async t=>{
 const {call,login,member,advance,sample}=setup(t)
 const a=await member('a'), b=await member('b','Konkan'),c=await member('c')
 assert.equal((await login('a')).code,a.code)
 const {room,seed,state}=await call('join',a,{kind:'quick'})
 assert.equal(state,'waiting')
 const join=await call('join',b,{kind:'quick'})
 assert.equal(join.room,room)
 assert.equal(join.seed,seed)
 assert.equal(join.delay,4500)
 await assert.rejects(call('race',c,{room,action:'poll'}),{status:403})
 await assert.rejects(call('race',a,sample(room,45)),{status:409})
 advance(5200)
 await assert.rejects(call('race',a,{...sample(room,45),distance:10000}),{status:400})
 await call('race',a,sample(room,55,'tick'))
 assert.equal((await call('race',b,{room,action:'poll'})).players[0].score,55)
 await call('race',b,sample(room,45))
 const final=await call('race',a,{...sample(room,58),seq:2})
 assert.equal(final.state,'finished');assert.equal(final.winner,a.code)
 assert.equal((await call('race',b,sample(room,90))).winner,a.code)
 const board=await call('board',b)
 assert.equal(board.ranking[0].best,58)
 assert.deepEqual(board.totals,{Deccan:12,Konkan:12})
 assert.equal((await call('enroll',a,{team:'Konkan',region:'south'})).me.team,'Deccan')
 assert.equal((await call('board',a,{area:'south'})).ranking.length,0)
 advance(7*86400000)
 const fresh=await call('board',b)
 assert.deepEqual(fresh.me,{})
 assert.equal(fresh.ranking.length,0);assert.equal(fresh.last.length,2)
})
test('invite isolation, cancel, stale connection and solo cup',async t=>{
 const {call,member,advance,sample}=setup(t)
 const a=await member('a'), b=await member('b')
 const r=await call('join',a,{kind:'ticket',pin:'111111'})
 const s=await call('join',b,{kind:'ticket',pin:'222222'})
 assert.notEqual(r.room,s.room)
 assert.equal((await call('race',a,{room:r.room,action:'leave'})).state,'cancelled')
 advance(10000)
 assert.equal((await call('race',b,{room:s.room,action:'poll'})).state,'cancelled')
 const {room}=await call('join',b,{kind:'cup'})
 advance(5200)
 assert.equal((await call('race',b,sample(room,90))).state,'finished')
 assert.equal((await call('board',b)).me.best,90)
 await call('delete',b)
 assert.equal((await call('board',a)).ranking.length,0)
})
test('HTTP server serves the JSON contract to independent devices without Meta',async t=>{
 const {server}=setup(t)
 await new Promise(r=>server.listen(0,'127.0.0.1',r))
 const url='http://127.0.0.1:'+server.address().port
 const send=async(op,value,bearer='')=>{
   const r=await fetch(url+'/api/'+op,{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer '+bearer},body:JSON.stringify(value)})
   assert.equal(r.status,200);return r.json()
 }
 const {session,code}=await send('device',{key:'8'.repeat(64)})
 const record=await send('enroll',{team:'Konkan',region:'south'},session)
 assert.equal(record.me.code,code)
 assert.equal((await fetch(url+'/healthz')).status,200)
})
