#!/bin/bash
# Generate a task board: one self-contained HTML page, no server and no internet needed.
# Run from the project root:
#   bash <skill_path>/references/scripts/board.sh [output-file]
# Default output: .claude/board.html. Open it in any browser. Run again to refresh.
# Works with bash 3.2+ (macOS), sed and awk only.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

out="${1:-.claude/board.html}"

if [ ! -d ".claude/epics" ] && [ ! -d ".claude/prds" ]; then
  echo "❌ No .claude/epics or .claude/prds here. Run this from the project root, after init.sh."
  exit 1
fi

esc() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' "$1"; }
esc_attr() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'; }

# emit <kind> <epic> <id> <archived> <file>
emit() {
  printf '<textarea hidden class="f" data-kind="%s" data-epic="%s" data-id="%s" data-archived="%s">' \
    "$1" "$(esc_attr "$2")" "$(esc_attr "$3")" "$4"
  esc "$5"
  printf '</textarea>\n'
}

project=$(basename "$(pwd)")
generated=$(date '+%Y-%m-%d %H:%M')
tmp="$out.tmp.$$"
mkdir -p "$(dirname "$out")"

{
cat << 'HTML_HEAD'
<!DOCTYPE html>
<html lang="zh-Hant">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CCPM Board</title>
<style>
:root{
  --bg:#f6f5f1; --panel:#ffffff; --ink:#1d1d1b; --muted:#6b6a64; --line:#e4e2db;
  --ready:#2f7d4f; --blocked:#b4532a; --progress:#2c5fa8; --done:#7a7871;
  --chip:#efede6; --accent:#2c5fa8; --shadow:0 1px 2px rgba(0,0,0,.06),0 2px 8px rgba(0,0,0,.04);
}
@media (prefers-color-scheme: dark){
  :root{ --bg:#161615; --panel:#20201e; --ink:#ecebe6; --muted:#a3a19a; --line:#34332f;
    --ready:#6cc28f; --blocked:#e58a5f; --progress:#7aa7ee; --done:#8f8d86; --chip:#2b2a27; --accent:#7aa7ee;
    --shadow:0 1px 2px rgba(0,0,0,.4); }
}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);
  font:14px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI","PingFang TC","Microsoft JhengHei","Noto Sans TC",sans-serif}
header{padding:20px 24px 12px;display:flex;flex-wrap:wrap;gap:12px 24px;align-items:flex-end;justify-content:space-between}
h1{font-size:20px;margin:0;letter-spacing:.2px}
h1 small{font-weight:400;color:var(--muted);font-size:13px;margin-left:8px}
.controls{display:flex;gap:8px;flex-wrap:wrap;align-items:center}
select,input[type=search]{font:inherit;color:var(--ink);background:var(--panel);border:1px solid var(--line);
  border-radius:8px;padding:6px 10px;min-width:180px}
label.chk{display:flex;gap:6px;align-items:center;color:var(--muted);font-size:13px;cursor:pointer}
.epics{display:flex;gap:10px;flex-wrap:wrap;padding:0 24px 14px}
.epic{background:var(--panel);border:1px solid var(--line);border-radius:10px;padding:8px 12px;cursor:pointer;
  min-width:200px;box-shadow:var(--shadow);text-align:left;color:inherit;font:inherit}
.epic:hover,.epic:focus-visible{border-color:var(--accent);outline:none}
.epic .n{font-weight:600}
.epic .meta{color:var(--muted);font-size:12px}
.bar{height:5px;background:var(--chip);border-radius:3px;margin-top:6px;overflow:hidden}
.bar i{display:block;height:100%;background:var(--ready)}
main{display:grid;grid-template-columns:repeat(4,minmax(220px,1fr));gap:14px;padding:0 24px 32px;align-items:start}
@media (max-width:980px){main{grid-template-columns:repeat(2,minmax(200px,1fr))}}
@media (max-width:560px){main{grid-template-columns:1fr}}
.col{background:transparent}
.col h2{font-size:13px;margin:0 0 8px;display:flex;align-items:center;gap:8px;text-transform:none}
.col h2 .dot{width:9px;height:9px;border-radius:50%}
.col h2 .count{color:var(--muted);font-weight:400}
.col[data-col=ready] .dot{background:var(--ready)} .col[data-col=blocked] .dot{background:var(--blocked)}
.col[data-col=progress] .dot{background:var(--progress)} .col[data-col=done] .dot{background:var(--done)}
.card{display:block;width:100%;text-align:left;font:inherit;color:inherit;background:var(--panel);border:1px solid var(--line);
  border-left:3px solid var(--line);border-radius:8px;padding:9px 11px;margin:0 0 8px;cursor:pointer;box-shadow:var(--shadow)}
