# Kamala-macro-
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<title>FRED TERMINAL</title>
<script src="https://cdnjs.cloudflare.com/ajax/libs/echarts/5.5.0/echarts.min.js"></script>
<style>
  :root{
    --bg:#0a0a0a;
    --panel:#111111;
    --border:#232323;
    --green:#39ff14;
    --amber:#ffb000;
    --red:#ff3b3b;
    --text:#d8d8d8;
    --dim:#6b6b6b;
  }
  *{box-sizing:border-box;margin:0;padding:0;}
  body{
    background:var(--bg);
    color:var(--text);
    font-family:'JetBrains Mono',monospace;
    min-height:100vh;
    padding:10px;
  }
  .header{
    display:flex;
    justify-content:space-between;
    align-items:center;
    border-bottom:2px solid var(--green);
    padding-bottom:10px;
    margin-bottom:12px;
    flex-wrap:wrap;
    gap:8px;
  }
  .header h1{
    font-size:18px;
    letter-spacing:2px;
    color:var(--green);
    text-shadow:0 0 8px rgba(57,255,20,0.4);
  }
  .status{ font-size:11px; color:var(--dim); display:flex; align-items:center; }
  .status.live{color:var(--green);}
  .status.err{color:var(--red);}

  .panel{
    background:var(--panel);
    border:1px solid var(--border);
    border-radius:6px;
    padding:12px;
    margin-bottom:12px;
  }
  .panel h2{
    font-size:11px;
    color:var(--amber);
    letter-spacing:1px;
    margin-bottom:8px;
    text-transform:uppercase;
  }
  .row{ display:flex; gap:8px; flex-wrap:wrap; }
  input, select, button{
    background:#0d0d0d;
    border:1px solid var(--border);
    color:var(--text);
    font-family:'JetBrains Mono',monospace;
    font-size:12px;
    padding:8px 10px;
    border-radius:4px;
    outline:none;
  }
  input{flex:1; min-width:160px;}
  input:focus{border-color:var(--green);}
  button{
    background:#151515;
    color:var(--green);
    border:1px solid var(--green);
    cursor:pointer;
    white-space:nowrap;
    transition:0.15s;
  }
  button:hover{background:var(--green); color:#000;}
  button:disabled{opacity:0.4; cursor:not-allowed;}
  button.secondary{color:var(--amber); border-color:var(--amber);}
  button.secondary:hover{background:var(--amber); color:#000;}

  .presets{ display:flex; flex-wrap:wrap; gap:6px; margin-top:8px; }
  .preset-btn{ font-size:10px; padding:6px 9px; border-color:var(--border); color:var(--dim); }
  .preset-btn:hover{border-color:var(--green); color:var(--green); background:transparent;}
  .preset-btn.active{border-color:var(--green); color:var(--green);}

  .search-results{ margin-top:8px; max-height:220px; overflow-y:auto; display:none; }
  .search-item{ padding:8px; border-bottom:1px solid var(--border); cursor:pointer; font-size:11px; }
  .search-item:hover{background:#181818;}
  .search-item .sid{color:var(--green); font-weight:bold; margin-right:6px;}
  .search-item .title{color:var(--text);}
  .search-item .freq{color:var(--dim); font-size:10px; margin-left:6px;}

  .stats{ display:grid; grid-template-columns:repeat(auto-fit, minmax(120px,1fr)); gap:8px; margin-bottom:12px; }
  .stat{ background:var(--panel); border:1px solid var(--border); border-radius:6px; padding:10px; text-align:center; }
  .stat .label{font-size:9px; color:var(--dim); text-transform:uppercase; letter-spacing:1px;}
  .stat .value{font-size:18px; color:var(--green); margin-top:4px; font-weight:bold;}
  .stat .value.neg{color:var(--red);}
  .stat .value.pos{color:var(--green);}

  #chart{width:100%; height:420px;}

  .meta{ font-size:10px; color:var(--dim); line-height:1.6; margin-top:8px; border-top:1px solid var(--border); padding-top:8px; }
  .meta b{color:var(--text);}

  .loading{ text-align:center; color:var(--dim); padding:40px; font-size:12px; }
  .dot{ display:inline-block; width:6px; height:6px; border-radius:50%; background:var(--dim); margin-right:5px; }
  .dot.on{background:var(--green); box-shadow:0 0 6px var(--green);}

  ::-webkit-scrollbar{width:6px;}
  ::-webkit-scrollbar-thumb{background:var(--border); border-radius:3px;}
</style>
</head>
<body>

<div class="header">
  <h1>&#9632; FRED TERMINAL</h1>
  <div class="status" id="statusText"><span class="dot" id="statusDot"></span>CONNECTING...</div>
</div>

<div class="panel">
  <h2>Series Search</h2>
  <div class="row">
    <input type="text" id="searchInput" placeholder="Search by keyword (e.g. 'unemployment', 'treasury yield')">
    <button id="searchBtn">Search</button>
  </div>
  <div class="search-results" id="searchResults"></div>
  <div class="presets" id="presets"></div>
</div>

<div id="mainArea" style="display:none;">
  <div class="stats" id="statsRow"></div>
  <div class="panel">
    <div class="row" style="margin-bottom:10px; justify-content:space-between;">
      <div class="row">
        <button class="secondary rangeBtn" data-range="1y">1Y</button>
        <button class="secondary rangeBtn" data-range="5y">5Y</button>
        <button class="secondary rangeBtn" data-range="10y">10Y</button>
        <button class="secondary rangeBtn" data-range="max">MAX</button>
      </div>
      <button id="refreshBtn">&#8635; Refresh</button>
    </div>
    <div id="chart"></div>
    <div class="meta" id="seriesMeta"></div>
  </div>
</div>

<div class="loading" id="loadingMsg" style="display:none;">Fetching data...</div>

<script>
// Cloudflare Pages Function route — same-origin, no CORS, no config needed once deployed.
const FUNCTION_BASE = "/api/fred";

let chart = null;
let currentSeriesId = null;
let currentRange = "5y";
let rawObservations = [];

const PRESETS = [
  { id: "DGS10", label: "10Y Treasury" },
  { id: "DFF", label: "Fed Funds Rate" },
  { id: "FEDFUNDS", label: "Effective FF Rate" },
  { id: "CPIAUCSL", label: "CPI (Inflation)" },
  { id: "UNRATE", label: "Unemployment" },
  { id: "GDP", label: "GDP" },
  { id: "M2SL", label: "M2 Money Supply" },
  { id: "DTWEXBGS", label: "Trade-Weighted USD" },
  { id: "PCEPI", label: "PCE Price Index" },
  { id: "INDPRO", label: "Industrial Production" },
  { id: "T10Y2Y", label: "10Y-2Y Spread" },
  { id: "DEXUSEU", label: "USD/EUR Rate" }
];

function renderPresets(){
  const wrap = document.getElementById('presets');
  wrap.innerHTML = '';
  PRESETS.forEach(p => {
    const b = document.createElement('button');
    b.className = 'preset-btn';
    b.textContent = p.label;
    b.onclick = () => loadSeries(p.id);
    wrap.appendChild(b);
  });
}
renderPresets();

function setStatus(text, mode){
  const t = document.getElementById('statusText');
  const d = document.getElementById('statusDot');
  t.lastChild.textContent = text;
  t.className = 'status ' + (mode === 'live' ? 'live' : mode === 'err' ? 'err' : '');
  d.className = 'dot' + (mode === 'live' ? ' on' : '');
}

async function fredFetch(endpoint, params){
  // endpoint like "series/observations" maps straight onto /api/fred/series/observations
  const url = new URL(FUNCTION_BASE + '/' + endpoint, window.location.origin);
  Object.entries(params || {}).forEach(([k,v]) => url.searchParams.set(k, v));
  const res = await fetch(url.toString());
  const data = await res.json();
  if(!res.ok || data.error_code || data.error){
    throw new Error(data.error_message || data.error || ('Function error ' + res.status));
  }
  return data;
}

// Ping the function on load to confirm it's live
(async function checkConnection(){
  try{
    await fredFetch('series', { series_id: 'DGS10' });
    setStatus('FUNCTION ONLINE', 'live');
  }catch(err){
    setStatus('FUNCTION ERROR: ' + err.message, 'err');
  }
})();

document.getElementById('searchBtn').onclick = doSearch;
document.getElementById('searchInput').addEventListener('keydown', e => { if(e.key === 'Enter') doSearch(); });

async function doSearch(){
  const q = document.getElementById('searchInput').value.trim();
  if(!q) return;
  const resultsDiv = document.getElementById('searchResults');
  resultsDiv.style.display = 'block';
  resultsDiv.innerHTML = '<div class="search-item">Searching...</div>';
  try{
    const data = await fredFetch('series/search', { search_text: q, limit: 20, order_by: 'popularity', sort_order: 'desc' });
    const seriesList = data.seriess || [];
    if(seriesList.length === 0){
      resultsDiv.innerHTML = '<div class="search-item">No results found.</div>';
      return;
    }
    resultsDiv.innerHTML = '';
    seriesList.forEach(s => {
      const div = document.createElement('div');
      div.className = 'search-item';
      div.innerHTML = '<span class="sid">' + s.id + '</span><span class="title">' + s.title + '</span><span class="freq">[' + s.frequency_short + ']</span>';
      div.onclick = () => { loadSeries(s.id); resultsDiv.style.display = 'none'; };
      resultsDiv.appendChild(div);
    });
  }catch(err){
    resultsDiv.innerHTML = '<div class="search-item" style="color:var(--red)">Error: ' + err.message + '</div>';
  }
}

document.querySelectorAll('.rangeBtn').forEach(btn => {
  btn.onclick = () => {
    currentRange = btn.dataset.range;
    document.querySelectorAll('.rangeBtn').forEach(b => b.classList.remove('active'));
    btn.classList.add('active');
    if(currentSeriesId) renderChart();
  };
});

document.getElementById('refreshBtn').onclick = () => { if(currentSeriesId) loadSeries(currentSeriesId); };

function rangeStartDate(range){
  const now = new Date();
  if(range === 'max') return '1900-01-01';
  const years = { '1y':1, '5y':5, '10y':10 }[range] || 5;
  const d = new Date(now.getFullYear() - years, now.getMonth(), now.getDate());
  return d.toISOString().slice(0,10);
}

async function loadSeries(seriesId){
  currentSeriesId = seriesId;
  document.querySelectorAll('.preset-btn').forEach(b => b.classList.toggle('active', b.textContent === (PRESETS.find(p=>p.id===seriesId)||{}).label));
  document.getElementById('loadingMsg').style.display = 'block';
  document.getElementById('mainArea').style.display = 'none';
  try{
    const [obsData, seriesInfo] = await Promise.all([
      fredFetch('series/observations', { series_id: seriesId, observation_start: '1900-01-01' }),
      fredFetch('series', { series_id: seriesId })
    ]);
    rawObservations = (obsData.observations || []).filter(o => o.value !== '.');
    const info = (seriesInfo.seriess || [])[0] || {};
    document.getElementById('seriesMeta').innerHTML =
      '<b>' + (info.title || seriesId) + '</b> &nbsp;|&nbsp; Units: ' + (info.units || 'N/A') +
      ' &nbsp;|&nbsp; Frequency: ' + (info.frequency || 'N/A') +
      ' &nbsp;|&nbsp; Last Updated: ' + (info.last_updated || 'N/A') +
      '<br>' + (info.notes ? info.notes.slice(0,280) + (info.notes.length>280?'...':'') : '');
    renderStats();
    renderChart();
    document.getElementById('mainArea').style.display = 'block';
    setStatus('DATA LOADED: ' + seriesId, 'live');
  }catch(err){
    setStatus('ERROR: ' + err.message, 'err');
    alert('Failed to load series: ' + err.message);
  }finally{
    document.getElementById('loadingMsg').style.display = 'none';
  }
}

function renderStats(){
  if(rawObservations.length === 0) return;
  const last = rawObservations[rawObservations.length - 1];
  const prev = rawObservations[rawObservations.length - 2] || last;
  const latestVal = parseFloat(last.value);
  const prevVal = parseFloat(prev.value);
  const change = latestVal - prevVal;
  const pctChange = prevVal !== 0 ? (change / prevVal * 100) : 0;

  const values = rawObservations.map(o => parseFloat(o.value));
  const min = Math.min(...values);
  const max = Math.max(...values);

  const statsRow = document.getElementById('statsRow');
  statsRow.innerHTML = `
    <div class="stat"><div class="label">Latest</div><div class="value">${latestVal.toLocaleString()}</div></div>
    <div class="stat"><div class="label">As Of</div><div class="value" style="font-size:13px;color:var(--text)">${last.date}</div></div>
    <div class="stat"><div class="label">Change</div><div class="value ${change>=0?'pos':'neg'}">${change>=0?'+':''}${change.toFixed(3)}</div></div>
    <div class="stat"><div class="label">% Change</div><div class="value ${pctChange>=0?'pos':'neg'}">${pctChange>=0?'+':''}${pctChange.toFixed(2)}%</div></div>
    <div class="stat"><div class="label">Min (All-Time)</div><div class="value" style="color:var(--dim)">${min.toLocaleString()}</div></div>
    <div class="stat"><div class="label">Max (All-Time)</div><div class="value" style="color:var(--dim)">${max.toLocaleString()}</div></div>
  `;
}

function renderChart(){
  const startDate = rangeStartDate(currentRange);
  const filtered = rawObservations.filter(o => o.date >= startDate);
  const dates = filtered.map(o => o.date);
  const values = filtered.map(o => parseFloat(o.value));

  if(!chart){
    chart = echarts.init(document.getElementById('chart'), null, { renderer: 'svg' });
    window.addEventListener('resize', () => chart.resize());
  }

  chart.setOption({
    backgroundColor: 'transparent',
    grid: { left: 55, right: 20, top: 20, bottom: 40 },
    tooltip: {
      trigger: 'axis',
      backgroundColor: '#111',
      borderColor: '#39ff14',
      textStyle: { color: '#d8d8d8', fontSize: 11 }
    },
    xAxis: {
      type: 'category',
      data: dates,
      axisLine: { lineStyle: { color: '#232323' } },
      axisLabel: { color: '#6b6b6b', fontSize: 9 }
    },
    yAxis: {
      type: 'value',
      scale: true,
      splitLine: { lineStyle: { color: '#1a1a1a' } },
      axisLabel: { color: '#6b6b6b', fontSize: 9 }
    },
    dataZoom: [
      { type: 'inside', start: 0, end: 100 },
      { type: 'slider', height: 16, bottom: 5, backgroundColor: '#111', fillerColor: 'rgba(57,255,20,0.15)', borderColor: '#232323', handleStyle: { color: '#39ff14' }, textStyle: { color: '#6b6b6b', fontSize: 9 } }
    ],
    series: [{
      type: 'line',
      data: values,
      showSymbol: false,
      lineStyle: { color: '#39ff14', width: 1.5 },
      areaStyle: { color: { type:'linear', x:0,y:0,x2:0,y2:1, colorStops:[{offset:0,color:'rgba(57,255,20,0.2)'},{offset:1,color:'rgba(57,255,20,0)'}] } }
    }]
  });
}

document.querySelector('.rangeBtn[data-range="5y"]').classList.add('active');
</script>
</body>
</html>
