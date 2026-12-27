import {scoreFrame,parts} from './score.mjs';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const dataRoot = path.join(os.homedir(), 'Library/Application Support/REAPER/Data');
const bridgeDirs = process.env.FRANK_MAPPA_BRIDGE
  ? [process.env.FRANK_MAPPA_BRIDGE]
  : ['FrankMappa580'].map(name => path.join(dataRoot, name));
const typeLines={
 "Major triad": [
  "Major",
  "triad"
 ],
 "Minor triad": [
  "Minor",
  "triad"
 ],
 "Random Diatonic": [
  "Random",
  "Diatonic"
 ],
 "Random Chromatic": [
  "Random",
  "Chromatic"
 ],
 "Minor sixth": [
  "Minor",
  "sixth"
 ],
 "Major sixth": [
  "Major",
  "sixth"
 ],
 "Flat ninth": [
  "Flat",
  "ninth"
 ],
 "Major ninth": [
  "Major",
  "ninth"
 ],
 "Minor third": [
  "Minor",
  "third"
 ],
 "Major third": [
  "Major",
  "third"
 ],
 "Minor seventh": [
  "Minor",
  "seventh"
 ],
 "Major seventh": [
  "Major",
  "seventh"
 ],
 "Jazz shell (dominant)": [
  "Jazz shell",
  "(dominant)"
 ],
 "Jazz shell (major)": [
  "Jazz shell",
  "(major)"
 ],
 "Jazz shell (minor)": [
  "Jazz shell",
  "(minor)"
 ],
 "Jazz altered": [
  "Jazz",
  "altered"
 ],
 "Jazz upper structure": [
  "Jazz upper",
  "structure"
 ],
 "Whole tone": [
  "Whole",
  "tone"
 ],
 "Chromatic clusters": [
  "Chromatic",
  "clusters"
 ],
 "Twelve-tone row": [
  "Twelve-tone",
  "row"
 ],
 "Open fifths / ninths": [
  "Open fifths",
  "/ ninths"
 ]
};
const mixerTitle = 'ENC MODE\nMixer';
const samplesTitle = 'Samples\nfrom Hell';
const tabs = ['General', 'Harmony', 'Sequencer', 'Record', 'Looper', 'Mapping', 'Scenes', 'Notation', 'Matrix', 'Samples from Hell'];
// These accents belong to the control grid, separate from the tabs.
const tabColors = ['#d5e3ff','#62ec9c','#57bdff','#bf9aff','#ffb66c','#fa95b6','#6bf0cd','#f3c1ff','#8fdff0','#76ddd0'];
// Match the REAPER JSFX tab surfaces. These colors apply to navigation only.
const navigationAccents = ['#ffb41f', '#00e781', '#ff32ce', '#ff303d', '#fff000', '#844bff', '#ff7621', '#99ef24', '#338aff', '#00e0ff'];
const tabOrder = [8,1,4,5,7,3,9,6,2];
const profileName = 'Frank Mappa 5.8.0';
const sampleColor = '#76ddd0';
const deckPlayColor = '#ff786e';
const sampleKnobs = [
  [['Speed',2,-6,4,' oct'],['Granular pitch',3,-36,36,' st'],['Formant',4,-24,24,' st'],['Glitch',12,0,100,'%'],['Chaos',6,0,100,'%'],['Drive',23,0,100,'%']],
  [['Start',13,0,99.9,'%'],['End',14,0.1,100,'%'],['Size',15,8,500,' ms'],['Scatter',16,0,100,'%'],['Density',17,0,100,'%'],['Glitch',12,0,100,'%']],
  [['Bits',20,3,16,''],['Rate cut',21,1,64,'×'],['Ring',22,0,2000,' Hz'],['Drive',23,0,100,'%'],['Width',24,0,200,'%'],['Echo',27,0,100,'%']],
  [['LFO',18,0,100,'%'],['LFO rate',19,0.02,20,' Hz'],['Sync',25,0,16,' beats'],['Slices',26,1,32,''],['Brightness',29,0,100,'%'],['Morph',30,0,100,'%']],
  [['Shift',34,-600,600,' Hz'],['Resonance',35,0,100,'%'],['Resonator',36,25,4000,' Hz'],['Pan',8,-100,100,'%'],['Width',24,0,200,'%'],['Volume',7,-60,0,' dB']]
];
const pageKnobs = [
  [["Notes",1,1,128,null],["Trigger",2,0,1,["Note Group","Repeated pitch"]],["Order",3,0,1,["Sequential","Random"]],["Mode",13,0,2,["Mappa","Chord","Split"]],["Split note",14,0,127,null],["Dynamics",40,0,3,["Off","Slight","Mild","Very exaggerated"]]],
  [["Voices",8,1,6,["1","2","3","4","5","Cluster"]],["Type",9,0,28,["Thirds","Quartal","Fifths","Octaves","Major triad","Minor triad","Random Diatonic","Random Chromatic","Minor sixth","Major sixth","Flat ninth","Major ninth","Minor third","Major third","Tritone","Minor seventh","Major seventh","Jazz shell (dominant)","Jazz shell (major)","Jazz shell (minor)","Jazz altered","Jazz upper structure","Whole tone","Diminished","Chromatic clusters","Twelve-tone row","Open fifths / ninths","Suspended","Pentatonic"]],["Routing",12,0,3,["Same channel","Spread","Fixed voices (same-channel fallback)","Fixed voices (spread fallback)"]],["Direction",15,0,1,["Above","Below"]],["Inversion",63,0,6,["Root","1st","2nd","3rd","4th","5th","6th"]],["Voice cap",64,3,7,null]],
  [["Division",28,1,64,null],["Rhythm",29,0,2,["Straight","Dotted","Tuplet"]],["Pattern",34,0,5,["Up","Down","Up Down","Played order","Random","Chord"]],["Gate",35,1,99,null],["Tuplet notes",30,1,32,null],["Tuplet time",31,1,32,null]],
  [],
  [["Bars",42,0,64,null],["Meter top",43,1,15,null],["Meter unit",44,0,1,["Quarter","Eighth"]],["Quant grid",47,0,6,["Quarter","Eighth","Sixteenth","Thirty-second","Quarter triplet","Eighth triplet","Sixteenth triplet"]],["Quant %",48,0,100,null],["Speed",51,0,2,["Half","Normal","Double"]]],
  [["Map mode",101,0,2,["Legacy","Ranges","Custom"]],["Map channel",102,0,15],["Note low",103,0,127],["Note high",104,0,127],["Velocity low",105,1,127],["Velocity high",106,1,127]],
  [["Scene bank",107,0,15],["Recall CC",108,0,127],["Next CC",109,0,127],["Entry channel",110,0,16],["Entry program",111,0,127],["Entry CC value",112,0,127]],
  [["CC transform",113,0,1,["Off","On"]],["CC channel",102,0,15],["Source CC",114,-1,127],["Target CC",115,0,127],["Output min",116,0,127],["Output max",117,0,127]]
];
const rawSample = p => state[p>=34 ? 93+p : 77+p] ?? 0;
const sampleBypassed = p => (p===6 || p===12) && rawSample(p)<0;
const sample = p => sampleBypassed(p) ? -1-rawSample(p) : rawSample(p);
const dialOrder = (() => {
  try { return JSON.parse(fs.readFileSync(path.join(bridgeDirs[0], 'dial-order.json'), 'utf8')) || {}; }
  catch { return {}; }
})();
const sampleBankNames = ['Main','Grain','FX','Motion','Tone'];
function dialFor(page, slot) {
  if (page===8 || page===7) return undefined;
  if (page===5 && state[214]) page=7;
  if (page===9 && sampleBank===0) return sampleKnobs[0][slot];
  const order=dialOrder[page===9 ? 'Samples '+sampleBankNames[sampleBank] : page===7 ? 'Control' : tabs[page]];
  const valid=Array.isArray(order) && order.length===6 && new Set(order).size===6
    && order.every(n=>Number.isInteger(n) && n>=1 && n<=6);
  const index=valid ? order[slot]-1 : slot;
  if(page===1)return musicalDial(index);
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
let tabsExpanded = true;
let pendingPage;
let pendingDeck;
let pendingSubview;
let pendingSubviewUntil=0;
let settleUntil = 0;
const captureLabel = () => ['Offline','Ready','Recording','Protected'][state[185]] ?? 'Protected';
const recordColor = '#ff3546';
const recordIdleColor = '#f3414b';
const recordActiveColor = '#ff263e';
const soloColor = '#fff332';
const muteColor = '#2de2c2';
const playColor = '#418cff';
const stopColor = '#ff9b3d';
const browseColor = '#ff6ceb';
const selectColor = '#54edaa';
const navigationColor = '#bca2ff';
const controlColor = '#39c9ff';
const keyImages = new Map();
const holdDuration = 600;
const volumes = ['Solo', 'Sequencer', 'Looper', 'Hold', 'Master'];
const params = [53, 41, 45, 16, 54];
const notes = ['C','C#','D','Eb','E','F','F#','G','Ab','A','Bb','B'];
const scales = ['Major','Natural Minor','Chromatic','Harmonic Minor','Melodic Minor','Dorian','Phrygian','Lydian','Mixolydian','Locrian','Harmonic Major'];
const contexts = new Map();
const queue = [];
const stops = [];
let state = [];
let request;
let matrixNames = [];
let recordNames = [];
let sceneNames = [];
let recordPage = 1;
let displayPage = -1;

let panel=[];
const layerDials=()=>state[1]===8 && panel[51]==='MATRIX LAYERS' && !fixedEditor() && !mixer();
const matrixDials=()=>state[1]===8 && !fixedEditor() && !mixer() && !noteStrip();
function readState() {
  panel=[];
  matrixNames = [];
  recordNames = [];
  sceneNames = [];
  for (const dir of bridgeDirs) {
    const stateFile = path.join(dir, 'state');
    try {
      const updatedAt = fs.statSync(stateFile).mtimeMs;
      if (Date.now() - updatedAt > 2000) continue;
      const [values, , ...names] = fs.readFileSync(stateFile, 'utf8').split('\n');
      const snapshot = values.split(' ').map(Number);
      if (snapshot[0] !== 1 || snapshot[147] !== 577 || snapshot.length < 223) continue;
      const nextRequest = path.join(dir, 'request');
      if (request !== nextRequest || snapshot[109] !== state[109]) queue.length = stops.length = 0;
      request = nextRequest;
      matrixNames = names.slice(0, 16);
      recordNames = names.slice(16, 38);
      sceneNames = names.slice(38, 46);
      try { panel=fs.readFileSync(path.join(dir,'panel579'),'utf8').split('\n'); } catch {}
      return snapshot;
    } catch {}
  }
  request = undefined;
  panel=[];
  return [];
}

const fixedEditor = () => state[1]===8 && state.length>=242 && state[225]===1;
const mixer = () => !!state[213] && !fixedEditor();
const fixedPitches = ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'];
const autoScales=['Major Pent.', 'Minor Pent.', 'Major Blues', 'Minor Blues', 'Major', 'Natural Minor', 'Melodic Minor', 'Harmonic Min.', 'Whole Tone'];
const autoIntervals=['Root + 5', 'Root + b7', 'Root + 7', 'Root + b3', 'Root + 3', 'Root + 4', 'Root + b5', 'Root + 6'];
const fixedSlots = [1,2,5,6,7,8,10,11,12,13,14,15];
// Selection, note and probability edits are ordered, so a quick turn after a press stays valid.
const changesBank = cmd => cmd?.[0]===48 && (cmd[1]%100<=3 || [36,44,46].includes(cmd[1]%100) || cmd[1]===847 || cmd[1]===840);
const blocksTurns = cmd => cmd?.[0]===48 && !(cmd[1]%100>=37 && cmd[1]%100<=42) && (!fixedEditor() || cmd[1]===840);
const steps = [1,5,10];
const setting = n => [48,state[1]*100+n,state[162]];
let blockedUntil=0, previousMode='';
function dispatch(cmd) {
  if (blocksTurns(cmd) || cmd?.[0]===1) {
    blockedUntil=Date.now()+220;
    if (changesBank(cmd)) {
      for (let i=queue.length-1;i>=0;i--) if ([2,17,18,21,49].includes(queue[i][0])) queue.splice(i,1);
    }
  }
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
    if (op===48 && arg!==840 && arg!==841 && arg%100>=37 && arg%100<=42 && (!barDial() || Math.floor(arg/100)!==state[1]) || op===2 && (!mixer() || Math.floor(arg/10)!==state[1]) || op===49 && !(arg===13 && mixer()) && (mixer() || (arg>=21?!editView():state[1]!==8 || (arg>=5 && arg<=10)!==fixedEditor())) || [17,18,21,50].includes(op) && mixer() || op===17 && (state[1]!==9 || Math.floor(arg/64)!==selectedDeck())
        || op===18 && (editView() || Math.floor(arg/256)!==state[1])) queue.shift();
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
const harmonySlots = [
  18,19,20,21,22,23,24,25, // Hold, voices, cluster, direction
  12,13,14,15,            // Harmony type, routing, performance mode
  27,28,29,30,31,32,33,34,16 // Chord mode, chord, inversion, voice cap, latch
];
const pageSlots = [
  [13,14,22,31,27],        // General: load, count, panic, reconnect and Mappa window
  harmonySlots,
  [12,13,14,15,16, // Sequence, division, rhythm and pattern
   18,19,20,21,   // Gate, hold, key
   22,23,27,28],  // Scale and transpose
  [],
  [18,19,20,21,22,23,24,3,6,28,29],
  [18,19,20],
  [18,19,20,21,22,23,24,25,27,28,29,30,31,32,33,34],
  [18]
];
const loopButtons = ['Rec','Play','Dub','Stop','Undo','Redo','Clear'];

function mappaWindowButton() {
  const floating = state[198];
  if (floating !== 0 && floating !== 1) return button('');
  return button(floating ? 'Close\nMappa' : 'Open\nMappa', [43,0,state[162]], floating === 1, navigationColor);
}

function pageButtons(page) {
  switch (page) {
    case 0: {
      const canLoad = !(state[191] & 4);
      return [
        button('Load\nInstruments', canLoad ? [52,0,0] : undefined, false, '#77ded6', !canLoad),
        button(''),
        button('Panic',[5,5,1]),
        button('Reconnect\nGuitar',[31],false,'#77ded6'),
        mappaWindowButton(),
      ];
    }
    case 1: return [
      toggle('Hold',6),
      ...[1,2,3,4,5].map(voices => button('Voice '+voices, [5,8,voices], value(8) === voices, tabColors[3])),
      button('Cluster', [5,8,6], value(8) === 6, tabColors[3]),
      button(value(15) ? 'Below' : 'Above', [5,15,1-value(15)], !!value(15), tabColors[3]),
      ...step('Type',9,0,28),
      cycle('Routing',12,['Same','Spread','Fixed','Fixed +']),
      cycle('Mode',13,['Mappa','Chord','Split']),
      ...step('Chord mode',38,0,19),
      ...step('Chord',62,0,32),
      ...step('Inversion',63,0,6),
      ...step('Voice cap',64,3,7),
      button(`Chord Latch\n${isOn(value(39))}`, [5,39,1-value(39)], !!value(39))
    ];
    case 2: return [
      toggle('Sequence',27),...step('Division',28,1,64),
      cycle('Rhythm',29,['Straight','Dotted','Tuplet']),
      cycle('Pattern',34,['Up','Down','Up Down','Played','Random','Chord']),
      ...step('Gate',35,1,99),toggle('Seq Hold',36),
      button(`Key\n${notes[state[5]]}`,[7,(state[5]+1)%12]),
      button(`Scale\n${scales[state[6]]}`,[8,(state[6]+1)%11]),
      button(`Seq Scale\n${isOn(state[4])}`,[6,1-state[4]],!!state[4]),
      ...step('Transpose',25,-48,48)
    ];
    case 4: return [...loopButtons.map((title,i)=>button(title,[4,i+1],i>=4 ? !!((state[75] ?? 0) & (1 << (i-4))) : [[1,4],[2,3,5],[3],[0]][i].includes(state[3]))),toggle('Sync',49),toggle('Quantize',46),button('Reverse\n'+isOn(value(50)),[5,50,1-value(50)],!!value(50)),cycle('Speed',51,['Half','Normal','Double'])];
    case 5: return ['Legacy','Ranges','Custom'].map((title,i)=>button(title,[9,i],state[7]===i));
    case 6: return Array.from({length:16},(_,i)=>{
      const index=state[9]*8+i%8;
      const saved=state[206] !== 578 || !!(state[212] & (1 << (i%8)));
      const action = button(`${i<8?'Save':'Recall'}\n${index+1}`,
        i<8 ? [12,index] : saved ? [11,index+1] : undefined, saved && state[206] === 578,
        undefined, i>=8 && !saved);
      const name = i >= 8 ? sceneNames[i - 8]?.trim() : undefined;
      return name ? {...action, title: name, matrixLabel: {channel: index+1, status: 'Recall'}} : action;
    });
    default: return [];
  }
}

function fixedButton(slot) {
  const channel=state[227];
  if (slot===0) return button('Fixed Notes\n'+isOn(state[226]),setting(41),!!state[226],state[226]?selectColor:'#999999');
  if (slot===3) return button('Matrix',setting(40));
  const note=fixedSlots.indexOf(slot);
  if (note>=0) {
    const owner=state[230+note], mine=owner===channel;
    if (owner===-2) return button('');
    if (state[246] & (1<<note)) {
      const busy=owner && !mine;
      return button(fixedPitches[note]+'\n'+(owner===-1?'Mixed':busy?'Ch '+owner:'Preview'),setting(60+note),true,busy?'#ffc661':'#fff000');
    }
    return button(fixedPitches[note]+'\n'+(owner===-1?'Mixed':owner?'Ch '+owner:'–'),setting(60+note),mine,
      mine?selectColor:owner?'#ffc661':'#77beff');
  }
  if (slot>=18 && slot%9<8) {
    const ch=slot-17-Number(slot>=27), selected=ch===channel;
    return {...button(matrixNames[ch-1] || recordNames[ch-1] || 'Ch '+ch,setting(10+ch),selected,
      selected?selectColor:tabAccent(8)),matrixLabel:{channel:ch,status:selected?'Selected':''}};
  }
  return button('');
}

function matrixButton(slot) {
  if (slot===3 && state.length>=242) return button('Fixed Notes',setting(40),false,ink.orange);
  const solo = value(24);
  const limit = state[187] ?? 0;
  const mask = state[188] ?? 0;
  const enabledMask = value(4);
  const canSelect = matrixNames.some((name, index) => name && (enabledMask & (1 << index)));
  const rangeReady = state[206] === 578;
  const rangeStatus = state[207] === 1 ? 'ON' : state[207] === 2 ? 'Waiting' : 'OFF';
  const editorAvailable = rangeReady && state[208] > 0;
  const editRange = editorAvailable ? [45,0,state[162]] : undefined;
  if (slot === 8 && !tabsExpanded) {
    return button('Set Range\n' + (editorAvailable ? 'MIDI Notes' : 'Offline'), editRange, false, '#62e0cf', !editorAvailable);
  }
  if (slot === 17) {
    const action = button('Range\n' + rangeStatus,
      rangeReady ? [46,0,state[162]] : undefined, rangeStatus !== 'OFF',
      rangeStatus === 'OFF' ? '#ff304b' : rangeStatus === 'Waiting' ? '#ffaf24' : '#43efaf', !rangeReady);
    return tabsExpanded && editRange ? {...action, title: action.title+'\nHold: Set', holdCmd: editRange} : action;
  }
  if (slot===1) return {...cycle('Order',3,['In order','Random']),color:navigationColor};
  if (slot===2) {
    const on=!state[220] && !value(2);
    return button('Note Group\n'+isOn(on),setting(2),on,on?'#72e89d':'#999999');
  }
  if (slot >= 10 && slot <= 14) {
    const size = slot - 9;
    const active = size === 1 ? !!solo && !limit : limit === size;
    const title = 'Solo ' + ['One','Two','Three','Four','Five'][size - 1];
    const enabled = state.length >= 198 && (canSelect || active);
    return button(title, enabled ? [25,size] : undefined, active, enabled ? '#ffd47d' : '#818e9f', !enabled);
  }
  if (slot === 15) {
    const rotate = state[189] === 1;
    return button(rotate ? 'Rotate' : 'Together', [27], rotate, navigationColor);
  }
  if (slot === 16) {
    const active = !!(solo || limit);
    const enabled = state.length >= 198 && (canSelect || active);
    return button(`Global Solo\n${isOn(active)}`, enabled ? [39] : undefined,
      active, enabled ? soloColor : '#818e9f', !enabled);
  }
  const row = Math.floor(slot / 9);
  const column = slot % 9;
  if (row < 2 || column > 7) return button('');
  const index = (row - 2) * 8 + column;
  const channel = index + 1;
  const name = matrixNames[index]?.trim();
  const enabled = !!(enabledMask & (1 << index));
  const selected = limit > 1 ? enabled && !!(mask & (1 << index)) : solo === channel;
  const available = !!name && state.length >= 198;
  const held=!!((state[250]>>>16)&(1<<index));
  const status = held ? 'HOLD' : !available ? 'Unavailable' : selected ? 'Solo' : !enabled ? 'Skipped' : '';
  const color = held ? '#ffaf24' : parts[index];
  const action = button(name || 'Channel ' + channel, available ? [37,channel,state[162]] : undefined,
    held || (available && selected), color, !available);
  return {...action, channelAccent: true,
    matrixLabel: {channel, status,hit:!held && !!(state[250] & (1<<index)),last:!held && (state[251]&31)===channel}};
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
      if (first===9) return button(`Deck ${number}\n${playing ? '■' : '▶'}`,
        enabled ? (playing ? [19,number] : [16,number*64+36]) : undefined,
        playing,deckPlayColor,!enabled);
      if (first===18) return button(deck===number?'Deck '+number+'\nSelected':'Select '+number,enabled ? [15,number] : undefined,
        deck===number,selectColor,!enabled);
      return button((muted?'Muted ':'Mute ')+number,enabled ? [16,number*64+28] : undefined,
        muted,muteColor,!enabled);
    }
  }
  const bypass = state[161] === undefined ? undefined : state[161]&3;
  const keyboardSampler=!!(state[161]&4);
  const bypassCommand = bypass !== undefined && state[76] ? [22,2] : undefined;
  if (slot === 24) {
    const holdBypass = page > 1 && tabsExpanded && bypassCommand;
    const browse = button(holdBypass ? 'Sampler\nHold: FX Bypass' : 'Sampler',selectedCommand(34),
      !!holdBypass && !!bypass,browseColor,!deck && !holdBypass);
    return holdBypass ? {...browse, holdCmd: bypassCommand} : browse;
  }
  if (slot === 26) return button('Keyboard\n'+(keyboardSampler?'Sampler':'Matrix'),
    samplerReady() ? [22,4] : undefined,keyboardSampler,navigationColor);
  if (slot === 17) return button('MASTER\nSTOP',samplerReady() ? [19,0] : undefined,true,recordColor);
  if ((page === 1 && slot === 34) || (page > 1 && !tabsExpanded && slot === 7)) {
    return button(bypass === 1 ? 'FX\nBypassed' : bypass === 2 ? 'FX\nMixed' : 'FX\nActive',
      bypassCommand,!!bypass,'#e39cff');
  }
  if (slot === 25) {
    const destination = page === 2 ? 1 : 2;
    const title = page === 1 ? 'Page 2 →' : page === 2 ? '← Page 1' : '← Page 2';
    const pager = button(title, ['samplePage', destination], false, recordColor);
    return page === 2 ? {...pager, holdCmd: ['samplePage', 3]} : pager;
  }
  if (page > 1) {
    if (page===2 && slot===2)return button('All FX\n'+(state[253]?'Confirm':'Reset'),setting(45),!!state[253],'#ff3546');
    if (page===3 && slot<6) {
      const number=slot+1;
      return button(`Center\nD${number}`,available(number) ? [16,number*64+40] : undefined,
        !!available(number) && deckPan(number)===0,'#74e8e5',!available(number));
    }
    if (slot === 33 || slot === 34) {
      const down = slot === 33;
      return button('MASTER '+(down ? '−' : '+')+'\n'+(state[146] ?? 100)+'%',
        samplerReady() ? [20,0,down ? -2 : 2] : undefined,false,'#77cdf1');
    }
    return button('');
  }
  if (slot === 33) return button('Deck FX\nReset',deck ? [22,1] : undefined,false,'#74e8e5',!deck);
  if (slot === 8 && !tabsExpanded) return button('Dials\n'+sampleBankNames[sampleBank],['sampleBank'],sampleBank!==0,navigationColor);
  const controls = [
    ['Reverse',10,sample(10)],
    [['Freeze','Grain Freeze','Spectral Freeze'][Math.round(sample(11))],11,sample(11)],
    [['One Shot','Wrap Loop','Ping Pong'][Math.round(sample(9))],9,sample(9)],
    ['Glitch',12,!sampleBypassed(12) && sample(12)],['Chaos',6,!sampleBypassed(6) && sample(6)],[deckMuted(deck)?'Muted':'Mute',28,deckMuted(deck)],
    ['Waveform',35],['Deck Solo',31,sample(31)]
  ];
  const control = controls[slot];
  return control ? button(control[0],selectedCommand(control[1]),!!control[2],sampleColor,!deck) : button('');
}

