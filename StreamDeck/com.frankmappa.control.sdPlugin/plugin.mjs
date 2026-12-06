import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const dataRoot = path.join(os.homedir(), 'Library/Application Support/REAPER/Data');
const bridgeDirs = process.env.FRANK_MAPPA_BRIDGE
  ? [process.env.FRANK_MAPPA_BRIDGE]
  : ['FrankMappa561'].map(name => path.join(dataRoot, name));
const tabs = ['General', 'Harmony', 'Sequencer', 'Ostinato', 'Looper', 'Mapping', 'Scenes', 'Control', 'Matrix'];
// REAPER uses the same aqua accent for Scenes and Matrix.
const tabColors = ['#d5e3ff','#62ec9c','#57bdff','#bf9aff','#ffb66c','#fa95b6','#6bf0cd','#f3c1ff','#8fdff0'];
const tabOrder = [0,8,1,2,3,4,5,6,7];
const profileName = 'Frank Mappa 5.7.7';
const sampleColor = '#76ddd0';
const sampleKnobs = [
  [['Speed',2,-6,4,' oct'],['Granular pitch',3,-36,36,' st'],['Formant',4,-24,24,' st'],['Glitch',12,0,100,'%'],['Chaos',6,0,100,'%'],['Drive',23,0,100,'%']],
  [['Start',13,0,99.9,'%'],['End',14,0.1,100,'%'],['Size',15,8,500,' ms'],['Scatter',16,0,100,'%'],['Density',17,0,100,'%'],['Glitch',12,0,100,'%']],
  [['Bits',20,3,16,''],['Rate cut',21,1,64,'×'],['Ring',22,0,2000,' Hz'],['Drive',23,0,100,'%'],['Width',24,0,200,'%'],['Echo',27,0,100,'%']],
  [['LFO',18,0,100,'%'],['LFO rate',19,0.02,20,' Hz'],['Sync',25,0,16,' beats'],['Slices',26,1,32,''],['Brightness',29,0,100,'%'],['Morph',30,0,100,'%']],
  [['Shift',34,-600,600,' Hz'],['Resonance',35,0,100,'%'],['Resonator',36,25,4000,' Hz'],['Pan',8,-100,100,'%'],['Width',24,0,200,'%'],['Volume',7,-60,0,' dB']]
];
const pageKnobs = [
  [["Notes",1,1,128,null],["Trigger",2,0,1,["Note count","Repeated pitch"]],["Order",3,0,1,["Sequential","Random"]],["Mode",13,0,2,["Mappa","Chord","Split"]],["Split note",14,0,127,null],["Dynamics",40,0,3,["Off","Slight","Mild","Very exaggerated"]]],
  [["Voices",8,1,6,["1","2","3","4","5","Cluster"]],["Type",9,0,28,["Thirds","Quartal","Fifths","Octaves","Major triad","Minor triad","Random Diatonic","Random Chromatic","Minor sixth","Major sixth","Flat ninth","Major ninth","Minor third","Major third","Tritone","Minor seventh","Major seventh","Jazz shell (dominant)","Jazz shell (major)","Jazz shell (minor)","Jazz altered","Jazz upper structure","Whole tone","Diminished","Chromatic clusters","Twelve-tone row","Open fifths / ninths","Suspended","Pentatonic"]],["Routing",12,0,3,["Same channel","Spread","Fixed voices (same-channel fallback)","Fixed voices (spread fallback)"]],["Direction",15,0,1,["Above","Below"]],["Inversion",63,0,6,["Root","1st","2nd","3rd","4th","5th","6th"]],["Voice cap",64,3,7,null]],
  [["Division",28,1,64,null],["Rhythm",29,0,2,["Straight","Dotted","Tuplet"]],["Pattern",34,0,5,["Up","Down","Up Down","Played order","Random","Chord"]],["Gate",35,1,99,null],["Tuplet notes",30,1,32,null],["Tuplet time",31,1,32,null]],
  [["Pattern",22,0,8,["3/4 Classic Waltz","3/4 Jazz Waltz","4/4 Swing","4/4 Bossa Nova","5/4 Jazz 3+2","5/4 Alternate 2+3","6/4 Flow 3+3","7/4 Progressive 4+3","7/4 Alternate 3+2+2"]],["Changes",55,0,34,["Static chord","I VI II V","II V I","Standard blues","Minor blues","Minor turnaround","I IV V I","I V VI IV","Chromatic mediants","Modal shifts","Jazz blues","Bossa turnaround","Major thirds cycle","Minor ii V i","Minor i iv V i","Minor i bVI bVII","Quick change blues","Bird blues","Rhythm changes A","Backdoor turnaround","Tritone turnaround","Dorian vamp","Phrygian vamp","Lydian vamp","Mixolydian vamp","Samba jazz","Andalusian cadence","Montuno minor","Minor funk","Neo soul","Gospel changes","Diminished cycle","Whole tone cycle","Quartal cycle","Nonfunctional shifts"]],["Key",56,0,11,["C","C#","D","Eb","E","F","F#","G","Ab","A","Bb","B"]],["Bars",57,0,5,["Native","4","8","12","16","32"]],["Speed",58,0,2,["Half Time","Normal","Double Time"]],["Latch",21,0,1,["Off","On"]]],
  [["Bars",42,0,64,null],["Meter top",43,1,15,null],["Meter unit",44,0,1,["Quarter","Eighth"]],["Quant grid",47,0,6,["Quarter","Eighth","Sixteenth","Thirty-second","Quarter triplet","Eighth triplet","Sixteenth triplet"]],["Quant %",48,0,100,null],["Speed",51,0,2,["Half","Normal","Double"]]],
  [["Map mode",101,0,2,["Legacy","Ranges","Custom"]],["Map channel",102,0,15],["Note low",103,0,127],["Note high",104,0,127],["Velocity low",105,1,127],["Velocity high",106,1,127]],
  [["Scene bank",107,0,15],["Recall CC",108,0,127],["Next CC",109,0,127],["Entry channel",110,0,16],["Entry program",111,0,127],["Entry CC value",112,0,127]],
  [["CC transform",113,0,1,["Off","On"]],["CC channel",102,0,15],["Source CC",114,-1,127],["Target CC",115,0,127],["Output min",116,0,127],["Output max",117,0,127]]
];
const sample = p => state[p>=34 ? 93+p : 77+p] ?? 0;
const dialOrder = (() => {
  try { return JSON.parse(fs.readFileSync(path.join(bridgeDirs[0], 'dial-order.json'), 'utf8')) || {}; }
  catch { return {}; }
})();
const sampleBankNames = ['Main','Grain','FX','Motion','Tone'];
function dialFor(page, slot) {
  if (page===8) return undefined;
  if (page===9 && sampleBank===0) return sampleKnobs[0][slot];
  const order=dialOrder[page===9 ? 'Samples '+sampleBankNames[sampleBank] : tabs[page]];
  const valid=Array.isArray(order) && order.length===6 && new Set(order).size===6
    && order.every(n=>Number.isInteger(n) && n>=1 && n<=6);
  const index=valid ? order[slot]-1 : slot;
  return page===9 ? sampleKnobs[sampleBank][index] : pageKnobs[page]?.[index];
}
const rotaryReady = () => state.length >= 130;
const pageValue = p => p>=101 ? state[9+p] : value(p);
function pageLabel(p, current, min, choices) {
  if (choices) return choices[current-min] ?? String(current);
  if ([102,107].includes(p)) return String(current+1);
  if (([108,109,110].includes(p) && current===0) || (p===114 && current===-1)) return 'Off';
  if (p===42 && current===0) return 'Free';
  if ([35,48].includes(p)) return current+'%';
  return String(current);
}
const available = i => (state[76] ?? 0) & 1 << (i-1);
const selectedDeck = () => state[77] ?? 0;
const samplerReady = () => state.length >= 147;
const deckPlaying = deck => !!state[139+deck];
const deckMuted = deck => !!state[153+deck];
const deckPan = deck => state[147+deck] ?? 0;
let samplePage = 1;
let sampleBank = 0;
let samplerUtilities = false;
let pendingPage;
let pendingDeck;
let settleUntil = 0;
const captureLabel = () => ['Offline','Ready','Capturing','Protected'][state[185] ?? 0];
const recordColor = '#ff4b58';
const soloColor = '#fff332';
const playColor = '#418cff';
const stopColor = '#ff9b3d';
const browseColor = '#ff6ceb';
const selectColor = '#54edaa';
const navigationColor = '#bca2ff';
const keyImages = new Map();
const volumes = ['Solo', 'Sequencer', 'Ostinato', 'Looper', 'Hold', 'Master'];
const params = [53, 41, 52, 45, 16, 54];
const notes = ['C','C#','D','Eb','E','F','F#','G','Ab','A','Bb','B'];
const scales = ['Major','Natural Minor','Chromatic','Harmonic Minor','Melodic Minor','Dorian','Phrygian','Lydian','Mixolydian','Locrian','Harmonic Major'];
const contexts = new Map();
const queue = [];
const stops = [];
let state = [];
let request;
let matrixNames = [];
let recordNames = [];
let recordPage = 0;
let subpage = 0;
let displayPage = -1;