.card:hover,.card:focus-visible{border-color:var(--accent);outline:none}
.col[data-col=ready] .card{border-left-color:var(--ready)} .col[data-col=blocked] .card{border-left-color:var(--blocked)}
.col[data-col=progress] .card{border-left-color:var(--progress)} .col[data-col=done] .card{border-left-color:var(--done);opacity:.8}
.card .top{display:flex;justify-content:space-between;gap:8px;color:var(--muted);font-size:12px}
.card .id{font-variant-numeric:tabular-nums;font-weight:600;color:var(--ink)}
.card .t{font-weight:600;margin:2px 0 6px}
.chips{display:flex;flex-wrap:wrap;gap:4px}
.chip{background:var(--chip);border-radius:999px;padding:1px 8px;font-size:11.5px;color:var(--muted);white-space:nowrap}
.chip.warn{color:var(--blocked)} .chip.bug{color:var(--blocked);font-weight:600}
.empty{color:var(--muted);font-size:13px;padding:8px 2px}
.pct{height:4px;background:var(--chip);border-radius:2px;margin-top:7px;overflow:hidden}
.pct i{display:block;height:100%;background:var(--progress)}
#drawer{position:fixed;inset:0 0 0 auto;width:min(720px,100%);background:var(--panel);border-left:1px solid var(--line);
  box-shadow:-8px 0 24px rgba(0,0,0,.12);transform:translateX(100%);transition:transform .18s ease;overflow:auto;z-index:5}
#drawer.open{transform:none}
#drawer .head{position:sticky;top:0;background:var(--panel);border-bottom:1px solid var(--line);padding:14px 20px;
  display:flex;justify-content:space-between;gap:12px;align-items:flex-start}
#drawer .head h3{margin:0;font-size:17px}
#drawer .body{padding:8px 20px 40px}
#close{font:inherit;border:1px solid var(--line);background:var(--chip);color:var(--ink);border-radius:8px;padding:4px 10px;cursor:pointer}
#scrim{position:fixed;inset:0;background:rgba(0,0,0,.25);opacity:0;pointer-events:none;transition:opacity .18s;z-index:4}
#scrim.open{opacity:1;pointer-events:auto}
dl.meta{display:grid;grid-template-columns:max-content 1fr;gap:4px 14px;margin:12px 0;font-size:13px}
dl.meta dt{color:var(--muted)} dl.meta dd{margin:0}
a.ref{color:var(--accent);cursor:pointer;text-decoration:underline}
.md h1{font-size:18px} .md h2{font-size:16px;margin-top:22px;border-bottom:1px solid var(--line);padding-bottom:4px}
.md h3{font-size:14.5px} .md h4,.md h5,.md h6{font-size:13.5px}
.md code{background:var(--chip);padding:1px 5px;border-radius:4px;font-size:12.5px}
.md pre{background:var(--chip);padding:10px 12px;border-radius:8px;overflow:auto}
.md pre code{background:none;padding:0}
.md table{border-collapse:collapse;margin:8px 0;font-size:13px}
.md td,.md th{border:1px solid var(--line);padding:4px 8px;text-align:left;vertical-align:top}
.md ul{padding-left:22px} .md li.task{list-style:none;margin-left:-20px}
.md hr{border:0;border-top:1px solid var(--line)}
.section-label{margin:26px 0 4px;font-size:12px;color:var(--muted);text-transform:uppercase;letter-spacing:.6px}
footer{color:var(--muted);font-size:12px;padding:0 24px 24px}
</style>
</head>
<body>
HTML_HEAD

printf '<header><h1>%s <small>CCPM 任務看板 · 產生於 %s</small></h1>\n' "$(esc_attr "$project")" "$generated"
cat << 'HTML_CONTROLS'
<div class="controls">
  <select id="epicFilter" aria-label="篩選 epic"><option value="">全部 epic</option></select>
  <input id="q" type="search" placeholder="搜尋任務…" aria-label="搜尋任務">
  <label class="chk"><input type="checkbox" id="showArchived"> 顯示已封存</label>