function recordTargetButton(index) {
  const arm = state[163 + index] ?? -1;
  const label = index < 16 ? `Ch ${index + 1}` : `Deck ${index - 15}`;
  const name = Array.from(recordNames[index] || 'Track').slice(0, 22).join('');
  const enabled = arm >= 0 && !(state[191] & 4);
  const color = index < 16 ? parts[index] : enabled ? (arm > 0 ? recordColor : recordIdleColor) : '#999999';
  return {...button(label + '\n' + (arm < 0 ? 'Unavailable' : name),
    enabled ? [23, index + 1, state[162]] : undefined, arm > 0, color, !enabled),
    channelAccent: index < 16};
}

function sourceArmButton() {
  const arm = state[194] ?? -1;
  const automatic = arm >= 2;
  const armed = arm === 1 || arm === 3;
  const enabled = arm >= 0 && !automatic && !(state[191] & 4);
  const status = arm < 0 ? 'Unavailable' : automatic ? 'Auto-arm' : armed ? 'ON' : 'OFF';
  return button('Mappa Arm\n' + status, enabled ? [33, arm, state[162]] : undefined,
    armed, enabled ? (armed ? recordColor : recordIdleColor) : '#999999', !enabled);
}

function recordButton(slot) {
  const revision = state[162];
  if (slot === 10) {
    return button('Back to\nGeneral', [1, 0], true, navigationColor);
  }
  if (slot === 12 || slot === 13) {
    const all = slot === 12;
    const enabled = state[0] === 1 && !(state[191] & 4);
    return button(all ? 'Arm All' : 'Disarm All', enabled ? [23, all ? 23 : 0, revision] : undefined,
      false, enabled ? (all ? recordColor : ink.crimson) : '#999999', !enabled);
  }
  if (slot===15) return button('Sample\nTracks',setting(3),!mixer(),recordIdleColor);
  const modeSlot=2;
  if (slot === modeSlot && state.length >= 191) {
    const mode = state[190];
    if (state.length >= 193 && mode === 4 && (state[191] & 4)) {
      return button(state[192] ? 'PUNCHING' : 'Hold PUNCH', [29,1], !!state[192], state[192] ? recordActiveColor : recordIdleColor);
    }
    const enabled = state[191] === 0;
    return button(['Protect','Protect','Overdub','Replace','TOUCH\nREPLACE'][mode],
      enabled ? [28, Number(state.length >= 193), revision] : undefined,
      true, enabled ? ['#f3414b','#f3414b','#f05b69','#ff3546','#ff394e'][mode] : '#999999', !enabled);
  }
  const sourceSlot=14;
  if (slot === sourceSlot && state.length >= 187) {
    const printed = state[186] === 1;
    const enabled = state[191] === 0;
    return button(`Playback\n${printed ? 'Printed' : 'Live'}`, enabled ? [24, 0, revision] : undefined, printed, playColor, !enabled);
  }
  if (slot===4) {
    if (state[0] !== 1 || state[190] !== 4) return captureStatus();
    const punching = !!state[192];
    return button('Punch\n' + (punching ? 'Active' : state[191] & 4 ? 'Listening' : 'Ready'),
      undefined, punching, punching ? recordActiveColor : ink.crimson);
  }
  if (slot===1) return sourceArmButton();
  if (slot===3) return recordTransportButton();
  if (slot===6 || slot===7) return draftButton(slot===7);
  if (slot===11) return button(samplesTitle,[1,9],false,sampleColor);
  if (slot>=18 && slot%9<8) return recordTargetButton(slot-18-Number(slot>=27));
  return button('');
}

function captureStatus() {
  return button('Capture\n' + captureLabel(), undefined, state[185] === 2, state[185] === 2 ? recordActiveColor : ink.crimson);
}

function draftButton(commit) {
  const draft = state[196];
  const labels = [
    'Re-perform\nSelect MIDI', 'Cancel Pass\nRecording Draft', 'Discard Draft\nDraft Ready',
    'Re-perform\nMIDI Selected', 'Discard Draft\nNo Draft Items', 'Draft\nOther Project',
    'Re-perform\nStop Transport', 'Draft\nStop Transport'
  ];
  const enabled = commit ? draft === 2 : [1, 2, 3, 4].includes(draft);
  return button(commit ? 'Commit\nDraft' : labels[draft] ?? 'Re-perform\nHelper',
    enabled ? [commit ? 36 : 35, draft, state[162]] : undefined,
    enabled && draft !== 3, enabled ? (draft === 1 ? recordActiveColor : recordColor) : '#999999', !enabled);
}

function recordTransportButton() {
  const phase = state[195];
  const touchReplace = state[190] === 4;
  const action = [ touchReplace ? 'Start\nPunch' : 'Start Rec', touchReplace ? 'Stop Punch' : 'Stop Rec', state[186] === 1 ? 'Play Printed' : 'Play Live', 'Stop Playback' ][phase];
  const color = [recordColor, recordActiveColor, playColor, '#39ed70'][phase];
  const draft = [1, 2, 4, 5, 7].includes(state[196]);
  return action ? button(action, draft ? undefined : [34, phase, state[162]], !draft && (phase === 1 || phase === 3), color, draft)
    : button('Record\nHelper', undefined, false, '#999999', true);
}

function tabAccent(tab) {
  return navigationAccents[tab] ?? navigationColor;
}

function tabButton(tab, page) {
  return button(tab === 9 ? samplesTitle : tabs[tab], [1, tab], (page === 1 || tab === 9) && state[1] === tab, tabAccent(tab));
}