function readState() {
  matrixNames = [];
  recordNames = [];
  for (const dir of bridgeDirs) {
    const stateFile = path.join(dir, 'state');
    try {
      if (Date.now() - fs.statSync(stateFile).mtimeMs > 2000) continue;
      const [values, , ...names] = fs.readFileSync(stateFile, 'utf8').split('\n');
      const snapshot = values.split(' ').map(Number);
      if (snapshot[0] !== 1 || snapshot[147] !== 577 || snapshot.length < 186) continue;
      const nextRequest = path.join(dir, 'request');
      if (request !== nextRequest || snapshot[109] !== state[109]) queue.length = stops.length = 0;
      request = nextRequest;
      matrixNames = names.slice(0, 16);
      recordNames = names.slice(16, 38);
      return snapshot;
    } catch {}
  }
  request = undefined;
  return [];
}

function dispatch(cmd) {
  if (cmd && state[0] === 1 && queue.length < 128) queue.push(cmd);
}

function flush() {
  if (state[0] !== 1) { queue.length = stops.length = 0; return; }
  if (stops.length) {
    const stopFile = path.join(path.dirname(request), 'stop');
    if (!fs.existsSync(stopFile)) {
      const temporary = stopFile + '.' + process.pid;
      try {
        fs.writeFileSync(temporary, stops[0]+' '+state[109], { mode: 0o600 });
        fs.renameSync(temporary, stopFile);
        stops.shift();
      } catch {}
    }
    return;
  }
  // Discard stale turns after a REAPER-side page or deck change.
  while (queue.length) {
    const [op,arg] = queue[0];
    if (op===2 && state[1]!==8 || op===17 && (state[1]!==9 || Math.floor(arg/64)!==selectedDeck())
        || op===18 && Math.floor(arg/256)!==state[1]) queue.shift();
    else break;
  }
  if (!queue.length || fs.existsSync(request)) return;
  const temporary = request + '.' + process.pid;
  try {
    fs.writeFileSync(temporary, queue[0].join(' '), { mode: 0o600 });
    fs.renameSync(temporary, request);
    queue.shift();
  } catch {}
}

