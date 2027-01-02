import {test} from 'node:test'
import assert from 'node:assert/strict'
import {storage} from './server.mjs'
import {integrate} from './platform.mjs'
test('notification opt-in, sign out and account removal',async () => {
 const db=storage(':memory:')
 db.exec("INSERT INTO runners VALUES('a','one')")
 const sent=[]
 const app=integrate(db,{FCM_PROJECT_ID:'test-runner'},async (...args)=>sent.push(args))
 await app.notify('a','friend');assert.equal(sent.length,0)
 await app.dispatch('a','notify',{enabled:true,registration:'a'.repeat(130)})
 await app.notify('a','accepted')
 assert.equal(sent[0][0],'firebase.messaging')
 await app.dispatch('a','notify',{enabled:false})
 await app.notify('a','friend');assert.equal(sent.length,1)
 await app.dispatch('a','notify',{enabled:true,registration:'a'.repeat(130)})
 db.exec("DELETE FROM runners")
 assert.equal(db.prepare('SELECT count(*) n FROM subscriptions').get().n,0)
 db.close()
})
test('Play checks account, product and purchase state before a unique entitlement',async () => {
 const db=storage(':memory:')
 db.exec("INSERT INTO runners VALUES('a','one'),('b','two')")
 const receipt={product:'rail_supporter',receipt:'sample/receipt'}
 const state={purchaseState:2,acknowledgementState:0}
 let acknowledged=0
 const api=integrate(db,{ENABLE_PLAY_BILLING:'1'},async (scope,url,body)=>{
  assert.equal(scope,'androidpublisher')
  assert.ok(url.includes('/com.inzyhere.indiansubwayrunner/purchases/products/rail_supporter/tokens/sample%2Freceipt'))
  if(body){acknowledged++;state.acknowledgementState=1}
  return state
 })
 const call=(id)=>api.dispatch(id,'purchase',receipt)
 state.obfuscatedExternalAccountId=(await api.dispatch('a','entitlements')).account
 await assert.rejects(call('a'),{status:409})
 await assert.rejects(call('b'),{status:403})
 assert.equal(acknowledged,0)
 state.purchaseState=0
 assert.equal((await call('a')).supporter,true)
 await call('a')
 assert.equal(acknowledged,1)
 assert.equal(db.prepare('SELECT count(*) n FROM orders').get().n,1)
 state.purchaseState=1
 await assert.rejects(call('a'),{status:409})
 assert.equal((await api.dispatch('a','entitlements')).supporter,false)
 db.close()
})