</div></header>
<section class="epics" id="epics" aria-label="Epics"></section>
<main id="board">
  <section class="col" data-col="ready"><h2><span class="dot"></span>可開始 <span class="count"></span></h2><div class="list"></div></section>
  <section class="col" data-col="blocked"><h2><span class="dot"></span>被卡住 <span class="count"></span></h2><div class="list"></div></section>
  <section class="col" data-col="progress"><h2><span class="dot"></span>進行中 <span class="count"></span></h2><div class="list"></div></section>
  <section class="col" data-col="done"><h2><span class="dot"></span>已完成 <span class="count"></span></h2><div class="list"></div></section>
</main>
<footer>這是快照：任務有變動時，重新執行 <code>board.sh</code>（或對 OpenCode 說「show the board」）再重新整理頁面。</footer>
<div id="scrim"></div>
<aside id="drawer" aria-hidden="true"><div class="head"><div id="dhead"></div><button id="close">關閉</button></div><div class="body" id="dbody"></div></aside>
<div id="data" hidden>
HTML_CONTROLS

# PRDs
for f in .claude/prds/*.md; do
  [ -f "$f" ] || continue
  emit prd "" "$(basename "$f" .md)" 0 "$f"
done

# Epics, tasks and progress logs (live and archived)
for epic_dir in .claude/epics/*/ .claude/epics/archived/*/ .claude/epics/archive/*/; do
  [ -d "$epic_dir" ] || continue
  is_archive_dir "$epic_dir" && continue
  archived=0
  case "$epic_dir" in .claude/epics/archived/*|.claude/epics/archive/*) archived=1 ;; esac
  epic=$(basename "$epic_dir")
  [ -f "$epic_dir/epic.md" ] && emit epic "$epic" "" "$archived" "$epic_dir/epic.md"
  for task_file in "$epic_dir"*.md; do
    is_task_file "$task_file" || continue
    id=$(basename "$task_file" .md)
    emit task "$epic" "$id" "$archived" "$task_file"
    [ -f "$epic_dir/updates/$id/progress.md" ] && emit progress "$epic" "$id" "$archived" "$epic_dir/updates/$id/progress.md"
  done
done

cat << 'HTML_TAIL'
</div>
<script>
(function(){
"use strict";
function fm(text){
  var meta={}, body=text, lines=text.split(/\r?\n/);
  if(lines[0]==="---"){
    var end=lines.indexOf("---",1);
    if(end>0){
      lines.slice(1,end).forEach(function(l){
        var m=l.match(/^([A-Za-z_][\w-]*):\s*(.*)$/); if(!m) return;
        var v=m[2].trim();
        if(/^\[.*\]$/.test(v)){ v=v.slice(1,-1).split(",").map(function(x){return x.replace(/["'#\s]/g,"");}).filter(Boolean); }
        else v=v.replace(/^["']|["']$/g,"");
        meta[m[1]]=v;
      });
      body=lines.slice(end+1).join("\n");
    }
  }
  return {meta:meta, body:body};
}
function esc(s){return String(s).replace(/[&<>"]/g,function(c){return {"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c];});}
function inline(s){
  s=esc(s);
  s=s.replace(/`([^`]+)`/g,"<code>$1</code>");
  s=s.replace(/\*\*([^*]+)\*\*/g,"<strong>$1</strong>");
  s=s.replace(/(^|[^*])\*([^*\s][^*]*)\*/g,"$1<em>$2</em>");
  s=s.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g,function(_,t,u){
    return /^(https?:|#|\.{0,2}\/|[\w.-]+\.md$)/i.test(u)?'<a href="'+u+'" target="_blank" rel="noopener">'+t+"</a>":t;});
  return s;
}
function md(src){
  var lines=src.split(/\r?\n/), out=[], i=0, para=[];
  function flush(){ if(para.length){ out.push("<p>"+inline(para.join(" "))+"</p>"); para=[]; } }
  while(i<lines.length){
    var l=lines[i];
    if(/^```/.test(l)){ flush(); var code=[]; i++; while(i<lines.length && !/^```/.test(lines[i])){ code.push(lines[i]); i++; } i++;
      out.push("<pre><code>"+esc(code.join("\n"))+"</code></pre>"); continue; }
    if(/^\s*$/.test(l)){ flush(); i++; continue; }
    var h=l.match(/^(#{1,6})\s+(.*)$/); if(h){ flush(); out.push("<h"+h[1].length+">"+inline(h[2])+"</h"+h[1].length+">"); i++; continue; }
    if(/^(-{3,}|\*{3,})\s*$/.test(l)){ flush(); out.push("<hr>"); i++; continue; }
    if(/^\s*\|/.test(l)){ flush(); var rows=[]; while(i<lines.length && /^\s*\|/.test(lines[i])){ rows.push(lines[i]); i++; }
      var html="<table>"; rows.forEach(function(r,ri){ if(/^\s*\|[\s:|-]+\|\s*$/.test(r)) return;
        var cells=r.trim().replace(/^\||\|$/g,"").split("|"); var tag=ri===0?"th":"td";
        html+="<tr>"+cells.map(function(c){return "<"+tag+">"+inline(c.trim())+"</"+tag+">";}).join("")+"</tr>"; });
      out.push(html+"</table>"); continue; }
    if(/^\s*([-*]|\d+\.)\s+/.test(l)){ flush(); var ordered=/^\s*\d+\./.test(l); var items=[];
      while(i<lines.length && /^\s*([-*]|\d+\.)\s+/.test(lines[i])){
        var t=lines[i].replace(/^\s*([-*]|\d+\.)\s+/,""), c=t.match(/^\[( |x|X)\]\s*(.*)$/);
        items.push(c?'<li class="task">'+(c[1]===" "?"☐ ":"☑ ")+inline(c[2])+"</li>":"<li>"+inline(t)+"</li>"); i++; }
      out.push((ordered?"<ol>":"<ul>")+items.join("")+(ordered?"</ol>":"</ul>")); continue; }
    if(/^>\s?/.test(l)){ flush(); out.push("<blockquote>"+inline(l.replace(/^>\s?/,""))+"</blockquote>"); i++; continue; }
    para.push(l.trim()); i++;
  }
  flush(); return out.join("\n");
}
var DONE={closed:1,completed:1,done:1}, ACTIVE={"in-progress":1,in_progress:1};
var prds={}, epics={}, tasks=[], byKey={};
Array.prototype.forEach.call(document.querySelectorAll("#data textarea.f"),function(el){
  var d=el.dataset, p=fm(el.value);
  if(d.kind==="prd") prds[d.id]=p;
  else if(d.kind==="epic") epics[d.epic]={name:d.epic, archived:d.archived==="1", fm:p};
  else if(d.kind==="task"){ var t={epic:d.epic,id:d.id,archived:d.archived==="1",fm:p,progress:null}; tasks.push(t); byKey[d.epic+"/"+d.id]=t; }
  else if(d.kind==="progress"){ var k=d.epic+"/"+d.id; (byKey[k]||{}).progress=p; }
});
tasks.forEach(function(t){
  var m=t.fm.meta, s=(m.status||"open").toLowerCase();
  t.title=m.name||("Task "+t.id); t.deps=Array.isArray(m.depends_on)?m.depends_on:[];
  t.conf=Array.isArray(m.conflicts_with)?m.conflicts_with:[];
  if(DONE[s]) t.col="done"; else if(ACTIVE[s]) t.col="progress";
  else { t.unmet=t.deps.filter(function(d){var o=byKey[t.epic+"/"+d]; return !o||!DONE[(o.fm.meta.status||"").toLowerCase()];});
    t.col=t.unmet.length?"blocked":"ready";
    t.clash=t.conf.filter(function(d){var o=byKey[t.epic+"/"+d]; return o&&ACTIVE[(o.fm.meta.status||"").toLowerCase()];}); }
});
Object.keys(epics).concat(tasks.map(function(t){return t.epic;})).forEach(function(e){
  if(!epics[e]) epics[e]={name:e, archived:false, fm:{meta:{},body:""}}; });
var sel=document.getElementById("epicFilter"), q=document.getElementById("q"), arch=document.getElementById("showArchived");
var COLS=["ready","blocked","progress","done"];
function visibleEpics(){ return Object.keys(epics).sort().filter(function(e){ return arch.checked||!epics[e].archived; }); }
function epicStats(e){ var ts=tasks.filter(function(t){return t.epic===e;}), d=ts.filter(function(t){return t.col==="done";}).length;
  return {total:ts.length, done:d, pct:ts.length?Math.round(d*100/ts.length):0}; }
function renderEpics(){
  var cur=sel.value; sel.innerHTML='<option value="">全部 epic</option>';
  var box=document.getElementById("epics"); box.innerHTML="";
  visibleEpics().forEach(function(e){
    var st=epicStats(e), ep=epics[e], status=ep.fm.meta.status||"";
    sel.insertAdjacentHTML("beforeend",'<option value="'+esc(e)+'">'+esc(e)+(ep.archived?"（已封存）":"")+"</option>");
    var b=document.createElement("button"); b.className="epic"; b.type="button";
    b.innerHTML='<div class="n">'+esc(e)+'</div><div class="meta">'+st.done+" / "+st.total+" 完成 · "+esc(status||"—")+(ep.archived?" · 已封存":"")+
      '</div><div class="bar"><i style="width:'+st.pct+'%"></i></div>';
    b.onclick=function(){ openEpic(e); }; box.appendChild(b);
  });
  if(visibleEpics().indexOf(cur)>=0) sel.value=cur;
}
function card(t){
  var m=t.fm.meta, chips=[];
  chips.push('<span class="chip">'+(m.parallel==="false"?"須依序":"可平行")+"</span>");
  if(m.bug_for) chips.push('<span class="chip bug">Bug · 來自 '+esc(m.bug_for)+"</span>");
  if(t.col==="blocked") chips.push('<span class="chip warn">等待 '+esc(t.unmet.join(", "))+"</span>");
  if(t.clash&&t.clash.length) chips.push('<span class="chip warn">與進行中的 '+esc(t.clash.join(", "))+" 衝突</span>");
  else if(t.deps.length&&t.col!=="blocked") chips.push('<span class="chip">依賴 '+esc(t.deps.join(", "))+"</span>");
  var pct=""; if(t.col==="progress"&&t.progress){ var c=parseInt(t.progress.meta.completion,10)||0;
    pct='<div class="pct" title="'+c+'%"><i style="width:'+c+'%"></i></div>'; }
  var b=document.createElement("button"); b.type="button"; b.className="card";
  b.innerHTML='<div class="top"><span class="id">'+esc(t.id)+"</span><span>"+esc(t.epic)+'</span></div><div class="t">'+esc(t.title)+
    '</div><div class="chips">'+chips.join("")+"</div>"+pct;
  b.onclick=function(){ openTask(t); }; return b;
}
function render(){
  var ef=sel.value, term=q.value.trim().toLowerCase(), vis=visibleEpics();
  COLS.forEach(function(c){
    var col=document.querySelector('.col[data-col="'+c+'"]'), list=col.querySelector(".list"); list.innerHTML="";
    var ts=tasks.filter(function(t){ return t.col===c && vis.indexOf(t.epic)>=0 && (!ef||t.epic===ef) &&
      (!term||(t.id+" "+t.title+" "+t.fm.body).toLowerCase().indexOf(term)>=0); })
      .sort(function(a,b){ return a.epic===b.epic?a.id.localeCompare(b.id):a.epic.localeCompare(b.epic); });
    col.querySelector(".count").textContent=ts.length;
    if(!ts.length) list.innerHTML='<div class="empty">沒有任務</div>';
    ts.forEach(function(t){ list.appendChild(card(t)); });
  });
}
var drawer=document.getElementById("drawer"), scrim=document.getElementById("scrim");
function openDrawer(head,body){ document.getElementById("dhead").innerHTML=head; document.getElementById("dbody").innerHTML=body;
  drawer.classList.add("open"); scrim.classList.add("open"); drawer.setAttribute("aria-hidden","false"); drawer.scrollTop=0;
  Array.prototype.forEach.call(drawer.querySelectorAll("a.ref"),function(a){ a.onclick=function(){
    var d=a.dataset; if(d.task) openTask(byKey[d.task]); else if(d.epic) openEpic(d.epic); else if(d.prd) openPrd(d.prd); }; }); }
function closeDrawer(){ drawer.classList.remove("open"); scrim.classList.remove("open"); drawer.setAttribute("aria-hidden","true"); }
document.getElementById("close").onclick=closeDrawer; scrim.onclick=closeDrawer;
document.addEventListener("keydown",function(e){ if(e.key==="Escape") closeDrawer(); });
var COLNAME={ready:"可開始",blocked:"被卡住",progress:"進行中",done:"已完成"};
function taskRef(epic,id){ var k=epic+"/"+id; return byKey[k]?'<a class="ref" data-task="'+esc(k)+'">'+esc(id)+" "+esc(byKey[k].title)+"</a>":esc(id)+"（找不到）"; }
function openTask(t){ if(!t) return; var m=t.fm.meta;
  var rows=[["狀態",COLNAME[t.col]+"（"+esc(m.status||"open")+"）"],["Epic",'<a class="ref" data-epic="'+esc(t.epic)+'">'+esc(t.epic)+"</a>"],
    ["可平行",m.parallel==="false"?"否，須依序":"是"],
    ["依賴",t.deps.length?t.deps.map(function(d){return taskRef(t.epic,d);}).join("、"):"無"],
    ["衝突",t.conf.length?t.conf.map(function(d){return taskRef(t.epic,d);}).join("、"):"無"]];
  if(m.bug_for) rows.push(["Bug 來源",taskRef(t.epic,m.bug_for)]);
  rows.push(["建立",esc(m.created||"—")],["更新",esc(m.updated||"—")]);
  var body='<dl class="meta">'+rows.map(function(r){return "<dt>"+r[0]+"</dt><dd>"+r[1]+"</dd>";}).join("")+'</dl><div class="md">'+md(t.fm.body)+"</div>";
  if(t.progress){ body+='<div class="section-label">進度紀錄 · '+esc(t.progress.meta.completion||"")+'</div><div class="md">'+(md(t.progress.body)||"<p>（尚無內容）</p>")+"</div>"; }
  openDrawer("<h3>"+esc(t.id)+" · "+esc(t.title)+'</h3><div class="chips" style="margin-top:4px"><span class="chip">'+esc(t.epic)+"</span></div>",body); }
function openEpic(e){ var ep=epics[e], m=ep.fm.meta, st=epicStats(e), prd=(m.prd||"").replace(/^.*\//,"").replace(/\.md$/,"");
  var rows=[["狀態",esc(m.status||"—")+(ep.archived?"（已封存）":"")],["進度",st.done+" / "+st.total+" 個任務完成（"+st.pct+"%）"],
    ["PRD",prd&&prds[prd]?'<a class="ref" data-prd="'+esc(prd)+'">'+esc(prd)+"</a>":esc(m.prd||"—")],["建立",esc(m.created||"—")]];
  var list=tasks.filter(function(t){return t.epic===e;}).sort(function(a,b){return a.id.localeCompare(b.id);})
    .map(function(t){return "<li>"+(t.col==="done"?"☑ ":"☐ ")+taskRef(e,t.id)+" · "+COLNAME[t.col]+"</li>";}).join("");
  openDrawer("<h3>Epic · "+esc(e)+"</h3>",'<dl class="meta">'+rows.map(function(r){return "<dt>"+r[0]+"</dt><dd>"+r[1]+"</dd>";}).join("")+
    '</dl><div class="section-label">任務</div><ul class="md" style="list-style:none;padding-left:0">'+(list||"<li>尚無任務</li>")+'</ul><div class="md">'+md(ep.fm.body)+"</div>"); }
function openPrd(id){ var p=prds[id]; if(!p) return; openDrawer("<h3>PRD · "+esc(p.meta.name||id)+"</h3>",
  '<dl class="meta"><dt>狀態</dt><dd>'+esc(p.meta.status||"—")+"</dd><dt>說明</dt><dd>"+esc(p.meta.description||"—")+'</dd></dl><div class="md">'+md(p.body)+"</div>"); }
sel.onchange=render; q.oninput=render; arch.onchange=function(){ renderEpics(); render(); };
renderEpics(); render();
})();
</script>
</body>
</html>
HTML_TAIL
} > "$tmp" && mv "$tmp" "$out"

total=0; for f in $(list_task_files); do total=$((total+1)); done
echo "✅ Board written: $out ($total live tasks)"
echo "   Open it in a browser. Run this script again to refresh."