const value = param => state[9 + param] ?? 0;
const isOn = n => n ? 'ON' : 'OFF';
const button = (title, cmd, lit = false, color, disabled = false) => ({title, cmd, lit, color, disabled});
const toggle = (name, p) => button(`${name}\n${isOn(value(p))}`, state[74]===1 ? [14,p] : [5,p,1-value(p)], !!value(p));
const cycle = (name, p, choices) => button(`${name}\n${choices[value(p)]}`, [5,p,(value(p)+1)%choices.length]);
const step = (name,p,min,max) => [
  button(`${name} −\n${value(p)}`, [5,p,Math.max(min,value(p)-1)]),
  button(`${name} +\n${value(p)}`, [5,p,Math.min(max,value(p)+1)])
];
const loopButtons = ['Rec','Play','Dub','Stop','Undo','Redo','Clear'];

function pageButtons(page) {
  switch (page) {
    case 0: return [...step('Notes',1,1,128),cycle('Trigger',2,['Count','Pitch']),cycle('Order',3,['In order','Random']),button('Panic',[5,5,1])];
    case 1: return [toggle('Hold',6),toggle('Ch Lock',7),...step('Voices',8,1,6),...step('Type',9,0,28),cycle('Routing',12,['Same','Spread','Fixed','Fixed +']),cycle('Mode',13,['Mappa','Chord','Split']),cycle('Direction',15,['Above','Below']),...step('Chord',62,0,32),...step('Inversion',63,0,6),...step('Voice cap',64,3,7),...step('Chord mode',38,0,19)];
    case 2: return [
      toggle('Sequence',27),toggle('Seq Hold',36),
      button(`Seq Scale\n${isOn(state[4])}`,[6,1-state[4]],!!state[4]),
      button(`Key\n${notes[state[5]]}`,[7,(state[5]+1)%12]),
      button(`Scale\n${scales[state[6]]}`,[8,(state[6]+1)%11]),
      cycle('Pattern',34,['Up','Down','Up Down','Played','Random','Chord']),
      cycle('Rhythm',29,['Straight','Dotted','Tuplet']),
      ...step('Division',28,1,64),...step('Gate',35,1,99),...step('Transpose',25,-48,48)
    ];
    case 3: return [toggle('Ostinato',59),toggle('Latch',21),cycle('Speed',58,['Half','Normal','Double']),...step('Pattern',22,0,8),...step('Changes',55,0,34),cycle('Key',56,notes),cycle('Bars',57,['Native','4','8','12','16','32'])];
    case 4: return [...loopButtons.map((title,i)=>button(title,[4,i+1],i>=4 ? !!((state[75] ?? 0) & (1 << (i-4))) : [[1,4],[2,3,5],[3],[0]][i].includes(state[3]))),toggle('Sync',49),toggle('Quantize',46),cycle('Direction',50,['Forward','Reverse']),cycle('Speed',51,['Half','Normal','Double']),...step('Bars',42,0,64)];
    case 5: return ['Legacy','Ranges','Custom'].map((title,i)=>button(title,[9,i],state[7]===i));
    case 6: return Array.from({length:16},(_,i)=>{
      const index=state[9]*8+i%8;
      return button(`${i<8?'Recall':'Save'}\n${index+1}`,[i<8?11:12,index+(i<8?1:0)]);
    });
    case 7: return [button(`CC Transf.\n${isOn(state[8])}`,[10,1-state[8]],!!state[8])];
    default: return [];
  }
}

