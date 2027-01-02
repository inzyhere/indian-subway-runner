import { test } from 'node:test'
import assert from 'node:assert/strict'
import { service,storage } from './server.mjs'

const origin='https://runner.example'
function fixture(t, enabled=true) {
  const db=storage(':memory:')
  let count=0
  const request=async (url,opts)=>{
    const target=new URL(url)
    assert.equal(target.origin,'https://graph.facebook.com')
    if (target.pathname.endsWith('/oauth/access_token')) {
      assert.equal(opts.body.get('redirect_uri'),origin+'/callback')
      assert.equal(opts.body.get('code'),'sample')
      return Response.json({access_token:'provider-test'})
    }
    assert.equal(target.searchParams.get('fields'),'id')
    assert.equal(opts.headers.Authorization,'Bearer provider-test')
    return Response.json({id:String(++count)})
  }
  const {dispatch,server}=service({db,origin,appId:'123',secret:enabled?'fixture':'',version:'v27.0',request})
  t.after(()=>{server.close(); db.close()})
  const call=(op,user={},data={})=>dispatch('POST','/api/'+op,user.headers || {},data)
  async function login() {
    const start=await call('begin')
    const page=await dispatch('GET',new URL(start.link).pathname)
    const prompt=new URL(page.location)
    assert.equal(prompt.hostname,'www.facebook.com')
    const url='/callback?code=sample&state='+prompt.searchParams.get('state')
    const headers={cookie:page.cookie.split(';')[0]}
    await assert.rejects(dispatch('GET',url),{status:403})
    const {text}=await dispatch('GET',url,headers)
    await assert.rejects(dispatch('GET',url,headers),{status:403})
    const claim={claim:start.claim,pin:text.match(/\d{8}/)[0]}
    await assert.rejects(call('confirm',{}, {...claim,pin:'0'}),{status:403})
    const user=await call('confirm',{},claim)
    await assert.rejects(call('confirm',{},claim),{status:403})
    assert.equal('access_token' in user,false)
    return {...user,headers:{authorization:'Bearer '+user.session}}
  }
  return {login,call,db}
}

test('Missing provider values leave the service unavailable',async t=>{
  const {call}=fixture(t,false)
  await assert.rejects(call('begin'),{status:503})
})
test('Browser state and confirmation are single-use, logout ends the session',async t=>{
  const {login,call}=fixture(t)
  await assert.rejects(call('social'),{status:401})
  const a=await login()
  await call('logout',a)
  await assert.rejects(call('social',a),{status:401})
})
test('Friend consent, personal best and deletion',async t=>{
  const {login,call,db}=fixture(t)
  const a=await login(), b=await login()
  await call('request',a,{code:b.code})
  await assert.rejects(call('accept',a,{code:b.code}),{status:403})
  assert.deepEqual((await call('social',b)).requests,[a.code])
  await call('accept',b,{code:a.code})
  const day=Math.floor((Date.now()/1000+19800)/86400)
  for (const score of [500,1]) await call('publish',a,{day,score})
  assert.equal((await call('social',b)).circle[0].score,500)
  await assert.rejects(call('publish',a,{day:day-1,score:400}),{status:400})
  await call('delete',a)
  assert.equal((await call('social',b)).friends.length,0)
  assert.equal(db.prepare('SELECT count(*) AS n FROM scores').get().n,0)
})
test('Manual backup is account-bound with optimistic revision checks',async t=>{
  const {call,login}=fixture(t)
  const a=await login(), b=await login()
  const value={edition:'journey',revision:0,data:{active_run:0,runs:5}}
  await call('save',a,value)
  await assert.rejects(call('save',a,value),{status:409})
  await assert.rejects(call('load',b),{status:404})
  assert.equal((await call('load',a)).data.runs,5)
  await call('save',a,{...value,revision:1})
  await assert.rejects(call('save',a,{...value,edition:'standard',revision:2}),{status:409})
  assert.equal((await call('load',a)).revision,2)
})
