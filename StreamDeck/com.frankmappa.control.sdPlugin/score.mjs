import fs from 'node:fs';
const symbols=JSON.parse(fs.readFileSync(new URL('./symbols.json',import.meta.url),'utf8'));

// Clip a common coordinate system at the SDK's six independent viewports.
export const parts='51adff ffda42 ff637c 43efaf ce90ff ff9548 38e9ff ff89d7 aded42 919cff ffb4a2 00ceb0 f4f6ff e760ff 9bdcff e4b479'.split(' ').map(v=>'#'+v);
export function tiles(commands,measures) {
  const fragments=Array.from({length:6},()=>[]);
  for (const [encoded,x,y,a,b] of commands) {
    const k=encoded%65536, channel=Math.floor(encoded/65536);
    if (![k,x,y,a,b].every(Number.isFinite)) continue;
    let svg;
    if (k===0) svg=`<rect x="${x}" y="${y}" width="${a}" height="${b}"/>`;
    else if (k===1) svg=`<text x="${x}" y="${y}" font-family="Arial" font-size="${b}" font-weight="bold">${a}</text>`;
    else if (k===2) svg=`<path d="M${x} ${y} q${a/2} ${b*2} ${a} 0 q${-a/2} ${b*2-4} ${-a} 0"/>`;
    else if (k===3 || k===4) {
      const step=Math.floor(a/3);
      const text=k===4?'+'+a:'CDEFGAB'[step%7]+['♭','','♯'][a%3]+(Math.floor(step/7)-2);
      svg=`<text x="${x}" y="${y+b*.35}" text-anchor="middle" font-family="Arial, sans-serif" font-size="${b}" font-weight="bold">${text}</text>`;
    }
    else if (symbols[k]) svg=`<path transform="translate(${x} ${y}) scale(.04 -.04)" d="${symbols[k]}"/>`;
    else continue;
    if(channel>=1 && channel<=parts.length) svg=`<g fill="${parts[channel-1]}">${svg}</g>`;
    if(k===3 || k===4){fragments[Math.floor(x/200)]?.push(svg); continue;}
    for(let i=0;i<6;i++) if(x<i*200+202 && x+Math.max(42,a)>=i*200) fragments[i].push(svg);
  }
  const cache=[];
  return (slot,head,info)=>{
    const x=head-slot*200;
    const marker=x>=0 && x<200 ? `<rect x="${x}" y="4" width="3" height="92" fill="#44ffc4"/>` : '';
    let footer='';
    if(info?.lines){
      footer=`<rect y="70" width="200" height="30" fill="#101925"/><rect y="70" width="200" height="1" fill="${info.accent}"/><g font-family="Arial" font-size="15" font-weight="bold" fill="${info.accent}"><text x="10" y="90">Type</text><g fill="white" text-anchor="middle"><text x="123" y="83">${info.lines[0]}</text><text x="123" y="98">${info.lines[1]}</text></g></g>`;
    }else if(info && !info.title){
      // Keep the same staff height across the full strip even on unassigned dials.
      footer='<rect y="78" width="200" height="22" fill="#101925"/>';
    }else if(info){
      const label=info.parameter===12?({'Same channel':'Same','Fixed voices (same-channel fallback)':'Fixed','Fixed voices (spread fallback)':'Fixed +'}[info.label]??info.label):info.label;
      const caption=info.title+' · '+label;
      const size=Math.min(16,Math.max(10,Math.floor(311/caption.length)));
      const safe=caption.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
      footer=`<rect y="78" width="200" height="22" fill="#101925"/><rect y="78" width="200" height="1" fill="${info.accent}"/><text x="100" y="95" text-anchor="middle" font-family="Arial" font-size="${size}" font-weight="bold" fill="${info.accent}">${safe}</text>`;
    }
    if(cache[slot]?.marker===marker && cache[slot].footer===footer) return cache[slot].uri;
    const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100" viewBox="0 0 200 100"><rect width="200" height="100" fill="#091320"/><g fill="#f5f8ff" transform="translate(${-slot*200} 0)${info?' scale(1 .70)':''}">${fragments[slot].join('')}</g>${footer}${marker}${!slot&&measures?`<text x="4" y="98" font-family="Arial" font-size="13" fill="#7ef6e1">Measure View · ${measures}</text>`:''}</svg>`;
    const uri='data:image/svg+xml;base64,'+Buffer.from(svg).toString('base64');
    cache[slot]={marker,footer,uri};
    return uri;
  };
}

let revision,paint,lastCount;
export function scoreFrame(file,id,measures) {
  if (!id) { revision=paint=undefined; return; }
  if (id!==revision || measures!==lastCount) {
    try {
      const [token,...rows]=fs.readFileSync(file,'utf8').split('\n');
      // The producer replaces the staff and state files separately.
      // Keep the last valid frame until both revisions agree.
      if (+token!==id || rows.length>1000) return paint;
      paint=tiles(rows.map(row=>row.split(',').map(Number)),measures);lastCount=measures;
      revision=id;
    } catch { return paint; }
  }
  return paint;
}