function matrixButton(slot) {
  const solo = value(24);
  const limit = state[187] ?? 0;
  const mask = state[188] ?? 0;
  if (state.length >= 189 && slot >= 12 && slot <= 16) {
    const size = slot - 11;
    const active = size === 1 ? !!solo && !limit : limit === size;
    return button(`Solo ${['One','Two','Three','Four','Five'][size-1]}`,
      [25,size], active, active ? '#43d769' : '#ff4b58');
  }
  if (slot === 17 && state.length >= 190) {
    const rotate = state[189] === 1;
    return button(rotate ? "Rotate" : "Together", [27], rotate, navigationColor);
  }
  if (slot === 12) return button(`Matrix Solo\n${isOn(solo)}`, [3], !!solo);
  // The + XL has nine columns. Leave the first key empty on each channel row.
  const row = Math.floor(slot / 9);
  const column = slot % 9;
  if (row < 2 || row > 3 || column === 0) return button('');
  const channel = (row - 2) * 8 + column;
  const selected = limit ? !!(mask & (1 << (channel - 1))) : solo === channel;
  return button(matrixNames[channel-1] || `Channel\n${channel}`, limit ? [26,channel] : [5,24,selected ? 0 : channel], selected);
}

function sampleButtons(slot, page) {
  const deck = selectedDeck();
  const selectedCommand = param => deck ? [16,deck*64+param] : undefined;
  if (slot >= 9 && slot < 33) {
    const first = Math.floor(slot/9)*9;
    if (slot>=first && slot<first+6) {
      const number = slot-first+1;
      const enabled = samplerReady() && !!available(number);
      const playing = enabled && deckPlaying(number);
      const muted = enabled && deckMuted(number);
      if (first===9) return button(playing ? `D${number}\n■` : `DECK ${number}\n▶`,
        enabled ? (playing ? [19,number] : [16,number*64+36]) : undefined,
        playing,playing ? recordColor : playColor,!enabled);
      if (first===18) return button('Select '+number,enabled ? [15,number] : undefined,
        deck===number,selectColor,!enabled);
      return button('Mute '+number,enabled ? [16,number*64+28] : undefined,
        muted,muted ? '#ffb547' : '#a2adba',!enabled);
    }
  }
  if (slot === 24) return button('Browse',selectedCommand(34),false,browseColor,!deck);
  if (slot === 26) return button('MASTER\nSTOP',samplerReady() ? [19,0] : undefined,true,recordColor);
  if (slot === (page === 1 ? 34 : 25)) {
    const bypass = state[161];
    return button(bypass === 1 ? 'FX\nBypassed' : bypass === 2 ? 'FX\nMixed' : 'FX\nActive',
      bypass !== undefined && state[76] ? [22,2] : undefined,!!bypass,'#e39cff');
  }
  if (slot === 35) return button('Page '+(page%3+1),['samplePage'],false,recordColor);
  if (page > 1) {
    if (page===3 && slot<6) {
      const number=slot+1;
      return button(`Center\nD${number}`,available(number) ? [16,number*64+40] : undefined,
        !!available(number) && deckPan(number)===0,'#74e8e5',!available(number));
    }
    if (slot===8) return button(page===2 ? 'Volume' : 'Pan',undefined,false,navigationColor);
    if (slot === 33 || slot === 34) {
      const down = slot === 33;
      return button('MASTER '+(down ? '−' : '+')+'\n'+(state[146] ?? 100)+'%',
        samplerReady() ? [20,0,down ? -2 : 2] : undefined,false,'#77cdf1');
    }
    return button('');
  }
  if (slot === 25) return button(samplerUtilities ? 'Back to\nTabs' : 'More FX',
    ['samplerUtilities'],samplerUtilities,navigationColor);
  if (slot === 33) return button('Deck FX\nReset',deck ? [22,1] : undefined,false,'#74e8e5',!deck);
  if (slot === 8) return button('Dials\n'+sampleBankNames[sampleBank],['sampleBank'],sampleBank!==0,navigationColor);
  const controls = [
    ['Reverse',10,sample(10)],
    [['Freeze','Grain Freeze','Spectral Freeze'][Math.round(sample(11))],11,sample(11)],
    [['One Shot','Wrap Loop','Ping Pong'][Math.round(sample(9))],9,sample(9)],
    ['Glitch',12,sample(12)],['Chaos',6,sample(6)],['Mute',28,sample(28)],
    ['Waveform',35],['Deck Solo',31,sample(31)]
  ];
  const control = controls[slot];
  return control ? button(control[0],selectedCommand(control[1]),!!control[2],sampleColor,!deck) : button('');
}