const editLinks={"1": [2, "1 Note", "Chord"], "2": [3, "Rhythm", "Setup"], "4": [2, "Loop", "Tools"], "5": [2, "Note", "Map"], "6": [3, "Scene", "Setup"]};
const editPages={
 "1": [
  {
   "3": [
    "Key",
    "#00deff",
    null,
    [
     "C",
     "C#",
     "D",
     "Eb",
     "E",
     "F",
     "F#",
     "G",
     "Ab",
     "A",
     "Bb",
     "B"
    ]
   ],
   "4": [
    "Scale",
    "#00deff",
    null,
    [
     "Major",
     "Nat Minor",
     "Chromatic",
     "Harm Minor",
     "Mel Minor",
     "Dorian",
     "Phrygian",
     "Lydian",
     "Mixolydian",
     "Locrian",
     "Harm Major"
    ]
   ],
   "5": [
    "Mode",
    "#ff8025",
    null,
    [
     "Mappa",
     "Chord",
     "Split"
    ]
   ],
   "6": [
    "Split note",
    "#ff8025",
    null,
    null
   ],
   "7": [
    "Routing",
    "#16ed70",
    null,
    [
     "Same",
     "Spread",
     "Fixed",
     "Fixed +"
    ]
   ],
   "8": [
    "Fixed parts",
    "#16ed70",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "9": [
    "Chords",
    "#ff3546",
    "Off",
    null
   ],
   "10": [
    "Static",
    "#00deff",
    "Chords",
    null
   ],
   "11": [
    "Diatonic",
    "#16ed70",
    "Chords",
    null
   ],
   "12": [
    "Barry",
    "#ffbc19",
    "Harris",
    null
   ],
   "13": [
    "Legacy",
    "#ff42cc",
    "Chords",
    null
   ],
   "14": [
    "Quality",
    "#fff332",
    "\u2212",
    null
   ],
   "15": [
    "Quality",
    "#fff332",
    "+",
    null
   ],
   "16": [
    "Latch",
    "#ff8025",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "17": [
    "Dynamics",
    "#ff8025",
    null,
    [
     "Off",
     "Slight",
     "Mild",
     "Extreme"
    ]
   ],
   "18": [
    "Diatonic",
    "#16ed70",
    "Triads",
    null
   ],
   "19": [
    "Diatonic",
    "#16ed70",
    "7ths",
    null
   ],
   "20": [
    "Diatonic",
    "#16ed70",
    "9ths",
    null
   ],
   "21": [
    "Diatonic",
    "#16ed70",
    "11ths",
    null
   ],
   "22": [
    "Diatonic",
    "#16ed70",
    "13ths",
    null
   ],
   "23": [
    "Octave \u2212",
    "#ff42cc",
    null,
    null
   ],
   "24": [
    "Octave +",
    "#ff42cc",
    null,
    null
   ],
   "25": [
    "Octave",
    "#ff42cc",
    "Reset",
    null
   ],
   "27": [
    "Invert \u2212",
    "#ffbc19",
    null,
    null
   ],
   "28": [
    "Invert +",
    "#ffbc19",
    null,
    null
   ],
   "29": [
    "Cap \u2212",
    "#ffbc19",
    null,
    null
   ],
   "30": [
    "Cap +",
    "#ffbc19",
    null,
    null
   ],
   "31": [
    "Spread \u2212",
    "#00deff",
    null,
    null
   ],
   "32": [
    "Spread +",
    "#00deff",
    null,
    null
   ],
   "33": [
    "Direction",
    "#16ed70",
    null,
    [
     "Above",
     "Below"
    ]
   ],
   "34": [
    "Voices",
    "#16ed70",
    null,
    [
     "1",
     "2",
     "3",
     "4",
     "5",
     "Cluster"
    ]
   ]
  },
  [
   [
    "Key",
    0,
    11,
    "#00deff",
    [
     "C",
     "C#",
     "D",
     "Eb",
     "E",
     "F",
     "F#",
     "G",
     "Ab",
     "A",
     "Bb",
     "B"
    ]
   ],
   [
    "Scale",
    0,
    10,
    "#00deff",
    [
     "Major",
     "Nat Minor",
     "Chromatic",
     "Harm Minor",
     "Mel Minor",
     "Dorian",
     "Phrygian",
     "Lydian",
     "Mixolydian",
     "Locrian",
     "Harm Major"
    ]
   ],
   [
    "Quality",
    0,
    51,
    "#fff332",
    [
     "Major",
     "Minor",
     "Diminished",
     "Augmented",
     "Major 6",
     "Minor 6",
     "Dominant 7",
     "Major 7",
     "Minor 7",
     "Minor-major 7",
     "Half dim 7",
     "Diminished 7",
     "Dominant 9",
     "Major 9",
     "Minor 9",
     "Dominant 11",
     "Major 11",
     "Minor 11",
     "Dominant 13",
     "Major 13",
     "Minor 13",
     "7 b9",
     "7 #9",
     "7 #11",
     "7 b13",
     "7 b5",
     "7 #5",
     "7 b9 b13",
     "7 #9 #11",
     "Major 7 #11",
     "6/9",
     "Sus4",
     "7 sus4",
     "Triads",
     "7ths",
     "9ths",
     "11ths",
     "13ths",
     "Maj6 dim",
     "Min6 dim",
     "Dom7 dim",
     "7b5 dim",
     "Major",
     "Dorian",
     "Harm minor",
     "Altered",
     "Maj6 dim",
     "Min6 dim",
     "Maj drop 2",
     "Dor drop 2",
     "Dim",
     "Off"
    ]
   ],
   [
    "Inversion",
    0,
    6,
    "#ffbc19",
    null
   ],
   [
    "Voice cap",
    3,
    7,
    "#ffbc19",
    null
   ],
   [
    "Octave",
    -3,
    3,
    "#ff42cc",
    null
   ]
  ]
 ],
 "2": [
  {
   "2": [
    "Sequence",
    "#16ed70",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "4": [
    "Seq Hold",
    "#16ed70",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "5": [
    "Rhythm",
    "#ff42cc",
    null,
    [
     "Straight",
     "Dotted",
     "Tuplet"
    ]
   ],
   "6": [
    "Pattern",
    "#ff42cc",
    null,
    [
     "Up",
     "Down",
     "Up Down",
     "Played",
     "Random",
     "Chord"
    ]
   ],
   "7": [
    "Gate \u2212",
    "#ff42cc",
    null,
    null
   ],
   "8": [
    "Gate +",
    "#ff42cc",
    null,
    null
   ],
   "9": [
    "Division",
    "#00deff",
    "1/1",
    null
   ],
   "10": [
    "Division",
    "#00deff",
    "1/2",
    null
   ],
   "11": [
    "Division",
    "#00deff",
    "1/4",
    null
   ],
   "12": [
    "Division",
    "#00deff",
    "1/8",
    null
   ],
   "13": [
    "Division",
    "#00deff",
    "1/16",
    null
   ],
   "14": [
    "Division",
    "#00deff",
    "1/32",
    null
   ],
   "15": [
    "Division",
    "#00deff",
    "1/64",
    null
   ],
   "16": [
    "Tuplet \u2212",
    "#ffbc19",
    null,
    null
   ],
   "17": [
    "Tuplet +",
    "#ffbc19",
    null,
    null
   ],
   "18": [
    "In time \u2212",
    "#ffbc19",
    null,
    null
   ],
   "19": [
    "In time +",
    "#ffbc19",
    null,
    null
   ],
   "20": [
    "Nest notes \u2212",
    "#ff8025",
    null,
    null
   ],
   "21": [
    "Nest notes +",
    "#ff8025",
    null,
    null
   ],
   "22": [
    "Nest time \u2212",
    "#ff8025",
    null,
    null
   ],
   "23": [
    "Nest time +",
    "#ff8025",
    null,
    null
   ],
   "24": [
    "Meter \u2212",
    "#16ed70",
    null,
    null
   ],
   "25": [
    "Meter +",
    "#16ed70",
    null,
    null
   ],
   "27": [
    "Meter",
    "#16ed70",
    "Host",
    null
   ],
   "28": [
    "Unit",
    "#16ed70",
    null,
    [
     "1",
     "2",
     "4",
     "8",
     "16"
    ]
   ],
   "29": [
    "Interval \u2212",
    "#ff42cc",
    null,
    null
   ],
   "30": [
    "Interval +",
    "#ff42cc",
    null,
    null
   ],
   "31": [
    "Mod down",
    "#ff42cc",
    null,
    null
   ],
   "32": [
    "Mod up",
    "#ff42cc",
    null,
    null
   ],
   "33": [
    "Mod reset",
    "#ff42cc",
    null,
    null
   ],
   "34": [
    "Dynamics",
    "#ff8025",
    null,
    [
     "Off",
     "Slight",
     "Mild",
     "Extreme"
    ]
   ]
  },
  [
   [
    "Tuplet notes",
    1,
    32,
    "#ffbc19",
    null
   ],
   [
    "Tuplet time",
    1,
    32,
    "#ffbc19",
    null
   ],
   [
    "Nested notes",
    1,
    32,
    "#ff8025",
    null
   ],
   [
    "Nested time",
    1,
    32,
    "#ff8025",
    null
   ],
   [
    "Meter top",
    0,
    32,
    "#16ed70",
    null
   ],
   [
    "Meter unit",
    0,
    4,
    "#16ed70",
    [
     "1",
     "2",
     "4",
     "8",
     "16"
    ]
   ]
  ]
 ],
 "4": [
  {
   "3": [
    "Sync",
    "#00deff",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "4": [
    "Quantize",
    "#00deff",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "5": [
    "Reverse",
    "#ff42cc",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "6": [
    "Speed",
    "#ff42cc",
    null,
    [
     "Half",
     "Normal",
     "Double"
    ]
   ],
   "8": [
    "Export MIDI",
    "#ffbc19",
    null,
    [
     "Stop first",
     "Ready"
    ]
   ],
   "9": [
    "Rec",
    "#ff3546",
    "",
    null
   ],
   "10": [
    "Play",
    "#16ed70",
    "",
    null
   ],
   "11": [
    "Dub",
    "#ff8025",
    "",
    null
   ],
   "12": [
    "Stop",
    "#ff3546",
    "",
    null
   ],
   "13": [
    "Undo",
    "#00deff",
    "",
    null
   ],
   "14": [
    "Redo",
    "#00deff",
    "",
    null
   ],
   "15": [
    "Clear",
    "#ff3546",
    "",
    null
   ],
   "18": [
    "Bars",
    "#00deff",
    "Manual",
    null
   ],
   "19": [
    "Bars",
    "#00deff",
    "1",
    null
   ],
   "20": [
    "Bars",
    "#00deff",
    "2",
    null
   ],
   "21": [
    "Bars",
    "#00deff",
    "4",
    null
   ],
   "22": [
    "Bars",
    "#00deff",
    "8",
    null
   ],
   "23": [
    "Bars",
    "#00deff",
    "16",
    null
   ],
   "24": [
    "Bars",
    "#00deff",
    "32",
    null
   ],
   "25": [
    "Bars",
    "#00deff",
    "64",
    null
   ],
   "27": [
    "Grid",
    "#ffbc19",
    "1/4",
    null
   ],
   "28": [
    "Grid",
    "#ffbc19",
    "1/8",
    null
   ],
   "29": [
    "Grid",
    "#ffbc19",
    "1/16",
    null
   ],
   "30": [
    "Grid",
    "#ffbc19",
    "1/32",
    null
   ],
   "31": [
    "Grid",
    "#ffbc19",
    "1/4 T",
    null
   ],
   "32": [
    "Grid",
    "#ffbc19",
    "1/8 T",
    null
   ],
   "33": [
    "Grid",
    "#ffbc19",
    "1/16 T",
    null
   ],
   "34": [
    "Dynamics",
    "#ff8025",
    null,
    [
     "Off",
     "Slight",
     "Mild",
     "Extreme"
    ]
   ]
  },
  [
   [
    "Bars",
    0,
    64,
    "#00deff",
    null
   ],
   [
    "Meter top",
    1,
    15,
    "#00deff",
    null
   ],
   [
    "Unit",
    0,
    1,
    "#00deff",
    [
     "Quarter",
     "Eighth"
    ]
   ],
   [
    "Grid",
    0,
    6,
    "#ffbc19",
    [
     "1/4",
     "1/8",
     "1/16",
     "1/32",
     "1/4 T",
     "1/8 T",
     "1/16 T"
    ]
   ],
   [
    "Strength %",
    0,
    100,
    "#ffbc19",
    null
   ],
   [
    "Loop level",
    0,
    100,
    "#16ed70",
    null
   ]
  ]
 ],
 "5": [
  {
   "3": [
    "Legacy",
    "#00deff",
    "",
    null
   ],
   "4": [
    "Ranges",
    "#00deff",
    "",
    null
   ],
   "5": [
    "Custom",
    "#00deff",
    "",
    null
   ],
   "6": [
    "Tuning",
    "#ffbc19",
    "tuneon",
    [
     "Off",
     "On"
    ]
   ],
   "7": [
    "CC",
    "#bca2ff",
    "Rules",
    null
   ],
   "8": [
    "Input filter",
    "#ff8025",
    null,
    null
   ],
   "9": [
    "Input note \u2212",
    "#00deff",
    null,
    null
   ],
   "10": [
    "Input note +",
    "#00deff",
    null,
    null
   ],
   "11": [
    "Transpose \u2212",
    "#ffbc19",
    null,
    null
   ],
   "12": [
    "Transpose +",
    "#ffbc19",
    null,
    null
   ],
   "13": [
    "Offset \u2212",
    "#ffbc19",
    null,
    null
   ],
   "14": [
    "Offset +",
    "#ffbc19",
    null,
    null
   ],
   "15": [
    "Cents \u2212",
    "#ffbc19",
    null,
    null
   ],
   "16": [
    "Cents +",
    "#ffbc19",
    null,
    null
   ],
   "17": [
    "Dynamics",
    "#ff8025",
    null,
    [
     "Off",
     "Slight",
     "Mild",
     "Extreme"
    ]
   ],
   "18": [
    "Send to",
    "#16ed70",
    "Ch 1",
    null
   ],
   "19": [
    "Send to",
    "#16ed70",
    "Ch 2",
    null
   ],
   "20": [
    "Send to",
    "#16ed70",
    "Ch 3",
    null
   ],
   "21": [
    "Send to",
    "#16ed70",
    "Ch 4",
    null
   ],
   "22": [
    "Send to",
    "#16ed70",
    "Ch 5",
    null
   ],
   "23": [
    "Send to",
    "#16ed70",
    "Ch 6",
    null
   ],
   "24": [
    "Send to",
    "#16ed70",
    "Ch 7",
    null
   ],
   "25": [
    "Send to",
    "#16ed70",
    "Ch 8",
    null
   ],
   "27": [
    "Send to",
    "#16ed70",
    "Ch 9",
    null
   ],
   "28": [
    "Send to",
    "#16ed70",
    "Ch 10",
    null
   ],
   "29": [
    "Send to",
    "#16ed70",
    "Ch 11",
    null
   ],
   "30": [
    "Send to",
    "#16ed70",
    "Ch 12",
    null
   ],
   "31": [
    "Send to",
    "#16ed70",
    "Ch 13",
    null
   ],
   "32": [
    "Send to",
    "#16ed70",
    "Ch 14",
    null
   ],
   "33": [
    "Send to",
    "#16ed70",
    "Ch 15",
    null
   ],
   "34": [
    "Send to",
    "#16ed70",
    "Ch 16",
    null
   ]
  },
  [
   [
    "Channel",
    0,
    15,
    "#00deff",
    [
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16"
    ]
   ],
   [
    "Input note",
    0,
    127,
    "#00deff",
    null
   ],
   [
    "Transpose",
    -48,
    48,
    "#ffbc19",
    null
   ],
   [
    "Note offset",
    -48,
    48,
    "#ffbc19",
    null
   ],
   [
    "Cents",
    -100,
    100,
    "#ffbc19",
    null
   ],
   [
    "Input filter",
    0,
    16,
    "#ff8025",
    null
   ]
  ]
 ],
 "7": [
  {
   "3": [
    "Note",
    "#bca2ff",
    "Map",
    null
   ],
   "4": [
    "Transform",
    "#16ed70",
    null,
    [
     "Off",
     "On"
    ]
   ],
   "5": [
    "Curve",
    "#ffbc19",
    null,
    [
     "Linear",
     "Square",
     "Root"
    ]
   ],
   "6": [
    "Channel",
    "#00deff",
    null,
    null
   ],
   "7": [
    "Filter \u2212",
    "#ff8025",
    null,
    null
   ],
   "8": [
    "Filter +",
    "#ff8025",
    null,
    null
   ],
   "9": [
    "Rule",
    "#ff42cc",
    "1",
    null
   ],
   "10": [
    "Rule",
    "#ff42cc",
    "2",
    null
   ],
   "11": [
    "Rule",
    "#ff42cc",
    "3",
    null
   ],
   "18": [
    "Type \u2212",
    "#ff42cc",
    null,
    null
   ],
   "19": [
    "Type +",
    "#ff42cc",
    null,
    null
   ],
   "20": [
    "Target \u2212",
    "#ff42cc",
    null,
    null
   ],
   "21": [
    "Target +",
    "#ff42cc",
    null,
    null
   ],
   "22": [
    "Min \u2212",
    "#ffbc19",
    null,
    null
   ],
   "23": [
    "Min +",
    "#ffbc19",
    null,
    null
   ],
   "24": [
    "Max \u2212",
    "#ffbc19",
    null,
    null
   ],
   "25": [
    "Max +",
    "#ffbc19",
    null,
    null
   ],
   "12": [
    "Source",
    "#ff3546",
    "Off",
    null
   ]
  },
  [
   [
    "Source",
    0,
    128,
    "#ff42cc",
    [
     "Off",
     "0",
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16",
     "17",
     "18",
     "19",
     "20",
     "21",
     "22",
     "23",
     "24",
     "25",
     "26",
     "27",
     "28",
     "29",
     "30",
     "31",
     "32",
     "33",
     "34",
     "35",
     "36",
     "37",
     "38",
     "39",
     "40",
     "41",
     "42",
     "43",
     "44",
     "45",
     "46",
     "47",
     "48",
     "49",
     "50",
     "51",
     "52",
     "53",
     "54",
     "55",
     "56",
     "57",
     "58",
     "59",
     "60",
     "61",
     "62",
     "63",
     "64",
     "65",
     "66",
     "67",
     "68",
     "69",
     "70",
     "71",
     "72",
     "73",
     "74",
     "75",
     "76",
     "77",
     "78",
     "79",
     "80",
     "81",
     "82",
     "83",
     "84",
     "85",
     "86",
     "87",
     "88",
     "89",
     "90",
     "91",
     "92",
     "93",
     "94",
     "95",
     "96",
     "97",
     "98",
     "99",
     "100",
     "101",
     "102",
     "103",
     "104",
     "105",
     "106",
     "107",
     "108",
     "109",
     "110",
     "111",
     "112",
     "113",
     "114",
     "115",
     "116",
     "117",
     "118",
     "119",
     "120",
     "121",
     "122",
     "123",
     "124",
     "125",
     "126",
     "127"
    ]
   ],
   [
    "Type",
    0,
    2,
    "#ff42cc",
    [
     "CC",
     "Pressure",
     "Bend"
    ]
   ],
   [
    "Target",
    0,
    127,
    "#ff42cc",
    null
   ],
   [
    "Min",
    0,
    127,
    "#ffbc19",
    null
   ],
   [
    "Max",
    0,
    127,
    "#ffbc19",
    null
   ],
   [
    "Channel",
    0,
    15,
    "#00deff",
    [
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16"
    ]
   ]
  ]
 ],
 "6": [
  {
   "9": [
    "Clean",
    "#00deff",
    "Start",
    null
   ],
   "10": [
    "Orchestral",
    "#00deff",
    "Harmony",
    null
   ],
   "11": [
    "Rhythmic",
    "#00deff",
    "Motion",
    null
   ],
   "12": [
    "Ambient",
    "#00deff",
    "Landscape",
    null
   ],
   "13": [
    "Samples",
    "#00deff",
    "Chaos",
    null
   ],
   "14": [
    "Full",
    "#00deff",
    "Ensemble",
    null
   ],
   "15": [
    "Apply",
    "#ff8025",
    "Preset",
    null
   ],
   "16": [
    "Cancel",
    "#ff3546",
    "Preset",
    null
   ],
   "17": [
    "Dynamics",
    "#ff8025",
    null,
    [
     "Off",
     "Slight",
     "Mild",
     "Extreme"
    ]
   ],
   "18": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "19": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "20": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "21": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "22": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "23": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "24": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "25": [
    "Scene",
    "#16ed70",
    null,
    null
   ],
   "27": [
    "Channel \u2212",
    "#ffbc19",
    null,
    null
   ],
   "28": [
    "Channel +",
    "#ffbc19",
    null,
    null
   ],
   "29": [
    "Program \u2212",
    "#ffbc19",
    null,
    null
   ],
   "30": [
    "Program +",
    "#ffbc19",
    null,
    null
   ],
   "31": [
    "CC No. \u2212",
    "#ff42cc",
    null,
    [
     "Off",
     "0",
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16",
     "17",
     "18",
     "19",
     "20",
     "21",
     "22",
     "23",
     "24",
     "25",
     "26",
     "27",
     "28",
     "29",
     "30",
     "31",
     "32",
     "33",
     "34",
     "35",
     "36",
     "37",
     "38",
     "39",
     "40",
     "41",
     "42",
     "43",
     "44",
     "45",
     "46",
     "47",
     "48",
     "49",
     "50",
     "51",
     "52",
     "53",
     "54",
     "55",
     "56",
     "57",
     "58",
     "59",
     "60",
     "61",
     "62",
     "63",
     "64",
     "65",
     "66",
     "67",
     "68",
     "69",
     "70",
     "71",
     "72",
     "73",
     "74",
     "75",
     "76",
     "77",
     "78",
     "79",
     "80",
     "81",
     "82",
     "83",
     "84",
     "85",
     "86",
     "87",
     "88",
     "89",
     "90",
     "91",
     "92",
     "93",
     "94",
     "95",
     "96",
     "97",
     "98",
     "99",
     "100",
     "101",
     "102",
     "103",
     "104",
     "105",
     "106",
     "107",
     "108",
     "109",
     "110",
     "111",
     "112",
     "113",
     "114",
     "115",
     "116",
     "117",
     "118",
     "119",
     "120",
     "121",
     "122",
     "123",
     "124",
     "125",
     "126",
     "127"
    ]
   ],
   "32": [
    "CC No. +",
    "#ff42cc",
    null,
    [
     "Off",
     "0",
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16",
     "17",
     "18",
     "19",
     "20",
     "21",
     "22",
     "23",
     "24",
     "25",
     "26",
     "27",
     "28",
     "29",
     "30",
     "31",
     "32",
     "33",
     "34",
     "35",
     "36",
     "37",
     "38",
     "39",
     "40",
     "41",
     "42",
     "43",
     "44",
     "45",
     "46",
     "47",
     "48",
     "49",
     "50",
     "51",
     "52",
     "53",
     "54",
     "55",
     "56",
     "57",
     "58",
     "59",
     "60",
     "61",
     "62",
     "63",
     "64",
     "65",
     "66",
     "67",
     "68",
     "69",
     "70",
     "71",
     "72",
     "73",
     "74",
     "75",
     "76",
     "77",
     "78",
     "79",
     "80",
     "81",
     "82",
     "83",
     "84",
     "85",
     "86",
     "87",
     "88",
     "89",
     "90",
     "91",
     "92",
     "93",
     "94",
     "95",
     "96",
     "97",
     "98",
     "99",
     "100",
     "101",
     "102",
     "103",
     "104",
     "105",
     "106",
     "107",
     "108",
     "109",
     "110",
     "111",
     "112",
     "113",
     "114",
     "115",
     "116",
     "117",
     "118",
     "119",
     "120",
     "121",
     "122",
     "123",
     "124",
     "125",
     "126",
     "127"
    ]
   ],
   "33": [
    "CC value \u2212",
    "#ff42cc",
    null,
    null
   ],
   "34": [
    "CC value +",
    "#ff42cc",
    null,
    null
   ]
  },
  [
   [
    "Scene bank",
    0,
    15,
    "#16ed70",
    [
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16"
    ]
   ],
   [
    "Scene",
    0,
    127,
    "#16ed70",
    [
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16",
     "17",
     "18",
     "19",
     "20",
     "21",
     "22",
     "23",
     "24",
     "25",
     "26",
     "27",
     "28",
     "29",
     "30",
     "31",
     "32",
     "33",
     "34",
     "35",
     "36",
     "37",
     "38",
     "39",
     "40",
     "41",
     "42",
     "43",
     "44",
     "45",
     "46",
     "47",
     "48",
     "49",
     "50",
     "51",
     "52",
     "53",
     "54",
     "55",
     "56",
     "57",
     "58",
     "59",
     "60",
     "61",
     "62",
     "63",
     "64",
     "65",
     "66",
     "67",
     "68",
     "69",
     "70",
     "71",
     "72",
     "73",
     "74",
     "75",
     "76",
     "77",
     "78",
     "79",
     "80",
     "81",
     "82",
     "83",
     "84",
     "85",
     "86",
     "87",
     "88",
     "89",
     "90",
     "91",
     "92",
     "93",
     "94",
     "95",
     "96",
     "97",
     "98",
     "99",
     "100",
     "101",
     "102",
     "103",
     "104",
     "105",
     "106",
     "107",
     "108",
     "109",
     "110",
     "111",
     "112",
     "113",
     "114",
     "115",
     "116",
     "117",
     "118",
     "119",
     "120",
     "121",
     "122",
     "123",
     "124",
     "125",
     "126",
     "127",
     "128"
    ]
   ],
   [
    "Channel",
    0,
    16,
    "#ffbc19",
    null
   ],
   [
    "Program",
    0,
    127,
    "#ffbc19",
    null
   ],
   [
    "CC No.",
    0,
    128,
    "#ff42cc",
    [
     "Off",
     "0",
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14",
     "15",
     "16",
     "17",
     "18",
     "19",
     "20",
     "21",
     "22",
     "23",
     "24",
     "25",
     "26",
     "27",
     "28",
     "29",
     "30",
     "31",
     "32",
     "33",
     "34",
     "35",
     "36",
     "37",
     "38",
     "39",
     "40",
     "41",
     "42",
     "43",
     "44",
     "45",
     "46",
     "47",
     "48",
     "49",
     "50",
     "51",
     "52",
     "53",
     "54",
     "55",
     "56",
     "57",
     "58",
     "59",
     "60",
     "61",
     "62",
     "63",
     "64",
     "65",
     "66",
     "67",
     "68",
     "69",
     "70",
     "71",
     "72",
     "73",
     "74",
     "75",
     "76",
     "77",
     "78",
     "79",
     "80",
     "81",
     "82",
     "83",
     "84",
     "85",
     "86",
     "87",
     "88",
     "89",
     "90",
     "91",
     "92",
     "93",
     "94",
     "95",
     "96",
     "97",
     "98",
     "99",
     "100",
     "101",
     "102",
     "103",
     "104",
     "105",
     "106",
     "107",
     "108",
     "109",
     "110",
     "111",
     "112",
     "113",
     "114",
     "115",
     "116",
     "117",
     "118",
     "119",
     "120",
     "121",
     "122",
     "123",
     "124",
     "125",
     "126",
     "127"
    ]
   ],
   [
    "CC value",
    0,
    127,
    "#ff42cc",
    null
   ]
  ]
 ]
};

const editView=()=>state.length>=340 && (state[252]===state[1] || state[252]===7 && state[1]===5) && editLinks[state[1]] ? state[252] : 0;
function editButton(slot){
 const spec=editPages[editView()][0][slot];
 if(!spec)return button('');
 const [title,accent,caption,choices]=spec;
 const v=state[294+slot];
 const detail=caption??choices?.[v]??String(v);
 const binary=choices?.length===2 && choices[0]==='Off' && choices[1]==='On';
 const mapped=editView()===5 && (slot===6 || title==='Send to');
 if(binary||mapped)return {...button(slot===6&&mapped?'Tuning':mapped?title+' '+detail:title,setting(50+slot),binary?!!v:!!state[254+slot],accent),binary:true};
 return {...button(title+(detail?'\n'+detail:''),setting(50+slot),!!state[254+slot],accent),encoderMirror:true};
}
const matrixBars=()=>state[1]===8 && state[254]===18 && !fixedEditor();
const noteStrip=()=>[255,256,257].includes(state.length) && [2,4,5,8,9].includes(state[1]) && state[254]%10===state[1];
const liveScore=()=>!noteStrip() && [1,2].includes(state[1]) && state[248]===state[1];
const barDial=()=>!mixer() && state[1]===7;
const scoreControls=()=>!mixer() && !fixedEditor() && !editView() && (noteStrip() || liveScore());
const makerColors=['#53caff','#ffad68','#72e5b2','#d1a2ff','#ff829d','#ffdc68'];
function makerTitle(raw) {
  const name=raw.trim().replace(/\s+/g,' ');
  const special={'4->32ch':'Reason\nRack','Steinberg Media Technologies':'Steinberg\nMedia Tech','GoranGrooves':'Goran\nGrooves','Spectrasonics':'Spectra\nsonics','Other / Unknown':'Other /\nUnknown'};
  if(Object.hasOwn(special,name)) return special[name];
  if(name.length<=9 && !name.includes(' ')) return name;
  const letters=Array.from(name),spots=[];
  for(let i=1;i<letters.length;i++){
    if(/\s/.test(letters[i]) || /[a-z][A-Z]/.test(letters[i-1]+letters[i]))spots.push(i);
  }
  const mid=letters.length/2;
  const n=spots.sort((a,b)=>Math.abs(a-mid)-Math.abs(b-mid))[0]??Math.ceil(mid);
  return letters.slice(0,n).join('').trim()+'\n'+letters.slice(n).join('').trim();
}
function makerImage(title,accent){
  const key='maker:'+accent+title;
  if(keyImages.has(key))return keyImages.get(key);
  const lines=title.split('\n');
  const width=s=>Array.from(s).reduce((w,c)=>w+(/[MW@]/.test(c)?.98:/[ilI .'/]/.test(c)?.34:/[A-Z]/.test(c)?.76:/[a-z0-9]/.test(c)?.61:1),0);
  const toggle=['#19ed70','#ff3348','#43efaf','#ff304b'].includes(accent) && ['ON','OFF'].includes(lines.at(-1));
  const status=toggle?lines.pop():'';
  const size=Math.min(toggle?25:29,Math.floor(121/Math.max(1,...lines.map(width))));
  const escape=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144">
  <rect width="144" height="144" fill="#090d16"/>
  <rect x="4" y="4" width="136" height="136" rx="17" fill="${accent}" fill-opacity="${toggle?.52:.29}" stroke="${accent}" stroke-width="3"/>
  <rect x="42" y="13" width="60" height="5" rx="2.5" fill="${accent}"/>
  <g text-anchor="middle" fill="white" font-family="Arial,sans-serif" font-size="${size}" font-weight="700">
  ${lines.map((line,i)=>`<text x="72" y="${(toggle?53:72)+size*.34+(i-(lines.length-1)*.5)*(size+7)}">${escape(line)}</text>`).join('')}
  ${toggle?'<rect x="26" y="91" width="92" height="37" rx="9" fill="#080e14"/><text x="72" y="119" font-size="27" fill="'+accent+'">'+status+'</text>':''}
  </g></svg>`;
  if(keyImages.size>=300)keyImages.clear();
  const image='data:image/svg+xml,'+encodeURIComponent(svg);
  keyImages.set(key,image);return image;
}

// The same physical map drives both the Stream Deck and the REAPER snapshot.
let harmonyMenu=false, moreFor='', railCache=new Map();
const light=()=>({...button('•',undefined,false,'#bf9bff',true),pilot:true});
const harmonyNames=['Thirds','Quartal','Fifths','Octaves','Major\nTriad','Minor\nTriad','Random\nDiatonic','Random\nChromatic','Minor\nSixth','Major\nSixth','Flat\nNinth','Major\nNinth','Minor\nThird','Major\nThird','Tritone','Minor\nSeventh','Major\nSeventh','Jazz Shell\nDominant','Jazz Shell\nMajor','Jazz Shell\nMinor','Jazz\nAltered','Jazz Upper\nStructure','Whole\nTone','Diminished','Chromatic\nClusters','12-Tone\nRow','Open 5ths\n& 9ths','Suspended','Pentatonic'];
const musicalDial=(index)=>[
 pageKnobs[1][0],['Harmony',9,0,28,pageKnobs[1][1][4]],['Routing',12,0,1,['Same','Spread','Same','Spread']],pageKnobs[1][3],
 ['Key',10,0,11,editPages[1][0][3][3]],['Scale',11,0,10,editPages[1][0][4][3]]
][index];
function musicalKeys(out,chords,more,nav,id){
 const key=(title,cmd,lit,color)=>({...button(title,cmd,lit,color),rail:true});
 const extra=(i,a)=>out[i]=more?a:light();
 if(chords){
  for(const i of [10,12,13,16,18,19,20,21,22])out[i]=editButton(i);
  out[11]=key('Routing\n'+['Same','Spread','Fixed','Fixed +'][value(12)],setting(57),false,'#ffb84a');
  out[15]=nav('Chords Off\nHarmony',[1,1,0]);
  for(const [i,j] of [[0,5],[1,6],[2,17],[3,25],[4,31],[5,32]])extra(i,editButton(j));
 }else if(harmonyMenu){
  const places=Array.from({length:33},(_,i)=>i).filter(i=>i%9!==8);
  harmonyNames.forEach((name,n)=>out[places[n]]={maker:true,...key(name,['style',n],value(9)===n,value(9)===n?'#16ed70':['#389cff','#ffb445','#dc81ff','#31d3cf'][n%4])});
  // Selected voice count includes the played note. Cluster has no fixed count.
  const count=value(8);
  out[32]=key(count===6?'Cluster\nVariable':count+' '+(count===1?'Note':'Notes')+'\nSelected',undefined,true,'#ff1738');
  out[33]=nav('← Back',['styles',false]);
 }else{
  for(let i=1;i<=6;i++){
   const active=value(8)===i;
   out[18+i]=key(i===6?'Cluster':i===1?'1 Voice':i+' Voices',[5,8,i],active,active?'#16ed70':'#ff384e');
  }
  out[11]={maker:true,...nav('Harmony\n'+harmonyNames[value(9)].replace('\n',' '),['styles',true])};
  out[12]=key('Direction\n'+(value(15)?'Below':'Above'),[5,15,1-value(15)],false,'#32bbff');
  out[13]=key('Routing\n'+(value(12)%2?'Spread':'Same'),[5,12,1-value(12)%2],false,'#ffb84a');
  for(const i of [1,15,18])extra(i,baseKey({slot:i,nativePage:1}));
  extra(0,{...toggle('Hold',6),rail:true,color:'#38e7ab'});
 }
 out[35]=nav(more?'Fewer\nControls':'More\nControls',['more',id],more);
}
const harmonyPage=()=>liveScore()?3:harmonyMenu?2:1;
// Explicitly distinguish switches from navigation, momentary actions and mode pickers.
function switchFace(a){
 if(!a.cmd||a.disabled||a.tabTile||a.pilot)return a;
 const [op,n]=a.cmd;
 let name=a.title,on=!!a.lit;
 if(a.binary){} 
 else if(op===23 && n>=1 && n<=22)name=name.replace('\n',' ');
 else if(op===16 && [6,10,12,28,31].includes(n%64))name=name.replace(/^Muted/,'Mute');
 else if(op===22 && n===2 && !name.includes('Mixed')){name='FX';on=!on;}
 else if(op===48 && (n===880||n===881))name=name.startsWith('Repeated')?'Repeated\nPitch':'Note Group\n'+value(1);
 else if(op===48 && n===898 && !name.includes('Pick'))name='Solo';
 else if(op===25)name=a.title;
 else if([3,6,10,14,33,39,46,48,5].includes(op) && /\n(on|off)$/i.test(name))name=name.replace(/\n(on|off)$/i,'');
 else return a;
 return {...a,binary:true,maker:true,lit:on,color:on?'#43efaf':'#ff304b',title:name+'\n'+isOn(on)};
}
function rail(nativePage) {
 const v=state[1], sp=v===9?(nativePage??samplePage):1, edit=editView();
 const id=[v,sp,recordPage,edit,Number(fixedEditor()),Number(liveScore()),state[109]].join('/');
 const cache=id+'/'+tabsExpanded+'/'+moreFor+'/'+harmonyMenu;
 if(railCache.has(cache))return railCache.get(cache);
 const expanded=tabsExpanded, more=moreFor===id;
 const nav=(title,cmd,lit=false)=>({...button(title,cmd,lit,navigationColor,!cmd),rail:true});
 const out=Array.from({length:36},()=>button(''));
 const fixed=fixedEditor(), samples=v===9, record=v===3;
 const pages=v===1?1:samples?3:record||v===8||editLinks[v]?2:1;
 const pos=samples?sp:record?recordPage:fixed||edit?2:1;
 const pager=dest=>samples?['samplePage',dest]:record?['recordPage',dest]:setting(v===8?40:44);
 out[8]=nav('Tabs\n'+(expanded?'Close ▴':'▾'),['tabs'],expanded);
 out[17]=nav('ENC MODE\n'+(fixed?'Fixed':mixer()?'Mixer':record?'Deck Arms':layerDials()?'Layers':v===8?'Decks':'Page'),fixed?undefined:setting(0),mixer());
 out[26]=nav('Manual',[40,v]);
 if(expanded){
   [...tabOrder,0].forEach((tab,i)=>{
    const slot=i<8?i:i+1;
    const a={...tabButton(tab,sp),tabTile:true,pageNumber:tab===v&&pages>1?pos:0};
    if(tab===1){a.lit=v===1&&!edit;a.pageNumber=a.lit?harmonyPage():0;}
    if(v===6 && tab===6)a.holdCmd=[47,state[9]*8,state[162]];
    if(record && tab===8)a.holdCmd=[3];
    out[slot]=a;
   });
   out[11]={...button('Single Note\nChords',[1,1,10],v===1&&edit===1,'#ff8c42'),tabTile:true};
   out[33]=nav('← Back',['tabs']);out[34]=nav('Next →');
   out[35]=nav('More\nControls');
   if(v===0)out[22]=button('Panic',[5,5,1],false,'#ff3546');
   if(samples)out[25]=sampleButtons(17,sp);
 }else if(v===1 && (!liveScore()||edit)){
   musicalKeys(out,edit===1,more,nav,id);
 }else{
   const free=[0,1,2,3,4,5,6,7,9,10,11,12,13,14,15,16,18,19,20,21,22,23,24,25,27,28,29,30,31,32];
   // Matrix keeps both eight-channel rows intact until the pager is revealed.
   if(pages===1||v===8)free.push(33,34);
   const extras=[],displaced=[];
   const hidden=v===0?[10,11,27,31]:v===8&&!fixed?[8,6,7,10,11,12,13,14,15,16]:record?[8]:samples?[8,26,...(sp===1?[33]:[])]:[];
   const put=(i,a)=>{out[i]=a;free.splice(free.indexOf(i),1)};
   for(let i=0;i<35;i++){
    if((i===26&&!samples)||(i===0&&!fixed)|| (samples&&i===25) || (record&&i===15))continue;
    let a=baseKey({slot:i,nativePage:sp});
    if(record&&pos===2&&i>=18&&i%9<8)a=i<24?{...recordTargetButton(16+i-18),remote:true}:button('');
    if(!a.title || (v===1 && (i===2 || i===4)))continue;
    if(a.title.startsWith('Note View') && !fixed)a={...a,remote:true};
    if(v===1 && liveScore() && i===6)a={...a,remote:true};
    if(v===0&&i===31)a.title='Reconnect\nMIDI Gtr 3';
    if(v===0&&i===22)a.color='#ff304b';
    if(samples&&i===17)a.color='#ff304b';
    a={...a,source:i};
    if(hidden.includes(i))extras.push(a);
    else if(free.includes(i))put(i,a);
    else displaced.push(a);
   }
   // Keep displaced channel pairs adjacent. Stop has priority over setup actions.
   displaced.sort((a,b)=>Number(b.source===17)-Number(a.source===17));
   for(const a of displaced){
    if(free.length)put(free[0],a);else extras.push(a);
   }
   // On full pages a pilot marks the setup group. Reveal every displaced key together.
   if(extras.length && !free.length){
    const i=[7,6,5,4,3,2,1,16].find(k=>out[k].title && ![19,29,37,39].includes(out[k].cmd?.[0]));
    if(i!==undefined){extras.unshift(out[i]);out[i]=button('');free.push(i);}
   }
   for(const a of extras){
    if(free.length)put(free.includes(a.source)?a.source:free[0],more?{...a,extra:true}:light());
    else if(more){
     const i=[7,6,5,4,3,2,1,0,16,15,14,13,12,11,10,9].find(k=>!out[k].extra && ![19,29,37,39].includes(out[k].cmd?.[0]) && out[k].title!=='Panic');
     if(i!==undefined)out[i]={...a,extra:true};
    }
   }
   // Use the spare setup indicator on the sampler home page. Leave More unchanged.
   if(samples && sp===1 && !more){
    const pilot=out.findIndex((a,i)=>i<8 && a.title==='•');
    if(pilot>=0)out[pilot]={...sampleButtons(26,sp),source:26};
   }
   // Collapse only after placement so Range Routing and the other controls stay put.
   if(v===0&&!more){
    for(let i=0;i<35;i++)if(i!==13 && out[i].title)out[i]=light();
   }
   if(v===8&&!fixed&&!more){
    const holding=!!(state[250]>>>16);
    for(let i=0;i<17;i++)if(i!==8 && out[i].title && !(noteStrip() && out[i].title.startsWith("Note View")))out[i]=light();
    const choosing=!!(state[251]&32),soloing=!!(value(24)||state[187]);
    out[12]={...button(choosing?'Solo\nPick one':soloing?'Solo\nOn':'Solo',setting(98),choosing||soloing,choosing||soloing?soloColor:'#8294aa'),rail:true};
    out[13]={...button('Release\nAll',setting(99),holding,holding?'#ffaf24':'#8294aa'),rail:true};
    out[0]={...matrixButton(17),source:17,rail:true};
    const repeat=!!value(2),group=!repeat&&!state[220],count=value(1);
    out[1]={...button('Repeated\nPitch',setting(repeat?81:80),repeat,repeat?'#43efaf':'#ff304b'),rail:true};
    out[2]={...button('Note Group\n'+count,setting(81),group,group?'#43efaf':'#8294aa'),rail:true};
    out[3]={...button('Notes −',setting(82),false,'#51adff'),rail:true};
    out[4]={...button('Notes +',setting(83),false,'#51adff'),rail:true};
   }
   out[35]=nav(more?'Fewer\nControls':'More\nControls',['more',id],more);
   if(more && pages>1){
    const count=pages>1?'\n'+pos+' of '+pages:'';
    out[33]=nav('← Back'+count,pos>1?pager(pos-1):['tabs']);
    out[34]=nav('Next →'+count,pos<pages?pager(pos+1):undefined);
   }
 }
 if(!expanded && v===1 && liveScore() && !edit)out[2]=nav(state[218]===0?'Measures':'Note View',setting(98));
 if(!expanded&&!more)for(const i of [8,17,26])out[i]=light();
 if(!expanded && !more && pages>1 && v!==8)for(const i of [33,34])out[i]=light();
 for(let i=0;i<out.length;i++)out[i]=switchFace(out[i]);
 railCache.set(cache,out);return out;
}
function describe(control){
 if(panel[0]||state[0]!==1)return baseKey(control);
 return rail(state[1]===9?samplePage:1)[control.slot];
}

function baseKey({slot, nativePage}) {
  if(panel[0]){
    const row=panel[9+slot];
    if(!row)return button('',undefined,false,'#000000',true);
    const signal=panel[52]?.[slot];
    if(panel[0]==='Sampler' && slot<6)return {...button(row.slice(1).replace('\t','\n'),row[0]==='0'?undefined:[53,slot,0],row[0]==='2',row[0]==='2'?'#46ddff':'#224caa',row[0]==='0'),maker:true};
    if (signal==='R' || signal==='G') {
      const on=signal==='G';
      return {...button(row.slice(1).replaceAll('\t','\n'),row[0]==='0'?undefined:[53,slot,0],on,on?'#19ed70':'#ff3348',row[0]==='0'),maker:true};
    }
    if(panel[0]==='Instruments' && (slot===34||slot===31) && /^(AU|VST3|VST2|CLAP|LV2|DX)( |$)/.test(row.slice(1))){
      const title=row.slice(1),format=title.split(' ')[0];
      const color=({VST3:'#399bff',AU:'#ffad26',VST2:'#c699ff',CLAP:'#45dfb5',LV2:'#ff7eb6',DX:'#bdda5b'})[format]||'#49e7c0';
      return {...button(title,row[0]==='0'?undefined:[53,slot,0],true,color,row[0]==='0'),maker:true};
    }
    if(['Manufacturers','Instruments'].includes(panel[0]) && slot>=3 && slot<=29 && signal!=='1'){
      const color=makerColors[(slot%9+Math.floor(slot/9)*2)%makerColors.length];
      const label=panel[0]==='Instruments' ? row.slice(1).replace(/\t(?:AU|VST3|VST2|CLAP|LV2|DX)$/,'').replace(/^SWAM\s+/,'').replace('\t','\n') : makerTitle(row.slice(1));
      return {...button(label,row[0]==='0'?undefined:[53,slot,0],false,color,row[0]==='0'),maker:true};
    }
    return button(row.slice(1).replace('\t','\n'),row[0]==='0'?undefined:[53,slot,0],row[0]==='2',panel[52]?.[slot]==='1'?'#bca2ff':'#49e7c0',row[0]==='0');
  }
  if(!tabsExpanded && !editView() && state[1]===2 && slot===2)return button('SEQ\nRHYTHM',[52,3,0],false,'#49e7c0');

  const page = nativePage ?? samplePage;
  const recording = page === 1 && state[1] === 3;
  const sampler = !recording && (page > 1 || state[1] === 9);
  if (slot === 26 && sampler) return sampleButtons(slot, page);
  if (slot === 26) {
    const online = state[0] === 1;
    return button('Manual', online ? [40, state[1]] : undefined,
      false, online ? navigationColor : '#999999', !online);
  }
  if (slot === 35) {
    const view = sampler ? 'Samples' : state[1] === 4 ? 'Loop' : tabs[state[1]];
    const title = tabsExpanded ? 'TABS\n▴' : (view ?? 'TABS') + '\n▾';
    const accent = tabsExpanded ? navigationColor : tabAccent(sampler ? 9 : state[1]);
    return button(title, ['tabs'], tabsExpanded, accent);
  }
  if (tabsExpanded && slot < tabOrder.length) {
    const tab = slot === 0 && state[1] === 0 ? 0 : tabOrder[slot];
    const action = {...tabButton(tab, page), tabTile:true};
    if (state[206] === 578 && state[1] === 6 && tab === 6) {
      return {...action, title: 'Scenes\nHold: Name 1', holdCmd: [47,state[9]*8,state[162]]};
    }
    return recording && tab===8 ? {...action,title:'Matrix\nHold: Solo',holdCmd:[3]} : action;
  }
  if (state[0]!==1) return button('');
  if (state[1]===8 && slot===(fixedEditor()?4:5))
    return button('Note View\n'+(matrixBars() || fixedEditor() && noteStrip()?'Return':noteStrip()?'Measures':'Show'),setting(47),noteStrip(),navigationColor);
  if(matrixBars() && slot===9)return button('Measures\n'+state[255],setting(48),false,'#00deff');
  if (fixedEditor()) return fixedButton(slot);
  if (slot===0) return button('ENC MODE\n'+(mixer()?'Mixer':state[1]===3?'Deck Arms':layerDials()?'MATRIX LAYERS':state[1]===8?'Decks':'Page'),setting(0),mixer(),navigationColor);
  if(!editView() && state[1]===2 && slot===7)
    return button('Note View\n'+(noteStrip()?'Measures':liveScore()?'Return':'Show'),setting(46),noteStrip()||liveScore(),navigationColor);
  if(!editView() && ([4,5].includes(state[1]) && slot===7 || state[1]===9 && slot===(page===1?5:6)))
    return button('Note View\n'+(noteStrip()?(state[254]>10?'Return':'Measures'):'Show'),setting(46),noteStrip(),navigationColor);
  if(state[1]===9 && page===2 && slot===5)return sampleButtons(5,1);
  const link=state[1]===5 && state[214]?[2,'CC','Rules']:editLinks[state[1]];
  if(!sampler && link && slot===link[0])
    return button(editView()?'Return\n'+tabs[state[1]]:link.slice(1).join('\n'),setting(44),false,navigationColor);
  if(!sampler && editView() && !(slot===1 && [1,2].includes(state[1])))return editButton(slot);
  if(!sampler && [1,2].includes(state[1]) && slot===1)
    return button('Live Score\n'+(liveScore()?'Return':'Show'),setting(36),liveScore(),navigationColor);
  if ((state[1]===7 || liveScore()) && !sampler) {
    if(state[1]===2 && liveScore() && slot===2)return button('');
    if(state[1]===1 && slot>=10 && slot<=15)return button('');
    if(slot===5 && state[1]===1 && state.length>=250) return button('Solo\n'+(state[249]?'On':'Off'),setting(43),!!state[249],soloColor);
    if(slot===6) return button('ALL',setting(10),state[216]===0,state[1]===1 && state[216]!==0?'#909090':'#43efaf');
    if(liveScore() && (slot===3 || (slot===2 || slot===5) && state[1]===1)) return button('');
    if (slot>=18 && slot%9<8) {
      const ch=slot-17-Number(slot>=27);
      return {...button(matrixNames[ch-1] || recordNames[ch-1] || 'Ch '+ch,setting(10+ch),state[216]===ch,parts[ch-1]),
              matrixLabel:{channel:ch,status:state[216]===ch?'Selected':''}};
    }
    const keys=[null,['Score',isOn(state[215]),30],['Measures',String(state[217])+' Deck / '+state[218]+' GUI',31],
      ['Source',state[219]?'Items':'Capture',33],['Key',keyNames[state[221]+7],34],['Rhythm',['Auto','Straight','Swing'][state[222]],35]];
    const key=keys[slot];
    return key ? button(key[0]+'\n'+key[1],setting(key[2]),slot===1 && !!state[215],functionColors[7][slot]) : button('');
  }
  if (recording) {
    if (slot === 9) return button(`Global Solo\n${isOn(value(24) || state[187])}`, [3], !!(value(24) || state[187]), soloColor);

    return recordButton(slot);
  }
  if (sampler) {
    if (slot === 15) return button(`Global Solo\n${isOn(value(24) || state[187])}`, [3], !!(value(24) || state[187]), soloColor);
    if (slot === 16) {
      return page===2 ? button('Record',[1,3],false,recordColor) : {...sampleButtons(0,page),holdCmd:[1,3]};
    }
    if (page > 1 && slot === 8) return captureStatus();
    return sampleButtons(slot, page);
  }
  if (state[1] === 6 && slot >= 9 && slot <= 16) {
    const index = state[9]*8+slot-9;
    return button('Name\n'+(sceneNames[slot-9]?.trim() || 'Scene '+(index+1)),
      state[206] === 578 ? [47,index,state[162]] : undefined, false, navigationColor, state[206] !== 578);
  }
  const soloSlot = state[1] === 6 ? (tabsExpanded ? 17 : 8) : 18;
  if (slot === soloSlot && state[1] !== 0 && state[1] !== 8) {
    return button(`Global Solo\n${isOn(value(24) || state[187])}`, [3], !!(value(24) || state[187]));
  }
  const general = state[0] === 1 && state[1] === 0;
  if (slot === 4 && state[1] === 8) {
    return tabButton(0, page);
  }
  if(general && slot===12)return button('Mix\nSetup',[52,4,0],false,'#49e7c0');
  if(general && slot===10)return button('Capture\nPatch',[52,1,0],false,'#49e7c0');
  if(general && slot===11)return button('MIDI\nController',[52,2,0],false,'#49e7c0');
  const recordSlot = general ? 11 : state[1] === 6 ? 1 : 10;
  const samplesSlot = general ? 10 : state[1] === 6 ? 2 : 11;
  if (!tabsExpanded && state[1] !== 8 && slot === recordSlot) return button('Record', [1, 3], false, recordColor);
  if (!tabsExpanded && state[1] !== 8 && slot === samplesSlot && state.length >= 109) {
    return button(samplesTitle, [1, 9], false, sampleColor);
  }
  if (state[0] !== 1) return button('');
  if (state[1] === 8) {
    return matrixButton(slot);
  }
  if (state[1]===5 && slot===21) return button('CC Transf.\n'+isOn(state[8]),[10,1-state[8]],!!state[8],'#fab0a6');
  if (state[1]===5 && slot===22) return button('Edit\n'+(state[214]?'CC':'Mapping'),setting(1),!!state[214],navigationColor);
  if (!tabsExpanded && general && slot === 15) {
    return button('Tap\nTempo', [32,8,state[162]], false, '#70beee');
  }
  const actions = pageButtons(state[1]);
  // On other pages, move actions displaced by Global Solo to the last key in row two.
  const slots = pageSlots[state[1]];
  const actionSlot = soloSlot === 18 && slot === 17 && slots?.includes(18) ? 18 : slot;
  return actions[slots?.indexOf(actionSlot)] || button('');
}

// The GUI uses the same function-group accents for the matching physical slots.
const ink = {
  blue: '#368aff',
  lilac: '#bca2ff',
  pink: '#ff42cc',
  teal: '#00edbc',
  gold: '#ffbc19',
  orange: '#ff8025',
  green: '#16ed70',
  red: '#ff3546',
  stop: '#ff7026',
  yellow: '#fff332',
  cyan: '#00deff',
  ice: '#d1deed',
  lime: '#acef20',
  rose: '#ff4881',
  sky: '#39c9ff',
  crimson: '#eb1230',
};
const functionColors = {
  0: {
    15: ink.cyan,
    22: ink.stop,
    31: ink.green,
  },
  1: {
    12: ink.teal, 13: ink.teal,
    14: ink.gold, 25: ink.gold,
    15: ink.blue, 19: ink.blue, 20: ink.blue, 21: ink.blue, 22: ink.blue, 23: ink.blue,
    16: ink.pink, 24: ink.pink, 31: ink.pink, 32: ink.pink,
    17: ink.green,
    18: ink.yellow,
    27: ink.orange, 28: ink.orange,
    29: ink.cyan, 30: ink.cyan,
    33: ink.lime, 34: ink.lime,
  },
  2: {
    12: ink.green, 20: ink.green,
    13: ink.blue, 14: ink.blue, 22: ink.blue,
    15: ink.gold,
    16: ink.pink, 21: ink.pink,
    17: ink.orange, 19: ink.orange,
    18: ink.yellow,
    23: ink.lime,
    27: ink.cyan, 28: ink.cyan,
  },
  4: {
    3: ink.teal,
    6: ink.ice,
    17: ink.red,
    18: ink.yellow,
    19: ink.green,
    20: ink.crimson,
    21: ink.stop,
    22: ink.blue,
    23: ink.lime,
    24: ink.pink,
    28: ink.sky,
    29: ink.gold,
  },
  5: {
    17: ink.green,
    18: ink.yellow,
    19: ink.blue,
    20: ink.gold,
    21: ink.pink,
  },
  6: {
    8: ink.yellow,
    18: ink.gold, 19: ink.gold, 20: ink.gold, 21: ink.gold, 22: ink.gold, 23: ink.gold, 24: ink.gold, 25: ink.gold,
    27: ink.blue, 28: ink.blue, 29: ink.blue, 30: ink.blue, 31: ink.blue, 32: ink.blue, 33: ink.blue, 34: ink.blue,
  },
  7: {
    1: ink.green,
    2: ink.blue,
    3: ink.gold,
    4: ink.pink,
    5: ink.cyan,
  },
  8: {
    1: ink.blue,
    15: ink.pink,
  },
  9: {
    9: deckPlayColor, 10: deckPlayColor, 11: deckPlayColor, 12: deckPlayColor, 13: deckPlayColor, 14: deckPlayColor,
    15: ink.yellow,
    17: ink.stop,
    18: ink.blue, 19: ink.blue, 20: ink.blue, 21: ink.blue, 22: ink.blue, 23: ink.blue,
    27: ink.gold, 28: ink.gold, 29: ink.gold, 30: ink.gold, 31: ink.gold, 32: ink.gold,
  },
};
const samplerColors = {
  main: {
    1: ink.cyan,
    2: ink.gold,
    3: ink.pink, 34: ink.pink,
    4: ink.lime,
    5: ink.orange,
    6: ink.blue,
    7: ink.yellow,
    16: ink.sky,
    33: ink.teal,
  },
  mixer: {
    7: ink.pink,
    8: ink.red,
    33: ink.cyan, 34: ink.cyan,
  },
  pan: {
    1: ink.teal, 2: ink.teal, 3: ink.teal, 4: ink.teal, 5: ink.teal, 16: ink.teal,
  },
};

function functionColor(slot, nativePage) {
  if (tabsExpanded && slot < tabOrder.length) return undefined;
  const page = (nativePage ?? samplePage) > 1 ? 9 : state[1];
  if (page === 9) {
    const samplerPage = nativePage ?? samplePage;
    return (samplerPage === 1 ? samplerColors.main[slot] :
      (samplerPage === 3 ? samplerColors.pan[slot] : undefined) ?? samplerColors.mixer[slot])
      ?? functionColors[9][slot];
  }
  return functionColors[page]?.[slot];
}

// Navigation tiles open a view, picker, or editor. Channel and performance
// controls retain their own colors, including recording transport.
function opensDestination(action) {
  const [op,arg]=action.cmd ?? [];
  return [1,40,41,43,45,47,52,'tabs','samplePage','sampleBank'].includes(op)
    || (op===48 && ([0,44,46].includes(arg%100) || [136,236,303,501,840,847].includes(arg)))
    || (op===16 && [34,35].includes(arg%64));
}
let deckPulse=0, deckPulseUntil=0;
function keyColor(slot, action, nativePage) {
  if (!panel[0] && state[1]===9 && action.cmd?.[0]===15)
    return deckPulse===action.cmd[1] && Date.now()<deckPulseUntil ? '#f0ffff' : action.lit ? '#46ddff' : '#224caa';
  if(panel[0] || action.binary || action.rail || action.pilot)return action.color;
  slot=action.source??slot;
  if(action.title==='Panic'||action.title==='MASTER\nSTOP')return '#ff304b';
  const [op,arg]=action.cmd ?? [];
  if (op===3 || op===25 || op===39 || op===48 && arg===143 || op===16 && arg%64===31) return soloColor;
  if (op===16 && arg%64===28) return muteColor;
  if (action.tabTile) return action.color;
  if (opensDestination(action)) return navigationColor;
  if (action.channelAccent || action.encoderMirror) return action.color;
  const color=actionColor(slot,action,nativePage);
  return color===navigationColor ? controlColor : color;
}
function actionColor(slot, action, nativePage) {
  if (!action.title) return '#000000';
  if (action.cmd?.[0]===48) return action.color;
  const grouped = functionColor(slot,nativePage);
  if (grouped) return grouped;
  if (action.color) return action.color;
  if (slot === 9) return soloColor;
  if (slot === 10) return recordColor;
  if ((slot === 11 && state.length>=109) || state[1] === 9 || action.cmd?.[0]>=19) return sampleColor;
  const [op, param] = action.cmd ?? [];
  if (op === 3 || (op === 5 && param === 24 && action.lit)) return soloColor;
  if (op === 5 && param === 5) return stopColor;
  if (op === 4) {
    return [recordColor, '#79eba8', tabColors[3], stopColor, '#8bd8ff', '#77ded6', '#ffbf76'][param-1];
  }
  if (op === 11) return '#8bd8ff';
  if (op === 12) return '#ffbf76';
  if (state[1] === 1 && op === 5 && [9,12,13].includes(param)) return tabColors[6];
  if (state[1] === 1 && op === 5 && [38,39,62,63,64].includes(param)) return tabColors[4];
  if (state[1] === 2 && [6,7,8].includes(op)) return '#77ded6';
  if (state[1] === 2 && op === 5 && param === 25) return '#ffbf76';
  if (state[1] === 2 && op === 5 && [28,29].includes(param)) return '#ffbf76';
  if (state[1] === 2 && op === 5 && param === 34) return tabColors[3];
  if (state[1] === 2 && op === 5 && param === 35) return '#ff9f98';
  if (state[1] === 4 && [5,14].includes(op)) return param === 49 ? '#77ded6' : '#ffbf76';
  if (state[1] === 5 && op === 9) return ['#d5e3ff','#ffbf76','#f8a2ce'][param];
  if (state[1] === 7 && op === 10) return '#77ded6';
  return tabColors[state[1]] ?? tabColors[0];
}

function matrixKeyText(title, {channel, status}) {
  const escape = value => value.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
  const words = title.match(/\S{1,12}/gu) ?? [];
  const lines = [];
  for (const word of words) {
    const last = lines.at(-1);
    if (last && last.length + word.length + 1 <= 12) lines[lines.length - 1] += ' ' + word;
    else lines.push(word);
  }
  if (lines.length > 3) lines[2] = lines[2].slice(0, 10) + '…';
  const shown = lines.slice(0,3);
  const size = Math.min(24, Math.floor(175 / Math.max(1,...shown.map(line=>line.length))));
  return `<g font-family="Arial, sans-serif">
    <text x="125" y="22" fill="#ffffff" font-size="13" text-anchor="end">${channel}</text>
    ${shown.map((line,i)=>`<text x="72" y="${72+(i-(shown.length-1)/2)*23}" fill="#ffffff" font-size="${size}" font-weight="700" text-anchor="middle" dominant-baseline="middle">${escape(line)}</text>`).join('')}
    <text x="72" y="116" font-size="13" text-anchor="middle" fill="${status==='Solo'?soloColor:'#ffffff'}">${status}</text>
  </g>`;
}

// The high bit of a key badge distinguishes page totals from channel IDs.
function pageTotal(action) {
  const [op,arg]=action.cmd??[];
  if(action.matrixLabel || action.tabTile || !action.title)return 0;
  if(op==='samplePage' || op===1 && arg===9)return 3;
  if(op==='sampleBank')return sampleBankNames.length;
  if(op===48 && arg===246)return 2;
  if(op===48 && arg===847 && !fixedEditor())return 2;
  if(op===48 && (arg%100===0 || arg===501))return 2;
  return 0;
}
function destinationHint(action) {
  return action.cmd?.[0] !== 'tabs' && opensDestination(action) ? Math.max(1,pageTotal(action)) : 0;
}
function keyImage(color, appearance, title, matrixLabel, tabTile=false,hint=0,channelAccent=false,pageNumber=0) {
  if (panel[0] && !title)return 'data:image/svg+xml;base64,'+Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144"><rect width="144" height="144" fill="black"/></svg>').toString('base64');
  if(title==='•')return 'data:image/svg+xml;base64,'+Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144"><rect width="144" height="144" fill="#080a11"/><circle cx="72" cy="72" r="15" fill="#261b40"/><circle cx="72" cy="72" r="7" fill="#c3a7ff"/></svg>').toString('base64');
  const wrapped=title.startsWith('Type\n') && typeLines[title.slice(5)];
  const samplesLabel = title === samplesTitle;
  const cacheKey = `${pageNumber}|${hint}|${tabTile}|${channelAccent}|${color}|${appearance}:${matrixLabel ? JSON.stringify([title,matrixLabel]) : samplesLabel ? "samples" : wrapped ? title : title === mixerTitle ? "encoder-mixer" : ""}`;
  if (!keyImages.has(cacheKey)) {
    if (keyImages.size >= 300) keyImages.clear();
    const active = appearance === 'active';
    const toggle = appearance === 'toggle';
    const disabled = appearance === 'disabled' && !channelAccent;
    const edge = appearance === 'blank' ? '#303b4c' : disabled ? '#8a939f' : color;
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144">
      <rect width="144" height="144" fill="#090c12"/>
      <rect x="5" y="5" width="134" height="134" rx="16" fill="${edge}" fill-opacity="${disabled ? 0.17 : tabTile ? (active ? 0.45 : 0.31) : active ? 0.36 : toggle ? 0.26 : 0.24}"/>
      <rect x="5" y="5" width="134" height="134" rx="16" fill="none" stroke="${edge}" stroke-opacity="${disabled ? 0.42 : active || toggle ? 1 : 0.90}" stroke-width="${active ? 5 : 2}"/>
      <path d="M24 13H120" stroke="${edge}" stroke-opacity="${disabled ? 0.28 : active ? 0.87 : 0.5}" stroke-width="2" stroke-linecap="round"/>
      <rect x="24" y="124" width="96" height="${active ? 9 : 6}" rx="2" fill="${channelAccent ? color : edge}" opacity="${disabled && !channelAccent ? 0.30 : 1}"/>
      ${active ? '<path d="M28 14H116" stroke="white" stroke-width="5" stroke-linecap="round"/>' : ""}
      ${title === mixerTitle && !matrixLabel ? `<g fill="#ffffff" font-family="Arial, sans-serif" font-weight="700" text-anchor="middle">
        <text x="72" y="53" font-size="22">ENC MODE</text>
        <text x="72" y="101" font-size="35">Mixer</text>
      </g>` : ""}
      ${samplesLabel ? `<g fill="#ffffff" font-family="Arial, sans-serif" font-size="26" font-weight="700" text-anchor="middle">
        <text x="72" y="63">Samples</text>
        <text x="72" y="94">from Hell</text>
      </g>` : ""}
      ${matrixLabel?.hit ? '<rect x="5" y="5" width="134" height="134" rx="16" fill="#ffcf1f" fill-opacity=".26" stroke="#ffde30" stroke-width="5"/><rect x="18" y="124" width="108" height="10" fill="#ffde30"/>' : ""}
      ${tabTile && active ? `<g id="tab-page"><rect x="7" y="107" rx="14" width="${pageNumber===1?51:28}" height="28" fill="#090c13"/>${pageNumber===1?'<path d="M33 121H50M43 114L50 121L43 128" stroke="white" stroke-width="3" fill="none"/>':''}<text x="21" y="129" fill="white" font-family="Arial,sans-serif" font-size="22" font-weight="bold" text-anchor="middle">${pageNumber>1?pageNumber:'H'}</text></g>` : ''}
      ${tabTile && active ? '<g id="active-tab-led"><circle cx="126" cy="123" r="9" fill="#100308"/><circle cx="126" cy="123" r="6.3" fill="#ff0918"/><circle cx="124" cy="121" r="1.8" fill="#ffb0a8"/></g>' : ""}
      ${matrixLabel?.last ? '<circle cx="18" cy="18" r="7" fill="#ffde30"/>' : ""}
      ${wrapped ? `<g text-anchor="middle" font-family="Arial" font-weight="bold" fill="#ffffff"><text x="72" y="39" font-size="18">Type</text><text x="72" y="74" font-size="22">${wrapped[0]}</text><text x="72" y="103" font-size="22">${wrapped[1]}</text></g>` : ''}
      ${matrixLabel?.status === 'Solo' ? `<rect x="5" y="5" width="134" height="134" rx="16" fill="none" stroke="${soloColor}" stroke-width="4"/>` : ""}
      ${matrixLabel ? matrixKeyText(title, matrixLabel) : ""}
      ${hint ? '<path d="M123 24l4 4-4 4" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>' : ''}
      ${hint>1 ? `<text x="117" y="32" fill="white" font-family="Arial,sans-serif" font-size="12" text-anchor="end">${hint} views</text>` : ''}
    </svg>`;
    keyImages.set(cacheKey, `data:image/svg+xml,${encodeURIComponent(svg)}`);
  }
  return keyImages.get(cacheKey);
}

const keyNames=['Cb','Gb','Db','Ab','Eb','Bb','F','C','G','D','A','E','B','F#','C#'];
function samplerStrip(line){
  const [a,b,c,d,...peaks]=line.split(',').map(Number);
  return (slot,_,info)=>{
    const x0=200*slot;
    let draw='';
    for(let i=slot*64;i<(slot+1)*64;i++){
      const x=i/384,h=Math.max(1,(peaks[i]||0)*.31);
      const color=x<a||x>b?'#394956':x<c||x>d?'#ffa938':'#40e0ff';
      draw+='<rect x="'+(x*1200-x0)+'" y="'+(32-h)+'" width="2.8" height="'+(2*h)+'" fill="'+color+'"/>';
    }
    const marker=x=>Math.min(1198,1200*x)-x0;
    for(const x of [a,b])draw+='<rect x="'+marker(x)+'" y="0" width="2" height="64" fill="white"/>';
    for(const [start,end] of [[a,c],[b,d]])if(start!==end)draw+='<line x1="'+marker(start)+'" y1="62" x2="'+marker(end)+'" y2="2" stroke="#ffbf4a" stroke-width="2"/>';
    const label=(info.title+' '+info.label).replace(/[<>&]/g,'');
    const svg='<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100"><rect width="200" height="100" fill="#101925"/>'+draw+'<text x="100" y="89" font-size="19" font-weight="bold" font-family="Arial" fill="white" text-anchor="middle">'+label+'</text></svg>';
    return 'data:image/svg+xml;base64,'+Buffer.from(svg).toString('base64');
  };
}

function dialDisplay(slot, nativePage) {
  const blank={title:'',label:'',percent:0,accent:'#000000',parameter:0};
  if(panel[0]){
    const text=panel[45+slot];
    if(!text)return blank;
    const [title,label,position]=text.slice(1).split('\t');
    return {title,label,percent:panel[0]==='Sampler'?100*(Number(position)||0):0,accent:'#49e7c0',parameter:0};
  }
  if(layerDials() && !noteStrip()){
    const [title,label,id,pin]=(panel[52+slot]||'').split('\t');
    return title?{title,label,percent:100*Number(id)/22,accent:Number(pin)?'#49e7c0':'#98a5bc',parameter:0}:blank;
  }
  if(matrixDials()){
    const db=Number(panel[3+slot]??-60),on=Number(panel[1])&(1<<slot),available=Number(panel[2])&(1<<slot);
    return {title:'D'+(slot+1)+(on?' ON':' OFF'),label:available?db.toFixed(1)+' dB':'Missing',percent:(db+60)*100/70,accent:!available?'#98a5bc':on?'#43efaf':'#ff304b',parameter:0};
  }
  if(scoreControls()){
    if(slot>3)return blank;
    const focus=state[216],bars=state[217],key=state[221],feel=state[222];
    return {title:['Measures','Focus','Key','Rhythm'][slot],
      label:[String(bars),focus?'Ch '+focus:'All',keyNames[key+7],['Auto','Straight','Swing'][feel]][slot],
      percent:[(bars-1)/3,focus/16,(key+7)/14,feel/2][slot]*100,
      accent:['#38e9ff','#71eeac','#ff9ad7','#ffbb45'][slot],parameter:0};
  }
  if(barDial()) return slot?blank:{title:'Measure View',label:String(state[217]),percent:(state[217]-1)*100/3,accent:'#38e9ff',parameter:0};
  if (fixedEditor()) {
    if (slot<4 && state.length>=248) {
      const options=[fixedPitches,autoScales,autoIntervals,['Add','Replace']][slot];
      const n=state[242+slot];
      return {title:['Root','Scale','Intervals','Apply Mode'][slot],label:options[n],
        percent:n*100/(options.length-1),accent:state[246] && slot===state[247]?'#fff000':[ink.cyan,ink.pink,ink.yellow,ink.blue][slot],parameter:203+slot};
    }
    if (slot===4) return {title:'Octave',label:state[228]?String(state[228]-2):'All',percent:state[228]*100/11,accent:selectColor,parameter:201};
    if (slot===5) return {title:'Probability',label:state[229]+'%',percent:state[229],accent:'#ffc661',parameter:202};
    return blank;
  }
  const syncOn=[256,257,341].includes(state.length) && state.at(-1)===1;
  if((state[1]===8 || mixer()) && slot===5)return {title:'Sync',label:syncOn?'REAPER':'Free',percent:syncOn?100:0,accent:syncOn?'#00deff':'#ffbc19',parameter:313};
  if (mixer()) {
    if (!params[slot]) return blank;
    const percent=Math.round(value(params[slot]));
    return {title:volumes[slot],label:percent+'%',percent,accent:slot===0?soloColor:'#85c7ff',parameter:params[slot]};
  }
  if(editView()){
    const [title,lo,hi,accent,choices]=editPages[editView()][1][slot];
    const v=state[334+slot];
    return {title,label:choices?.[v]??String(v),percent:(v-lo)*100/(hi-lo),accent,parameter:310+slot};
  }
  if(matrixBars() && slot===0)return {title:'Measures',label:String(state[255]),percent:(state[255]-1)*100/3,accent:'#00deff',parameter:0};

  if(state[1]===8 && slot===3) return {title:'Voices',label:value(8)===6?'Cluster':String(value(8)),percent:(value(8)-1)*20,accent:'#00e781',parameter:8};
  if(state[1]===8 && slot===4) return {title:'Type',label:pageKnobs[1][1][4][value(9)]??String(value(9)),percent:value(9)*100/28,accent:'#00e781',parameter:9};
  if (state[1]===8) return !steps[slot] ? blank :
    {title:'Notes ±'+steps[slot],label:String(value(1)),percent:(value(1)-1)*100/127,accent:'#338aff',parameter:1};
  if (state[1]===3) {
    const arm=state[179+slot];
    return {title:'Deck '+(slot+1),label:arm<0?'Unavailable':arm?'ARMED':'Safe',
            percent:arm>0?100:0,accent:arm>0?'#ff263c':'#60212a',parameter:0};
  }
  if (state[1]===7) return blank;
  const page=state[1];
  const knob=dialFor(page,slot);
  const mixerPage=page===9 ? samplePage : 1;
  const parameter=mixerPage>1 ? (mixerPage===2?7:8) : knob?.[1];
  let title='', label='', percent=0;
  if (mixerPage>1) {
    const deck=slot+1;
    title=(mixerPage===2 ? 'VOL ' : 'PAN ')+deck; label='No deck';
    if (samplerReady() && available(deck)) {
      const db=state[129+deck], pan=deckPan(deck);
      label=mixerPage===2 ? db+' dB' : pan===0 ? 'Center' : (pan<0 ? 'L ' : 'R ')+Math.abs(pan)+'%';
      percent=mixerPage===2 ? (db+60)/60*100 : (pan+100)/2;
    }
  } else if (knob) {
    const [name,id,min,max,format]=knob;
    title=name;
    if (page===9 && !selectedDeck()) label='No deck';
    else if ((page===9 && id<34) || rotaryReady()) {
      const current=page===9 ? sample(id) : pageValue(id);
      const display=id===2 ? Number((2**current).toFixed(3))+'x' : Number(current.toFixed(2))+format;
      label=page===9 ? (sampleBypassed(id) ? 'Off  '+display : 'D'+selectedDeck()+'  '+display) : pageLabel(id,current,min,format);
      percent=((id===12&&page===1?current%2:current)-min)/(max-min)*100;
    } else label='Update helper';
  }
  return {title,label,percent,accent:mixerPage>1 ? tabAccent(9) : [ink.cyan,ink.gold,ink.blue,ink.pink,ink.green,ink.orange][slot],parameter:parameter ?? 0};
}

const cleanField = input => {
  let text='';
  for (const character of String(input ?? '').replace(/[\t\r\n]/g,' ')) {
    if (Buffer.byteLength(text+character)>63) break;
    text+=character;
  }
  return text;
};
let lastGuiSnapshot='', lastGuiSnapshotAt=0, nextGuiSnapshotAt=0;
let lastLayoutStamp,lastLayoutText;
function writeGuiPresentation() {
  if (panel[0] || !request || state[0]!==1 || state[206]!==578) return;
  const now=Date.now(), view=state[1];
  if (now<nextGuiSnapshotAt) return;
  nextGuiSnapshotAt=now+100;
  const expanded=tabsExpanded;
  const previousRecord=recordPage, previousSampler=samplePage, previousBank=sampleBank;
  let payload;
  try {
    // Include the open tab chooser in the same snapshot as the keys.
    recordPage=view===3 ? state[209] : 1;
    samplePage=view===9 ? state[210] : 1;
    sampleBank=view===9 ? state[211] : 0;
    if (![1,2].includes(recordPage) || ![1,2,3].includes(samplePage) || ![0,1,2,3,4].includes(sampleBank)) return;
    const sub=view===1&&!editView()?harmonyPage():view===3 ? recordPage : samplePage;
    const lines=[`MXL1\t${state[109]}\t${view}\t${sub}\t${(expanded?100:0)+(fixedEditor()?40:(editView()===7?2:Number(!!editView()))+sampleBank+Number(mixer())*10+(view===5?state[214]*20:0))}`];
    for (let slot=0;slot<36;slot++) {
      const action=describe({slot,nativePage:samplePage});
      const [title,...details]=action.title.split('\n');
      const detail=action.binary?details.at(-1):action.matrixLabel?.status ?? details.join(' ');
      const flags=(action.source===slot&&!action.remote?0:8)|(action.pilot?16:0)|(action.lit?1:0)|(action.disabled?2:0)|(action.title.endsWith('\nOFF')?4:0);
      const hint=destinationHint(action);
      lines.push([keyColor(slot,action,samplePage).slice(1),flags,hint?128+hint:action.matrixLabel?.channel ?? 0,
                  cleanField(action.binary?[title,...details.slice(0,-1)].join(' '):title),cleanField(detail)].join('\t'));
    }
    for (let slot=0;slot<6;slot++) {
      const dial=dialDisplay(slot,samplePage);
      lines.push([dial.accent.slice(1),0,dial.parameter,cleanField(dial.title),cleanField(dial.label)].join('\t'));
    }
    payload=lines.join('\n');
  } finally {
    tabsExpanded=expanded;
    recordPage=previousRecord;samplePage=previousSampler;sampleBank=previousBank;
  }
  if (payload===lastGuiSnapshot && now-lastGuiSnapshotAt<500) return;
  const file=path.join(path.dirname(request),'gui-xl-layout');
  const temp=file+'.'+process.pid;
  try {
    fs.writeFileSync(temp,`${now}\n${payload}\n`,{mode:0o600});
    fs.renameSync(temp,file);lastGuiSnapshot=payload;lastGuiSnapshotAt=now;if(payload!==lastLayoutText){lastLayoutStamp=now;lastLayoutText=payload;}
  } catch {}
}

const args = Object.fromEntries(process.argv.slice(2).reduce((pairs,arg,i,list)=>{
  if (i%2===0) pairs.push([arg,list[i+1]]);
  return pairs;
},[]));
const xlDevices = new Map();
const nativeSamplerPages = new Map();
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

// A fresh bridge with a Mappa instance identifies the active REAPER session.
let sessionActive = false;
let sessionChangedAt = 0;
function syncProfile() {
  const active = state[0] === 1;
  if (active !== sessionActive) {
    sessionActive = active;
    sessionChangedAt = Date.now();
  }
  if (Date.now() - sessionChangedAt < 250 || ws.readyState !== WebSocket.OPEN) return;
  const visibleDevices = new Set([...contexts.values()].map(control => control.device));
  for (const [device, previous] of xlDevices) {
    if (previous === sessionActive) continue;
    if (sessionActive && !visibleDevices.has(device)) switchProfile(device, {profile:profileName, page:0});
    if (!sessionActive && previous === true && visibleDevices.has(device)) switchProfile(device, {});
    xlDevices.set(device, sessionActive);
  }
}

const ws = new WebSocket(`ws://127.0.0.1:${args['-port']}`);
function send(event,context,payload) {
  if (ws.readyState===WebSocket.OPEN) ws.send(JSON.stringify({event,context,payload}));
}
ws.addEventListener('open',()=>ws.send(JSON.stringify({event:args['-registerEvent'],uuid:args['-pluginUUID']})));
function dispatchMatrixHold(control, hold) {
  hold.sent = true;
  if (control.hold === hold && !fixedEditor() && state[1] === 8 && state[162] === hold.cmd[2]) dispatch(hold.cmd);
}

ws.addEventListener('message',({data})=>handleDeckEvent(JSON.parse(data)));
function handleDeckEvent({event,context,payload,device,action,deviceInfo}) {
  if (event==='deviceDidConnect') registerDevice(device,deviceInfo);
  if (event==='deviceDidDisconnect') {
    xlDevices.delete(device);
    nativeSamplerPages.delete(device);
  }
  if (event==='willAppear') {
    const {coordinates,settings,controller}=payload;
    const dial=controller==='Encoder';
    const nativePage=Number(settings.nativePage) ||
      (action?.startsWith('com.frankmappa.control.deck-') ? 2 : undefined);
    contexts.set(context,{device,dial,nativePage,slot:settings.slot ?? (dial?coordinates.column:coordinates.column+9*coordinates.row)});
    if (!dial && coordinates.row === 3 && coordinates.column === 8 && nativePage) {
      // A profile may reappear late after reconnect. Only a page command changes the model.
      nativeSamplerPages.set(device,nativePage);
    }
    if (dial) {
      send('setFeedbackLayout',context,{layout:'dial-layout.json'});
    }
  }
  if (event==='willDisappear') {
    const control = contexts.get(context);
    if (control?.pressed?.[0]===48) blockedUntil=Date.now()+140;
    if (control?.pressed?.[0] === 29) dispatch([29,0]);
    clearTimeout(control?.hold?.timer);
    contexts.delete(context);
  }
  const control=contexts.get(context);
  if (!control) return;
  if (event==='keyDown' && !control.dial) {
    if (control.hold?.cmd[0] === 38 || control.immediateDown) return;
    const {cmd, holdCmd} = describe(control);
    if (!panel[0] && state[1]===9 && cmd?.[0]===15) {
      deckPulse=cmd[1];deckPulseUntil=Date.now()+210;
    }
    if (cmd?.[0] === 37 && (fixedEditor() || state[1] !== 8 || cmd[2] !== state[162])) return;
    if (cmd?.[0] === 37 || (cmd?.[0] === 32 && cmd[1] === 8)) {
      // Matrix needs the sounding note at press time. Never repeat on release.
      control.immediateDown = true;
      control.pressed = control.hold = undefined;

      dispatch(cmd);
      flush();
      return;
    }
    if (changesBank(cmd)) blockedUntil=Infinity;
    control.pressed = cmd;
    const hold = control.hold = holdCmd && {cmd: holdCmd, started: Date.now(), sent: false};
    if (hold?.cmd[0] === 38) {
      hold.timer = setTimeout(() => {
        if (contexts.get(context) === control && control.hold === hold) dispatchMatrixHold(control, hold);
      }, holdDuration);
    }
    if (cmd?.[0] === 29) dispatch(cmd);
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
    if (control.immediateDown) {
      control.immediateDown = false;
      return;
    }
    const hold = control.hold;
    clearTimeout(hold?.timer);
    const held = hold && Date.now() - hold.started >= holdDuration;
    if (hold?.cmd[0] === 38 && (hold.sent || held)) {
      if (!hold.sent) dispatchMatrixHold(control, hold);
      control.hold = control.pressed = undefined;
      return;
    }
    const cmd = held ? hold.cmd : control.pressed;
    control.hold = control.pressed = undefined;
    if (cmd?.[0] === 29) { dispatch([29,0]); return; }
    if (cmd?.[0]===19) return;
    if (cmd?.[0]==='samplePage') {
      pendingSubview=[9,1,cmd[1],sampleBank];pendingSubviewUntil=Date.now()+750;
      tabsExpanded = false;
      if (control.nativePage) {
        samplePage=cmd[1];
        switchProfile(control.device,{profile:profileName,page:cmd[1]-1});
      } else {
        samplePage=cmd[1];
      }
      dispatch([44,10+samplePage,state[162]]);
      for (const visible of contexts.values()) if (visible.dial) visible.last=undefined;
      for (let i=queue.length-1;i>=0;i--) if (queue[i][0]===17 || queue[i][0]===21) queue.splice(i,1);
    }
    else if(cmd?.[0]==='styles'){harmonyMenu=cmd[1];moreFor='';}
    else if(cmd?.[0]==='style'){harmonyMenu=false;moreFor='';dispatch([5,9,cmd[1]]);}
    else if (cmd?.[0]==='tabs') {tabsExpanded=!tabsExpanded;moreFor='';}
    else if (cmd?.[0]==='more') moreFor=moreFor===cmd[1]?'':cmd[1];
    else if (cmd?.[0]==='recordPage') {
      pendingSubview=[3,cmd[1],1,0];pendingSubviewUntil=Date.now()+750;
      recordPage = cmd[1];
      dispatch([44,recordPage,state[162]]);
      tabsExpanded = false;
    }
    else if (cmd?.[0]==='sampleBank') {
      sampleBank=(sampleBank+1)%sampleKnobs.length;
      pendingSubview=[9,1,samplePage,sampleBank];pendingSubviewUntil=Date.now()+750;
      dispatch([44,20+sampleBank,state[162]]);
      for (let i=queue.length-1;i>=0;i--) if (queue[i][0]===17) queue.splice(i,1);
    }
    else {
      if (cmd?.[0]===1) {
        harmonyMenu=false;moreFor='';
        // A tap on the current tab also applies its navigation default.
        if (state[1] === cmd[1]) tabsExpanded = false;
        recordPage=1;
        pendingPage=cmd[1];
        if ((control.nativePage ?? samplePage) > 1) {
          samplePage=1;
          if (control.nativePage) switchProfile(control.device, {profile:profileName, page:0});
        }
      }
      if (cmd?.[0]===15) pendingDeck=cmd[1];
      if (cmd?.[0]===1 || cmd?.[0]===15) settleUntil=Date.now()+1000;
      dispatch(cmd);
    }
  }
  const mixerPage=state[1]===9 ? samplePage : 1;
  if (control.dial && (Date.now()<blockedUntil || pendingPage!==undefined || pendingSubview ||
      state[0]!==1 || mixerPage!==(state[1]===9?state[210]:1) || queue.some(blocksTurns))) return;
  if(control.dial && (panel[0] || matrixDials())){
    if(event==='dialDown' || event==='dialRotate' && payload.ticks){
      const ticks=event==='dialDown'?0:Math.max(-100,Math.min(100,payload.ticks));
      dispatch(panel[0]?[53,36+control.slot,ticks]:[layerDials()?55:54,control.slot+1,ticks]);
    }
    return;
  }
  if(control.dial && scoreControls()){
    if(event==='dialRotate' && control.slot<4 && payload.ticks){
      const op=90+2*control.slot+Number(payload.ticks>0);
      for(let n=0;n<Math.min(16,Math.abs(payload.ticks));n++)dispatch(setting(op));
    }
    return;
  }
  if(control.dial && barDial()){
    if(event==='dialRotate' && control.slot===0 && payload.ticks){
      const d=Math.max(-3,Math.min(3,payload.ticks));
      dispatch(setting(d<0?40+d:39+d));
    }
    return;
  }
  if(control.dial && editView() && !mixer()){
    if(event==='dialRotate' && payload.ticks)dispatch([49,21+control.slot,Math.max(-100,Math.min(100,payload.ticks))]);
    return;
  }
  if (control.dial && fixedEditor()) {
    if (control.slot<4 && state.length>=248) {
      if (event==='dialRotate') dispatch([49,control.slot+7,Math.max(-100,Math.min(100,payload.ticks))]);
      if (event==='dialDown') dispatch(setting(43+control.slot));
    }
    if (event==='dialRotate' && control.slot>=4 && control.slot<=5) dispatch([49,control.slot+1,Math.max(-100,Math.min(100,payload.ticks))]);
    return;
  }
  if(control.dial && (state[1]===8 || mixer()) && control.slot===5){
    if(event==='dialDown')dispatch([49,13,0]);
    if(event==='dialRotate' && payload.ticks)dispatch([49,13,Math.sign(payload.ticks)]);
    return;
  }
  if (control.dial && mixer()) {
    if (event==='dialRotate' && params[control.slot]) dispatch([2,state[1]*10+control.slot+1,Math.max(-100,Math.min(100,payload.ticks))]);
    return;
  }
  if (event==='dialDown' && control.dial && state[1]===3 && recordTargetButton(16+control.slot).cmd)
    dispatch([50,17+control.slot,state[162]]);
  if (event==='dialDown' && control.dial && mixerPage===3 && available(control.slot+1)) {
    dispatch([16,(control.slot+1)*64+40]);
  }
  if (event==='dialDown' && control.dial && state[1]===9 && mixerPage===1 &&
      pendingPage===undefined && pendingDeck===undefined) {
    const deck=selectedDeck();
    const parameter=dialFor(9,control.slot)?.[1];
    if (deck && (parameter===6 || parameter===12)) dispatch([16,deck*64+parameter]);
  }
  if (event==='dialRotate' && control.dial && !(state[1]===3 && mixerPage===1) && pendingPage===undefined && (pendingDeck===undefined || mixerPage>1)) {
    const ticks=Math.max(-100,Math.min(100,payload.ticks));
    if (mixerPage>1) {
      const deck=control.slot+1;
      if (samplerReady() && available(deck)) dispatch([21,deck*64+(mixerPage===2 ? 7 : 8),ticks]);
    } else if (state[1]===9) {
      const deck=selectedDeck();
      const knob=dialFor(9,control.slot);
      if (deck && knob && (knob[1]<34 || rotaryReady())) dispatch([17,deck*64+knob[1],ticks]);
    } else if (state[1]===8 && (control.slot===3 || control.slot===4)) {
      dispatch([49,control.slot+8,ticks]);
    } else if (state[1]===8 && steps[control.slot]) {
      dispatch([49,control.slot+1,ticks]);
    } else if (rotaryReady()) {
      const knob=dialFor(state[1],control.slot);
      if(knob && state[1]===1 && [10,11].includes(knob[1])){
        const n=(knob[1]===10?85:87)+Number(ticks>0);
        for(let i=0;i<Math.min(12,Math.abs(ticks));i++)dispatch(setting(n));
      }else if (knob) dispatch([18,state[1]*256+knob[1],ticks]);
    }
  }
}
function readGuiTabs() {
  if (!request) return;
  const file=path.join(path.dirname(request),'gui-tabs579');
  try {
    if (!fs.existsSync(file)) return;
    const [slot,stamp,expanded]=fs.readFileSync(file,'utf8').trim().split(/\s+/).map(Number);
    fs.unlinkSync(file);
    if(expanded===2 && slot===8 && state[0]===1 && Math.abs(Date.now()-stamp)<1600){tabsExpanded=true;moreFor='';return;}
    if (panel[0] || state[0]!==1 || Math.abs(Date.now()-stamp)>1600 || expanded!==Number(tabsExpanded)) return;
    if (!Number.isInteger(slot)||slot<0||slot>35||(stamp<lastLayoutStamp||stamp>lastGuiSnapshotAt)) return;
    const context=Symbol();
    contexts.set(context,{slot,dial:false,nativePage:state[1]===9?samplePage:undefined,device:xlDevices.keys().next().value});
    try {
      handleDeckEvent({event:'keyDown',context});
      handleDeckEvent({event:'keyUp',context});
    } finally { contexts.delete(context); }
  } catch {}
}
ws.addEventListener('close',()=>process.exit());
setInterval(()=>{
  state=readState();railCache.clear();
  const mode=[layerDials(),state[109],state[1],state[213],state[214],state[210],state[211],fixedEditor(),editView(),noteStrip(),matrixBars()].join('/');
  if (mode!==previousMode) {
    harmonyMenu=false;
    moreFor='';
    previousMode=mode; blockedUntil=Date.now()+140;
    for(let i=queue.length-1;i>=0;i--) if ([2,17,18,21,49,50,54,55].includes(queue[i][0])) queue.splice(i,1);
  }
  syncProfile();
  if (Date.now()>=settleUntil && (pendingPage!==undefined || pendingDeck!==undefined)) queue.length=0;
  if (state[1]===pendingPage || Date.now()>=settleUntil) pendingPage=undefined;
  if (selectedDeck()===pendingDeck || Date.now()>=settleUntil) pendingDeck=undefined;
  if (displayPage!==state[1]) {
    tabsExpanded = state[1] === undefined;
    if (displayPage===9 && state[1]!==9) {
      const devices = new Set([...contexts.values()].filter(control=>control.nativePage>1).map(control=>control.device));
      for (const device of devices) switchProfile(device, {profile:profileName, page:0});
    }
    recordPage=1;
    displayPage=state[1]; samplePage=1; sampleBank=0;
  }
  if (state[206] === 578 && (state[1] === 3 || state[1] === 9)) {
    const view=state[1];
    const actual=[view,view===3 ? state[209] : 1,view===9 ? state[210] : 1,view===9 ? state[211] : 0];
    if (pendingSubview && (actual.every((value,i)=>value===pendingSubview[i]) || Date.now()>=pendingSubviewUntil || pendingSubview[0]!==view)) pendingSubview=undefined;
    if (!pendingSubview && view === 3 && [1,2].includes(actual[1])) recordPage=actual[1];
    if (!pendingSubview && view === 9 && [1,2,3].includes(actual[2]) && actual[2]!==samplePage) {
      samplePage=actual[2];
      const devices=new Set([...contexts.values()].map(control=>control.device));
      for (const device of devices) switchProfile(device,{profile:profileName,page:samplePage-1});
    }
    if (!pendingSubview && view === 9 && Number.isInteger(actual[3]) && actual[3]>=0 && actual[3]<sampleKnobs.length) sampleBank=actual[3];
  }
  flush();
  if (panel[0]) {tabsExpanded=false;moreFor='';}
  readGuiTabs();
  writeGuiPresentation();
  if(request && state[0]===1){
    const report=JSON.stringify([state[1],samplePage,panel[0],contexts.size,Array.from(nativeSamplerPages.values()),state[1]===9?dialDisplay(0,samplePage).title:""]);
    if(report!==syncProfile.lastReport){
      try {fs.writeFileSync(path.join(path.dirname(request),'sampler-display.status'),report,{mode:0o600});syncProfile.lastReport=report;}catch{}
    }
  }
  const showScore=noteStrip() || state[1]===2 && liveScore() || ((state[1]===7 && state[215]) || liveScore()) && !mixer();
  const staff=panel[0]==="Sampler" && panel[53] ? samplerStrip(panel[53]) : !panel[0] && showScore ? scoreFrame(path.join(path.dirname(request),'notation'),state[223],barDial()?state[217]:0) : undefined;
  for (const [context,control] of contexts) {
    if (control.dial) {
      const typeDial=!staff && !mixer() && !fixedEditor() && [1,8].includes(state[1]) ? dialDisplay(control.slot,control.nativePage) : undefined;
      const typeOnly=typeDial?.parameter===9;
      if (!!(staff || typeOnly)!==!!control.score) {
        control.score=!!(staff || typeOnly);control.last=undefined;
        send('setFeedbackLayout',context,{layout:control.score?'score-layout.json':'dial-layout.json'});
      }
      if(typeOnly){
        const {label,accent,percent}=typeDial;
        const key='type:'+typeDial.title+label+accent;
        if(control.last!==key){
          const lines=typeLines[label]??[label];
          const text=lines.map((v,i)=>`<text x="100" y="${lines.length===1?60:46+i*24}" font-size="22">${v}</text>`).join('');
          const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100"><rect width="200" height="100" fill="#101925"/><g text-anchor="middle" font-family="Arial" font-weight="bold" fill="#fff"><text x="100" y="20" fill="${accent}" font-size="17">${typeDial.title}</text>${text}</g><rect x="16" y="81" width="168" height="9" stroke="${accent}" fill="none"/><rect x="16" y="81" width="${1.68*percent}" height="9" fill="${accent}"/></svg>`;
          send('setFeedback',context,{staff:'data:image/svg+xml;base64,'+Buffer.from(svg).toString('base64')});
          control.last=key;
        }
        continue;
      }
      if (staff) {
        const info=panel[0]==="Sampler" || scoreControls() || noteStrip() ? dialDisplay(control.slot,1) : undefined;
        if(info?.parameter===9) info.lines=typeLines[info.label];
        const image=staff(control.slot,state[224],info);
        if (control.last!==image) send('setFeedback',context,{staff:image});
        control.last=image;
        continue;
      }
      const {title,label,percent,accent}=dialDisplay(control.slot,control.nativePage);
      const signature=JSON.stringify([title,label,percent,accent]);
      if (control.last!==signature) {
        const tint = accent.slice(1).match(/../g).map(channel =>
          Math.round(parseInt(channel,16)*0.19).toString(16).padStart(2,'0')).join('');
        send('setFeedback',context,{
          dialSurface:{background:accent==='#ff263c'?'#d61029':'#'+tint,value:''},
          parameter:title,value:label,
          indicator:{value:Math.max(0,Math.min(100,percent)),bar_fill_c:accent,bar_border_c:accent}
        });
        control.last=signature;
      }
    } else {
      const action = describe(control);
      const {title, lit} = action;
      const appearance = !title ? 'blank' : action.disabled ? 'disabled' : lit ? 'active' : title.endsWith('\nOFF') ? 'toggle' : 'rest';
      const image = action.maker ? makerImage(title,action.color) : keyImage(keyColor(control.slot, action, state[1]===9?samplePage:1), appearance, title, action.matrixLabel, action.tabTile,destinationHint(action),action.channelAccent,action.pageNumber);
      const displayTitle = title==='•' || action.maker || (title.startsWith('Type\n') && typeLines[title.slice(5)]) || action.matrixLabel || title === samplesTitle || title === mixerTitle ? '' : title;
      if (control.lastLit !== lit) send('setState',context,{state:lit?1:0});
      if (control.lastImage !== image || control.lastLit !== lit) {
        send('setImage',context,{image,target:0});
      }
      if (control.lastTitle !== displayTitle || control.lastLit !== lit) send('setTitle',context,{title:displayTitle,target:0});
      control.lastLit = lit;
      control.lastImage = image;
      control.lastTitle = displayTitle;
    }
  }
},50);
