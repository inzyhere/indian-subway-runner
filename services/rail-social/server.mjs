// Optional single-process service, Node 24. Put it behind TLS. Keep the
// SQLite volume private. There is no advertising or contact-list integration.
import {competition} from './competition.mjs'
import http from 'node:http'
import { DatabaseSync } from 'node:sqlite'
import { createHash, randomBytes, randomInt, timingSafeEqual } from 'node:crypto'
import { pathToFileURL } from 'node:url'

const token = (count = 32) => randomBytes(count).toString('hex')
const hash = text => createHash('sha256').update(String(text)).digest('hex')
const same = (a, b) => timingSafeEqual(Buffer.from(hash(a)), Buffer.from(hash(b)))
const reject = status => { throw Object.assign(new Error('Request rejected'), { status }) }
const calendar = () => Math.floor((Date.now() / 1000 + 19800) / 86400)
const maxBytes = 132 * 1024
const codePattern = /^[0-9A-F]{10}$/

export function storage(file) {
  const db = new DatabaseSync(file)
  db.exec(`
    PRAGMA foreign_keys = ON;
    PRAGMA busy_timeout = 5000;
    CREATE TABLE IF NOT EXISTS runners(
      code TEXT PRIMARY KEY, provider TEXT NOT NULL UNIQUE
    );
    CREATE TABLE IF NOT EXISTS device_accounts(code TEXT PRIMARY KEY REFERENCES runners(code) ON DELETE CASCADE);
    CREATE TABLE IF NOT EXISTS scores(
      code TEXT REFERENCES runners ON DELETE CASCADE, day INTEGER, score INTEGER,
      PRIMARY KEY(code,day)
    );
    CREATE TABLE IF NOT EXISTS links(
      a TEXT REFERENCES runners ON DELETE CASCADE, b TEXT REFERENCES runners ON DELETE CASCADE,
      sender TEXT NOT NULL, accepted INTEGER DEFAULT 0, PRIMARY KEY(a,b)
    );
    CREATE TABLE IF NOT EXISTS saves(
      code TEXT PRIMARY KEY REFERENCES runners ON DELETE CASCADE,
      revision INTEGER NOT NULL, edition TEXT NOT NULL, payload TEXT NOT NULL
    );
  `)
  return db
}