function recordButton(slot) {
  const revision = state[162];
  if (slot === 10) return button('Record', ['recordPage', 0], true, recordColor);
  if (slot === 12) return button('Arm All', [23, 23, revision], false, recordColor);
  if (slot === 13) return button('Disarm All', [23, 0, revision], false, '#999999');
  if (slot === 14) return button('Instruments', ['recordPage', 1], recordPage === 1, navigationColor);
  if (slot === 15) return button('Sample Tracks', ['recordPage', 2], recordPage === 2, navigationColor);
  if (slot === 34 && state.length >= 187) {
    const printed = state[186] === 1;
    return button(`Playback\n${printed ? 'Printed' : 'Live'}`, [24, 0, revision], printed, navigationColor);
  }
  if (slot === 35) return button(`Capture\n${captureLabel()}`, [13], !!state[2], recordColor);
  const offset = slot - 16;
  const instruments = recordPage === 1;
  if (offset < 0 || offset >= (instruments ? 16 : 6)) return button('');
  const index = instruments ? offset : 16 + offset;
  const arm = state[163 + index] ?? -1;
  const label = instruments ? `Ch ${offset + 1}` : `Deck ${offset + 1}`;
  const name = Array.from(recordNames[index] || 'Track').slice(0, 22).join('');
  return arm < 0 ? button(label + '\nUnavailable', undefined, false, '#777777')
    : button(label + '\n' + name, [23, index + 1, revision], arm > 0, arm > 0 ? recordColor : '#999999');
}

