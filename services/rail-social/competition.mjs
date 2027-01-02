// Two-player, synchronized score races and individual time trials. Server
// timestamps, membership, course, maximum duration and finalization are shared.
// Client movement is bounded for casual play, not a proof of physical inputs.
import {randomBytes} from 'node:crypto'

const check = (ok,status=400) => { if (!ok) throw Object.assign(Error('Invalid race request'),{status}) }
const number = (x,max) => Number.isSafeInteger(x) && x>=0 && x<=max
const regions = ['all','north','south','east','west','central','northeast']
const teams = ['Deccan','Konkan']
const phases = ['monsoon','gantry','rush','roof']
const istDay = ms => Math.floor((ms/1000+19800)/86400)
const week = day => Math.floor((day+3)/7)
const uid = () => randomBytes(15).toString('hex')
const duration = 60000

export function competition(db,now=Date.now,rotation=phases) {
  if (!rotation.length || rotation.some(m=>!phases.includes(m))) throw Error('Unsupported event rotation')
  db.exec(`
    CREATE TABLE IF NOT EXISTS entries (
      week INTEGER, code TEXT REFERENCES runners(code) ON DELETE CASCADE,
      team TEXT NOT NULL, region TEXT NOT NULL, best INTEGER DEFAULT 0,
      metres INTEGER DEFAULT 0, races INTEGER DEFAULT 0, wins INTEGER DEFAULT 0,
      PRIMARY KEY(week,code)
    );
    CREATE INDEX IF NOT EXISTS cup ON entries(week,best DESC,code);
  `)
  const run=(s,...args)=>db.prepare(s).run(...args)
  const get=(s,...args)=>db.prepare(s).get(...args)
  const all=(s,...args)=>db.prepare(s).all(...args)
  const rooms=new Map(), active=new Map(), waiting=new Map()
  const eventAt=ms=>{
    const day=istDay(ms), season=week(day)
    return {day,week:season,ends:((season+1)*7-3)*86400000-19800000,
      featured:rotation[day%rotation.length],seed:100000+(season*19237)%900000}
  }
  function board(code,area='all'){
    check(regions.includes(area))
    const event=eventAt(now())
    const me=get('SELECT * FROM entries WHERE code=? AND week=?',code,event.week)||{}
    const ranking=all(`SELECT code,best,wins,region FROM entries WHERE week=? AND best>0
      AND (?='all' OR region=?) ORDER BY best DESC,code LIMIT 30`,event.week,area,area)
    const totals=Object.fromEntries(teams.map(t=>[t,0]))
    for(const row of all('SELECT team,sum(metres) AS total FROM entries WHERE week=? GROUP BY team',event.week))totals[row.team]=row.total
    const last=all('SELECT team,sum(metres) AS total FROM entries WHERE week=? GROUP BY team ORDER BY total DESC',event.week-1)
    return {event,me,ranking,totals,last,area}
  }
  function enroll(code,{team,region}){
    check(teams.includes(team)&&regions.includes(region))
    run('INSERT OR IGNORE INTO entries(week,code,team,region) VALUES(?,?,?,?)',week(istDay(now())),code,team,region)
    return board(code)
  }
  function close(room,t) {
    if(room.closed)return
    for(const p of room.players){
      if(!p.done && t-p.seen>9000){p.done=true;p.out=true}
      if(room.start && t>room.start+duration+4500 && !p.done){p.done=true;p.out=true}
    }
    if(!room.start && (room.players.some(p=>p.done)||t>=room.expires)){
      room.closed=t;room.cancelled=true
    }else if(room.start && room.players.every(p=>p.done)){
      const finishers=room.players.filter(p=>!p.out).sort((a,b)=>b.score-a.score||b.distance-a.distance)
      const first=finishers[0],other=finishers[1]
      const tied=other && first.score===other.score && first.distance===other.distance
      room.winner=first&&!tied?first.code:''
      db.exec('BEGIN IMMEDIATE')
      try {
        for(const p of finishers){
          run(`UPDATE entries SET best=max(best,?),metres=metres+?,races=races+1,wins=wins+?
            WHERE week=? AND code=?`,p.score,p.distance,Number(room.kind!=='cup'&&room.winner===p.code),room.week,p.code)
        }
        db.exec('COMMIT')
      } catch(e) {db.exec('ROLLBACK');throw e}
      room.closed=t
    }
    if(room.closed){
      if(waiting.get(room.key)===room.id) waiting.delete(room.key)
      for(const p of room.players) if(active.get(p.code)===room.id) active.delete(p.code)
    }
  }
  function snapshot(room,t) {
    const state=room.closed?(room.cancelled?'cancelled':'finished'):!room.start?'waiting':t<room.start?'countdown':'running'
    return {room:room.id,kind:room.kind,state,seed:room.seed,left:Math.max(0,room.start+duration-t),
      delay:Math.max(0,room.start-t),winner:room.winner||'',players:room.players.map(({code,distance,score,lane,y,done,out})=>({code,distance,score,lane,y,done,out}))}
  }
  function join(code,{kind,pin,area='all'}){
    const t=now(),event=eventAt(t)
    check(['quick','cup','ticket'].includes(kind)&&regions.includes(area))
    const registered=get('SELECT region FROM entries WHERE week=? AND code=?',event.week,code)
    check(registered,409)
    check(event.ends-t>85000,409)
    const old=rooms.get(active.get(code))
    if(old){close(old,t);if(!old.closed)return snapshot(old,t)}
    if(kind==='ticket')check(typeof pin==='string' && /^[1-9][0-9]{5}$/.test(pin))
    if(kind==='quick'&&area!=='all')check(area===registered.region)
    const key=kind==='ticket'?'ticket/'+pin:kind==='cup'?uid():'quick/'+area
    let room=rooms.get(waiting.get(key))
    if(room)close(room,t)
    if(!room||room.closed){
      check(rooms.size<3000,429)
      room={id:uid(),week:event.week,seed:event.seed,players:[],kind,key,start:0,expires:t+45000}
      rooms.set(room.id,room)
      if(kind!=='cup')waiting.set(key,room.id)
    }
    room.players.push({code,seen:t,seq:0,lane:1,y:0,distance:0,score:0,done:false,out:false})
    active.set(code,room.id)
    if(kind==='cup'||room.players.length===2){room.start=t+4500;waiting.delete(key)}
    return snapshot(room,t)
  }
  function race(code,data) {
    const t=now(),room=rooms.get(data.room)
    check(room,404)
    const player=room.players.find(p=>p.code===code)
    check(player,403)
    close(room,t)
    if(room.closed)return snapshot(room,t)
    const op=data.action
    check(['poll','leave','tick','finish'].includes(op))
    if(!player.done){
      if(op==='leave'){player.out=true;player.done=true}
      if(op==='tick'||op==='finish'){
        check(room.start && t>=room.start-120 && t<=room.start+duration+4500,409)
        const {score,distance,lane,y,seq}=data
        check(number(seq,10000)&&seq>0)
        if(seq>player.seq){
          const elapsed=Math.max(0,Math.min(t-room.start,duration))/1000
          const interval=Math.max(0,t-player.seen)/1000
          check(number(score,1000000)&&number(distance,2165)&&number(lane,2)&&number(y,3000))
          check(distance>=player.distance && distance<=Math.min(36*elapsed+12,player.distance+36*interval+18))
          check(score>=player.score && score<=(distance+5)*200)
          Object.assign(player,{score,distance,lane,y,seq,done:op==='finish'})
        }
      }
      player.seen=t
      close(room,t)
    }
    return snapshot(room,t)
  }
  function prune(){
    const t=now()
    for(const [id,room] of rooms){close(room,t);if(room.closed && t-room.closed>120000) rooms.delete(id)}
    run('DELETE FROM entries WHERE week<?',week(istDay(t))-4)
  }
  function drop(code){
    const room=rooms.get(active.get(code))
    if(room)race(code,{room:room.id,action:'leave'})
  }
  return {board,enroll,join,race,drop,prune}
}