export function service({db, origin, appId, secret, version, request = fetch, clock=Date.now, rotation, integrations=null}) {
  const configured = Boolean(appId && secret && /^v\d+\.\d+$/.test(version) &&
    /^https:\/\/[A-Za-z0-9.-]+(:\d+)?$/.test(origin))
  const arena=competition(db,clock,rotation)
  const redirect = origin + '/callback'
  const pending = new Map()
  const sessions = new Map()
  const limits = new Map()
  const get = (sql, ...args) => db.prepare(sql).get(...args)
  const all = (sql, ...args) => db.prepare(sql).all(...args)
  const run = (sql, ...args) => db.prepare(sql).run(...args)
  const prune = () => {
    for (const table of [pending,sessions,limits])
      for (const [k,v] of table) if (v.until <= Date.now()) table.delete(k)
    arena.prune()
    run('DELETE FROM scores WHERE day < ?',calendar()-7)
  }
  const timer = setInterval(prune,60000)
  timer.unref()
  const limited = (id, max) => {
    let slot = limits.get(id)
    if (!slot || slot.until <= Date.now()) {
      slot = {count:0,until:Date.now()+60000}
      limits.set(id,slot)
    }
    if (++slot.count>max) reject(429)
  }
  function social(code) {
    const friends = all('SELECT CASE a WHEN ? THEN b ELSE a END AS code FROM links WHERE accepted=1 AND (a=? OR b=?) LIMIT 200', code,code,code).map(r=>r.code)
    const requests = all('SELECT sender FROM links WHERE accepted=0 AND (a=? OR b=?) AND sender<>? LIMIT 100',code,code,code).map(r=>r.sender)
    const day = calendar()
    const global = all('SELECT code,score FROM scores WHERE day=? ORDER BY score DESC,code LIMIT 20',day)
    const circle = all('SELECT code,score FROM scores WHERE day=? AND code IN ('+[code,...friends].map(()=>'?').join(',')+') ORDER BY score DESC,code LIMIT 20',day,code,...friends)
    return {friends,requests,global,circle}
  }
  function authenticate(headers) {
    const auth = headers.authorization || ''
    if (!/^Bearer [0-9a-f]{64}$/.test(auth)) reject(401)
    const key = hash(auth.slice(7))
    const identity = sessions.get(key)
    if (!identity || identity.until<=Date.now()) reject(401)
    return {key,code:identity.code}
  }
  async function providerIdentity(code) {
    const graph = 'https://graph.facebook.com/'+version
    const opts = {signal:AbortSignal.timeout(10000),redirect:'error'}
    const response = await request(graph+'/oauth/access_token', {
      ...opts,method:'POST',
      body:new URLSearchParams({client_id:appId, client_secret:secret, redirect_uri:redirect, code})
    })
    if (!response.ok) reject(403)
    const access = (await response.json()).access_token
    if (typeof access!=='string' || !access.length) reject(403)
    const profile = await request(graph+'/me?fields=id',{...opts,headers:{Authorization:'Bearer '+access}})
    if (!profile.ok) reject(403)
    const id = (await profile.json()).id
    if (typeof id!=='string' || !/^\d{1,32}$/.test(id)) reject(403)
    return hash(appId+'/'+id)
  }

  async function dispatch(method, path, headers = {}, data = {}, address='local') {
    if(method==='GET' && path==='/healthz')return {ok:true}
    const url = new URL(path,origin||'https://localhost')
    if(!configured && (method==='GET' || path==='/api/begin'||path==='/api/confirm'))reject(503)
    const endpoint = url.pathname
    const now = Date.now()
    limited(address,1800)
    if (method==='GET' && endpoint.startsWith('/login/')) {
      const id = endpoint.slice(7)
      const p = pending.get(id)
      if (!p || p.until<=now || p.started) reject(403)
      p.started=true
      const cookie=token()
      p.cookie=hash(cookie)
      const params=new URLSearchParams({client_id:appId, redirect_uri:redirect,
        state:id, response_type:'code',scope:'public_profile'})
      return {location:'https://www.facebook.com/'+version+'/dialog/oauth?'+params,
        cookie:'__Host-isr='+cookie+'; Secure; HttpOnly; SameSite=Lax; Path=/; Max-Age=300'}
    }
    if (method==='GET' && endpoint==='/callback') {
      const id=url.searchParams.get('state')
      const p=pending.get(id)
      const cookie=(headers.cookie || '').match(/(?:^|;\s*)__Host-isr=([a-f0-9]{64})(?:;|$)/)?.[1]
      if (!p || !p.started || p.processing || p.until<=now || !cookie || !same(hash(cookie),p.cookie)) reject(403)
      p.processing=true
      const code=url.searchParams.get('code')
      if (!code) { pending.delete(id); reject(403) }
      p.provider=await providerIdentity(code)
      const pin=String(randomInt(10000000,100000000))
      p.pin=hash(pin)
      return {text:'Enter '+pin+' in Indian Subway Runner on your own device. Do not share this code. Close this page when done.'}
    }
    if (method!=='POST' || !endpoint.startsWith('/api/')) reject(404)
    if (headers.origin && headers.origin!==origin) reject(403)
    const op=endpoint.slice(5)
    if (op==='device') {
      limited(address+'/device',60)
      if(typeof data.key!=='string'||!/^[0-9a-f]{64}$/.test(data.key))reject(400)
      const provider=hash('device/'+data.key)
      const prior=get('SELECT code FROM runners WHERE provider=?',provider)
      if(!prior && get('SELECT count(*) AS n FROM runners').n>=50000)reject(429)
      const code=prior?.code||token(5).toUpperCase()
      if(!prior)run('INSERT INTO runners(code,provider) VALUES(?,?)',code,provider)
      run('INSERT OR IGNORE INTO device_accounts VALUES(?)',code)
      const session=token()
      sessions.set(hash(session),{code,until:now+3600000})
      return {session,code}
    }
    if (op==='begin') {
      limited(address+'/login',15)
      if (pending.size>=2000) reject(429)
      const id=token()
      const claim=id+'.'+token()
      pending.set(id,{until:now+300000, proof:hash(claim), attempts:0})
      return {link:origin+'/login/'+id,claim}
    }
    if (op==='confirm') {
      const id=String(data.claim).split('.')[0]
      const p=pending.get(id)
      if (!p || !p.pin || p.until<=now || !same(hash(data.claim),p.proof)) reject(403)
      if (!same(hash(data.pin),p.pin)) {
        if (++p.attempts>=5) pending.delete(id)
        reject(403)
      }
      pending.delete(id)
      const code=get('SELECT code FROM runners WHERE provider=?',p.provider)?.code || token(5).toUpperCase()
      run('INSERT INTO runners(code,provider) VALUES(?,?) ON CONFLICT(provider) DO NOTHING',code,p.provider)
      const session=token()
      sessions.set(hash(session),{code,until:now+3600000})
      return {session,code}
    }
    const {code,key}=authenticate(headers)
    limited(code,300)
    if(op==='board')return arena.board(code,data.area)
    if(op==='enroll')return arena.enroll(code,data)
    if(op==='join')return arena.join(code,data)
    if(op==='race')return arena.race(code,data)
    if(['notify','purchase','entitlements'].includes(op)){
      if(!integrations)reject(503)
      return integrations.dispatch(code,op,data)
    }
    if (op==='logout') { if(integrations)await integrations.dispatch(code,'notify',{enabled:false}); arena.drop(code); sessions.delete(key); return {ok:true} }
    if (op==='delete') {
      arena.drop(code)
      const provider=get('SELECT provider FROM runners WHERE code=?',code).provider
      run('DELETE FROM runners WHERE code=?',code)
      for (const [k,v] of sessions) if (v.code===code) sessions.delete(k)
      for (const [k,v] of pending) if (v.provider===provider) pending.delete(k)
      return {ok:true}
    }
    if (op==='save') {
      const {edition,revision}=data
      if (!['standard','journey'].includes(edition) || !Number.isSafeInteger(revision) ||
          !data.data || data.data.active_run!==0 || !Number.isSafeInteger(data.data.runs)) reject(400)
      const payload=JSON.stringify(data.data)
      if (Buffer.byteLength(payload)>128*1024) reject(413)
      const saved=revision===0 ?
        run('INSERT OR IGNORE INTO saves VALUES(?,1,?,?)',code,edition,payload) :
        run('UPDATE saves SET revision=revision+1,payload=? WHERE code=? AND revision=? AND edition=?',payload,code,revision,edition)
      if (saved.changes!==1) reject(409)
      return {revision:revision+1,edition}
    }
    if (op==='load') {
      const row=get('SELECT * FROM saves WHERE code=?',code)
      if (!row) reject(404)
      return {revision:row.revision,edition:row.edition,data:JSON.parse(row.payload)}
    }
    if (op==='publish') {
      if (!Number.isSafeInteger(data.score) || data.score<1 || data.score>1000000 || data.day!==calendar()) reject(400)
      run('INSERT INTO scores VALUES(?,?,?) ON CONFLICT(code,day) DO UPDATE SET score=max(scores.score,excluded.score)',code,data.day,data.score)
    } else if (['request','accept','remove'].includes(op)) {
      const other=data.code
      if (typeof other!=='string' || !codePattern.test(other) || other===code) reject(400)
      if (!get('SELECT code FROM runners WHERE code=?',other)) reject(404)
      const [a,b]=[code,other].sort()
      if (op==='request') {
        limited(code+'/requests',10)
        for (const player of [code,other])
          if (get('SELECT count(*) AS n FROM links WHERE a=? OR b=?',player,player).n>=100) reject(429)
        if(run('INSERT OR IGNORE INTO links(a,b,sender) VALUES(?,?,?)',a,b,code).changes) void integrations?.notify(other,'friend')
      } else if (op==='accept') {
        if (!run('UPDATE links SET accepted=1 WHERE a=? AND b=? AND sender=? AND accepted=0',a,b,other).changes) reject(403)
      } else run('DELETE FROM links WHERE a=? AND b=?',a,b)
    } else if (op!=='social') reject(404)
    return social(code)
  }
  const server=http.createServer(async(req,res)=>{
    res.setHeader('Cache-Control','no-store')
    res.setHeader('Referrer-Policy','no-referrer')
    res.setHeader('X-Content-Type-Options','nosniff')
    res.setHeader('Content-Security-Policy',"default-src 'none'; frame-ancestors 'none'")
    try {
      const chunks=[]
      let size=0
      for await (const part of req) {
        if ((size+=part.length)>maxBytes) reject(413)
        chunks.push(part)
      }
      if (req.method==='POST' && !/^application\/json(?:;|$)/i.test(req.headers['content-type'] || '')) reject(415)
      const data=size ? JSON.parse(Buffer.concat(chunks)) : {}
      if (!data || typeof data!=='object' || Array.isArray(data)) reject(400)
      const out=await dispatch(req.method,req.url,req.headers,data,req.socket.remoteAddress)
      if (out.location) { res.writeHead(302,{Location:out.location,'Set-Cookie':out.cookie}); res.end(); return }
      if (out.text) { res.setHeader('Content-Type','text/plain; charset=utf-8'); res.end(out.text); return }
      res.setHeader('Content-Type','application/json')
      res.end(JSON.stringify(out))
    } catch (e) {
      res.statusCode=e.status || (e instanceof SyntaxError?400:502)
      res.end('Request unavailable')
    }
  })
  server.on('close',()=>clearInterval(timer))
  return {server,dispatch}
}

if (process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href) {
  const env=process.env
  const db=storage(env.RUNNER_DB || 'rail.sqlite')
  const {integrate}=await import('./platform.mjs')
  const integrations=integrate(db,env)
  service({db,integrations,rotation:env.RUNNER_ROTATION?.split(','),origin:env.RUNNER_ORIGIN,appId:env.META_APP_ID,
    secret:env.META_APP_SECRET,version:env.META_GRAPH_VERSION}).server.listen(Number(env.PORT || 8787),env.HOST || '127.0.0.1')
}