function describe({slot, nativePage}) {
  const page = nativePage ?? samplePage;
  if (page === 1 && recordPage) {
    if (slot < 9) return button(tabs[tabOrder[slot]], [1, tabOrder[slot]]);
    if (slot === 9) return button(`Global Solo\n${isOn(value(24))}`, [3], !!value(24), soloColor);
    if (slot === 11) return button('Samples\nfrom Hell', [1, 9], false, sampleColor);
    return recordButton(slot);
  }
  if (page>1 || state[1]===9) {
    if (slot===15) return button(`Global Solo\n${isOn(value(24))}`,[3],!!value(24),soloColor);
    if (page===1 && slot===16) return button('Record', ['recordPage', 1], false, recordColor);
    if (slot===16) return button(`Capture\n${captureLabel()}`,[13],!!state[2],recordColor);
    if (page===1 && slot<9) {
      const tab=tabOrder[slot];
      if (samplerUtilities) return sampleButtons(slot,page);
      return button(tabs[tab],[1,tab],false,tabColors[tab]);
    }
    return sampleButtons(slot,page);
  }
  if (slot < 9) return button(tabs[tabOrder[slot]],[1,tabOrder[slot]],state[1]===tabOrder[slot]);
  if (slot === 9) return button(`Global Solo\n${isOn(value(24))}`,[3],!!value(24));
  if (slot === 10) return button('Record', ['recordPage', 1], false, recordColor);
  if (slot === 11 && state.length>=109) return button('Samples\nfrom Hell',[1,9],false);
  if (state[0] !== 1) return button(slot === 11 ? 'Open Mappa' : '');
  if (state[1] === 8) return matrixButton(slot);
  const actions = pageButtons(state[1]);
  if (slot === 35 && actions.length > 23) return button('More',['more']);
  return actions[state.length>=109 ? slot - 12 + subpage*23 : slot - 11 + subpage*24] || button('');
}

function keyColor(slot, action) {
  if (!action.title) return '#000000';
  if (action.color) return action.color;
  if (slot < tabOrder.length) return tabColors[tabOrder[slot]];
  if (slot === 9) return soloColor;
  if (slot === 10) return recordColor;
  if ((slot === 11 && state.length>=109) || state[1] === 9 || action.cmd?.[0]>=19) return sampleColor;
  const [op, param] = action.cmd ?? [];
  if (op === 3 || (op === 5 && param === 24 && action.lit)) return soloColor;
  if (op === 5 && param === 5) return stopColor;
  if (op === 4) {
    return [recordColor, playColor, recordColor, stopColor, navigationColor, navigationColor, tabColors[5]][param-1];
  }
  if (op === 11) return tabColors[6];
  if (op === 12) return tabColors[4];
  if (state[1] === 1 && op === 5 && [9,38,62,63,64].includes(param)) return tabColors[3];
  if (state[1] === 2 && [6,7,8].includes(op)) return tabColors[1];
  return tabColors[state[1]] ?? tabColors[0];
}

