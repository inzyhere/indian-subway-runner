import {createHash} from 'node:crypto'
const sku='rail_supporter'
const app='com.inzyhere.indiansubwayrunner'
const hash=s=>createHash('sha256').update(s).digest('hex')
function fail(status){throw Object.assign(Error('Integration unavailable'),{status})}

// No Google credential is embedded in Godot or sent to an Android client.
// The default application credential can be a workload identity on the host.
async function google(scope,url,body){
 const {GoogleAuth}=await import('google-auth-library')
 const auth=new GoogleAuth({scopes:['https://www.googleapis.com/auth/'+scope]})
 const client=await auth.getClient()
 const r=await client.request({url,method:body?'POST':'GET',data:body,timeout:10000})
 return r.data
}
export function integrate(db,env={},call=google){
 const project=env.FCM_PROJECT_ID||''
 const push=/^[a-z][a-z0-9-]{4,61}[a-z0-9]$/.test(project)
 const billing=env.ENABLE_PLAY_BILLING==='1'
 db.exec(`
 CREATE TABLE IF NOT EXISTS subscriptions(
  code TEXT REFERENCES runners(code) ON DELETE CASCADE,
  registration TEXT UNIQUE NOT NULL, updated INTEGER NOT NULL, PRIMARY KEY(code,registration)
 );
 CREATE TABLE IF NOT EXISTS orders(
  fingerprint TEXT PRIMARY KEY, code TEXT REFERENCES runners(code) ON DELETE CASCADE, checked INTEGER NOT NULL
 );
 `)
 const run=(s,...p)=>db.prepare(s).run(...p)
 async function dispatch(code,op,data){
  if(op==='notify'){
   if(data.enabled===false){run('DELETE FROM subscriptions WHERE code=?',code);return {enabled:false}}
   if(!push)fail(503)
   if(data.enabled!==true||typeof data.registration!=='string'||!/^[a-zA-Z0-9._:-]{30,4096}$/.test(data.registration))fail(400)
   run('DELETE FROM subscriptions WHERE code=?',code)
   run('INSERT OR REPLACE INTO subscriptions VALUES(?,?,?)',code,data.registration,Date.now())
   return {enabled:true}
  }
  const linked=!db.prepare('SELECT 1 FROM device_accounts WHERE code=?').get(code)
  if(op==='entitlements'){
   const item=db.prepare('SELECT checked FROM orders WHERE code=? AND checked>?').get(code,Date.now()-86400000)
   return {billing:billing&&linked,push,supporter:Boolean(item),account:hash('rail/'+code)}
  }
  if(op!=='purchase'||!billing||!linked)fail(503)
  const {product,receipt}=data
  if(product!==sku||typeof receipt!=='string'||!receipt.length||receipt.length>4096)fail(400)
  const root='https://androidpublisher.googleapis.com/androidpublisher/v3/applications/'+app+'/purchases/products/'+sku+'/tokens/'+encodeURIComponent(receipt)
  const proof=await call('androidpublisher',root)
  if(proof.obfuscatedExternalAccountId!==hash('rail/'+code))fail(403)
  const fingerprint=hash(receipt)
  if(proof.purchaseState!==0){
   run('DELETE FROM orders WHERE fingerprint=? AND code=?',fingerprint,code)
   fail(409)
  }
  if(proof.acknowledgementState===0)await call('androidpublisher',root+':acknowledge',{})
  else if(proof.acknowledgementState!==1)fail(409)
  run('INSERT INTO orders VALUES(?,?,?) ON CONFLICT(fingerprint) DO UPDATE SET checked=excluded.checked WHERE code=excluded.code',fingerprint,code,Date.now())
  return {supporter:true}
 }
 async function notify(code,event){
  const notes={friend:'You have a new friend request.',accepted:'Your friend request was accepted.',cup:'A new weekly cup is open.'}
  if(!push||!Object.hasOwn(notes,event))return
  const row=db.prepare('SELECT registration FROM subscriptions WHERE code=?').get(code)
  if(!row)return
  const message={token:row.registration,data:{title:'Indian Subway Runner',body:notes[event]},android:{priority:'normal',ttl:'3600s'}}
  try {await call('firebase.messaging','https://fcm.googleapis.com/v1/projects/'+project+'/messages:send',{message})}
  catch(error){
   if(error.response?.data?.error?.details?.some(d=>d.errorCode==='UNREGISTERED'))
    run('DELETE FROM subscriptions WHERE registration=?',row.registration)
  }
 }
 return {dispatch,notify}
}