function keyImage(color, appearance) {
  const cacheKey = `${color}|${appearance}`;
  if (!keyImages.has(cacheKey)) {
    const active = appearance === 'active';
    const toggle = appearance === 'toggle';
    const disabled = appearance === 'disabled';
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144">
      <rect width="144" height="144" fill="#090c12"/>
      <rect x="5" y="5" width="134" height="134" rx="16" fill="${color}" fill-opacity="${disabled ? 0.06 : active ? 0.56 : toggle ? 0.28 : 0.23}"/>
      <rect x="5" y="5" width="134" height="134" rx="16" fill="none" stroke="${color}" stroke-opacity="${disabled ? 0.28 : active || toggle ? 1 : 0.78}" stroke-width="${active ? 6 : 2}"/>
      <rect x="24" y="124" width="96" height="${active ? 7 : 4}" rx="2" fill="${color}" opacity="${disabled ? 0.25 : 1}"/>
    </svg>`;
    keyImages.set(cacheKey, `data:image/svg+xml,${encodeURIComponent(svg)}`);
  }
  return keyImages.get(cacheKey);
}

const args = Object.fromEntries(process.argv.slice(2).reduce((pairs,arg,i,list)=>{
  if (i%2===0) pairs.push([arg,list[i+1]]);
  return pairs;
},[]));
const xlDevices = new Map();
function registerDevice(id, details) {
  if (id && details?.size?.columns===9 && details.size.rows===4 && !xlDevices.has(id)) {
    xlDevices.set(id,undefined);
  }
}
try {
  for (const device of JSON.parse(args['-info']).devices ?? []) registerDevice(device.id,device);
} catch {}

function switchProfile(device, payload) {
  if (!device || ws.readyState!==WebSocket.OPEN) return;
  ws.send(JSON.stringify({event:'switchToProfile',context:args['-pluginUUID'],device,payload}));
}

let fxOpen=false;
let windowChangedAt=0;
function syncProfile() {
  const open=state[160]===1;
  if (open!==fxOpen) {
    fxOpen=open;
    windowChangedAt=Date.now();
  }
  if (Date.now()-windowChangedAt<150 || ws.readyState!==WebSocket.OPEN) return;
  const visibleDevices=new Set([...contexts.values()].map(control=>control.device));
  for (const [device,previous] of xlDevices) {
    if (previous===fxOpen) continue;
    if (fxOpen && !visibleDevices.has(device)) switchProfile(device,{profile:profileName,page:0});
    if (!fxOpen && previous===true && visibleDevices.has(device)) switchProfile(device,{});
    xlDevices.set(device,fxOpen);
  }
}

const ws = new WebSocket(`ws://127.0.0.1:${args['-port']}`);
function send(event,context,payload) {
  if (ws.readyState===WebSocket.OPEN) ws.send(JSON.stringify({event,context,payload}));
}
ws.addEventListener('open',()=>ws.send(JSON.stringify({event:args['-registerEvent'],uuid:args['-pluginUUID']})));
ws.addEventListener('message',({data})=>{
  const {event,context,payload,device,action,deviceInfo}=JSON.parse(data);
  if (event==='deviceDidConnect') registerDevice(device,deviceInfo);
  if (event==='deviceDidDisconnect') xlDevices.delete(device);
  if (event==='willAppear') {
    const {coordinates,settings,controller}=payload;
    const dial=controller==='Encoder';
    const nativePage=Number(settings.nativePage) ||
      (action?.startsWith('com.frankmappa.control.deck-') ? 2 : undefined);
    contexts.set(context,{device,dial,nativePage,slot:settings.slot ?? (dial?coordinates.column:coordinates.column+9*coordinates.row)});
    if (dial) {
      send('setFeedbackLayout',context,{layout:'dial-layout.json'});
    }
  }
  if (event==='willDisappear') contexts.delete(context);
  const control=contexts.get(context);
  if (!control) return;
  if (event==='keyDown' && !control.dial) {
    const cmd=describe(control).cmd;
    control.pressed = cmd;
    if (cmd?.[0]===19) {
      const deck=cmd[1];
      for (let i=queue.length-1;i>=0;i--) {
        const [op,arg]=queue[i];
        if (op===16 && arg%64===36 && (deck===0 || Math.floor(arg/64)===deck)) queue.splice(i,1);
      }
      if (deck===0) stops.length=0;
      stops.push(deck);
      flush();
    }
  }
  if (event==='keyUp' && !control.dial) {
    const cmd=control.pressed;
    control.pressed=undefined;
    if (cmd?.[0]===19) return;
    if (cmd?.[0]==='samplePage') {
      if (control.nativePage) {
        switchProfile(device,{profile:profileName,page:control.nativePage%3});
      } else {
        samplePage=samplePage%3+1;
      }
      for (const visible of contexts.values()) if (visible.dial) visible.last=undefined;
      for (let i=queue.length-1;i>=0;i--) if (queue[i][0]===17 || queue[i][0]===21) queue.splice(i,1);
    }
    else if (cmd?.[0]==='samplerUtilities') {
      samplerUtilities=!samplerUtilities;
      if (!samplerUtilities) {
        sampleBank=0;
        for (let i=queue.length-1;i>=0;i--) if (queue[i][0]===17) queue.splice(i,1);
      }
    }
    else if (cmd?.[0]==='recordPage') recordPage = cmd[1];
    else if (cmd?.[0]==='more') subpage=1-subpage;
    else if (cmd?.[0]==='sampleBank') {
      sampleBank=(sampleBank+1)%sampleKnobs.length;
      for (let i=queue.length-1;i>=0;i--) if (queue[i][0]===17) queue.splice(i,1);
    }
    else {
      if (cmd?.[0]===1) { recordPage=0; pendingPage=cmd[1]; }
      if (cmd?.[0]===15) pendingDeck=cmd[1];
      if (cmd?.[0]===1 || cmd?.[0]===15) settleUntil=Date.now()+1000;
      dispatch(cmd);
    }
  }
  const mixerPage=control.nativePage ?? (state[1]===9 ? samplePage : 1);
  if (event==='dialDown' && control.dial && mixerPage===3 && available(control.slot+1)) {
    dispatch([16,(control.slot+1)*64+40]);
  }
  if (event==='dialRotate' && control.dial && !(recordPage && mixerPage===1) && pendingPage===undefined && (pendingDeck===undefined || mixerPage>1)) {
    const ticks=Math.max(-100,Math.min(100,payload.ticks));
    if (mixerPage>1) {
      const deck=control.slot+1;
      if (samplerReady() && available(deck)) dispatch([21,deck*64+(mixerPage===2 ? 7 : 8),ticks]);
    } else if (state[1]===9) {
      const deck=selectedDeck();
      const knob=dialFor(9,control.slot);
      if (deck && knob && (knob[1]<34 || rotaryReady())) dispatch([17,deck*64+knob[1],ticks]);
    } else if (state[1]===8) {
      dispatch([2,control.slot+1,ticks]);
    } else if (rotaryReady()) {
      const knob=dialFor(state[1],control.slot);
      if (knob) dispatch([18,state[1]*256+knob[1],ticks]);
    }
  }
});
ws.addEventListener('close',()=>process.exit());
setInterval(()=>{
  state=readState();
  syncProfile();
  if (Date.now()>=settleUntil && (pendingPage!==undefined || pendingDeck!==undefined)) queue.length=0;
  if (state[1]===pendingPage || Date.now()>=settleUntil) pendingPage=undefined;
  if (selectedDeck()===pendingDeck || Date.now()>=settleUntil) pendingDeck=undefined;
  if (displayPage!==state[1]) {
    recordPage=0;
    displayPage=state[1]; subpage=0; samplePage=1; sampleBank=0; samplerUtilities=false;
  }
  flush();
  for (const [context,control] of contexts) {
    if (control.dial) {
      const page=state[1];
      const knob=dialFor(page,control.slot);
      let title='Dial', label='Offline', percent=0;
      const mixerPage=control.nativePage ?? (page===9 ? samplePage : 1);
      if (mixerPage>1) {
        const deck=control.slot+1;
        title=(mixerPage===2 ? 'VOL ' : 'PAN ')+deck;
        label='No deck';
        if (samplerReady() && available(deck)) {
          const db=state[129+deck];
          const pan=deckPan(deck);
          label=mixerPage===2 ? db+' dB' : pan===0 ? 'Center' : (pan<0 ? 'L ' : 'R ')+Math.abs(pan)+'%';
          percent=mixerPage===2 ? (db+60)/60*100 : (pan+100)/2;
        }
      } else if (page===8) {
        title=volumes[control.slot];
        percent=Math.round(value(params[control.slot]));
        label=percent+'%';
      } else if (knob) {
        const [name,id,min,max,format]=knob;
        title=name;
        if (page===9 && !selectedDeck()) label='No deck';
        else if ((page===9 && id<34) || rotaryReady()) {
          const current=page===9 ? sample(id) : pageValue(id);
          const display = id===2 ? Number((2**current).toFixed(3))+'x' : Number(current.toFixed(2))+format;
          label=page===9 ? 'D'+selectedDeck()+'  '+display : pageLabel(id,current,min,format);
          percent=(current-min)/(max-min)*100;
        } else label='Update helper';
      }
      const signature=JSON.stringify([title,label,percent]);
      if (control.last!==signature) {
        send('setFeedback',context,{parameter:title,value:label,indicator:{value:Math.max(0,Math.min(100,percent))}});
        control.last=signature;
      }
    } else {
      const action = describe(control);
      const {title, lit} = action;
      const appearance = action.disabled ? 'disabled' : lit ? 'active' : title.endsWith('\nOFF') ? 'toggle' : 'rest';
      const image = keyImage(keyColor(control.slot, action), appearance);
      if (control.lastLit !== lit) send('setState',context,{state:lit?1:0});
      if (control.lastImage !== image || control.lastLit !== lit) {
        send('setImage',context,{image,target:0});
      }
      if (control.lastTitle !== title || control.lastLit !== lit) send('setTitle',context,{title,target:0});
      control.lastLit = lit;
      control.lastImage = image;
      control.lastTitle = title;
    }
  }
},50);
