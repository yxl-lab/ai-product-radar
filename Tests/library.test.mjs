import { readFileSync } from "node:fs";
import vm from "node:vm";
import test from "node:test";
import assert from "node:assert/strict";

function library() {
  const context = vm.createContext({ window: {}, URL, navigator: { language: "en" } });
  const run = code => vm.runInContext(code, context);
  for (const name of ["products", "components", "model", "brief"]) {
    run(readFileSync(new URL("../Web/" + name + ".js", import.meta.url), "utf8"));
  }
  run(`feeds=[{id:'release',product:'cc',nameZH:'发布日志',nameEN:'Changelog'}];
   const story={id:'test',author:'Editor',title:'New desktop release',summary:'Updates to a team project',
   sourceID:'release',url:'https://example.org/story',lens:'p',product:'cc',segment:'code',published:new Date().toISOString()};
   const refresh = entries => receive([{id:'release',entries}]);`);
  return run;
}

test("repeated, stale, and revised entries", () => {
  const run = library();
  assert.equal(run("refresh([story])"), 1);
  assert.equal(run("refresh([story])"), 0);
  run("s.asRead=['test'];s.saved=['test'];s.translations.test={lang:0,title:'译文'};receive([{id:'release',error:'timeout',entries:[]}])");
  assert.equal(run("health().failed"), 1);
  assert.ok(run("s.health.release.lastSuccess"));
  assert.equal(run("s.cache.length"), 1);
  run("refresh([{...story,title:'Changed'}])");
  assert.equal(run("s.translations.test"), undefined);
  assert.equal(run("s.asRead.length"), 0);
  assert.equal(run("s.saved.length"), 1);
  assert.equal(run("health().ok"), 1);
});

test("search, date range, mute and saved-items independence", () => {
  const run = library();
  run("refresh([story,{...story,id:'old',published:'2023-01-01T00:00:00Z'}])");
  assert.equal(run("rows().list.length"), 1);
  assert.equal(run("view.day='all';view.q='Cloud Code';rows().list.length"), 2);
  assert.equal(run("view.q='Editor';rows().list.length"), 2);
  assert.equal(run("s.muted=['cc'];rows().list.length"), 0);
  assert.equal(run("enabled().length"), 0);
  assert.equal(run("view.page='saved';s.saved=['old'];rows().list.length"), 1);
});

test("briefs keep private notes out and do not turn reported text into Markdown links", () => {
  const run = library();
  run("refresh([{...story,summary:'[click](https://example.net/) <img onerror=x>'}]);s.week=['test'];s.notes.test='PRIVATE'");
  const md = run("markdown()");
  assert.match(md, /办公周报/);
  assert.match(md, /productivity brief/);
  assert.match(md, /https:\/\/example.org\/story/);
  assert.ok(!md.includes("PRIVATE") && !md.includes("[click](") && !md.includes("<img"));
  assert.ok(!run("s.reportLang='1'; markdown()").includes("办公周报"));
  assert.equal(run("refresh([{...story,id:'extra',url:'javascript:alert(1)'}])"), 0);
  assert.equal(run("safeURL('https://user:password@example.org')"), "");
});

test("capped history keeps annotated and manually added items", () => {
  const run = library();
  run("s.notes.keep='memo'; refresh([...Array.from({length:1001},(_,i)=>({...story,id:'a'+i})), {...story,id:'keep'}, {...story,id:'manual',manual:true}])");
  assert.equal(run("s.cache.length"), 1002);
  assert.equal(run("id('a1000')"), undefined);
  assert.ok(run("id('manual') && id('keep')"));
});

test("social-only checks keep the global schedule and old library data intact", () => {
  const run = library();
  run(`refresh([story]);s.saved=['test'];s.week=['test'];s.notes.test='private';
    s.lastCheck=1234;
    feeds.push({id:'social-a',product:'cc',kind:'wechat',nameZH:'公众号 · 技术',nameEN:'WeChat · Tech'});
    const social = {...story,id:"wx",sourceID:"social-a",url:"https://mp.weixin.qq.com/s/abc",title:"技术团队"};`);
  assert.equal(run("receive([{id:'social-a',entries:[social]}],true)"), 1);
  assert.equal(run("receive([{id:'social-a',entries:[social]}],true)"), 0);
  assert.equal(run("s.lastCheck"), 1234);
  assert.equal(run("s.notes.test"), "private");
  assert.equal(run("s.saved[0]"), "test");
  assert.equal(run("s.week[0]"), "test");
  assert.equal(run("view.day='all';view.sourceID='social-a';rows().list.length"), 1);
  assert.equal(run("s.paused=['social-a'];enabled().length"), 1);
  assert.equal(run("feeds.pop();sourceName(id('wx'),0)"), "公众号 · 技术");
  assert.ok(run("s.week=['wx'];markdown().includes('WeChat · Tech')"));
});

test("X API and RSS deliveries collapse into one post searchable under both subscriptions", () => {
  const run = library();
  run(`feeds.push({id:'social-r',product:'cc',kind:'xfeed',nameEN:'X RSS'},{id:'social-x',product:'cc',kind:'x',nameEN:'X'});
    const fromRSS = {...story,id:'post',title:'Truncated...',sourceID:'social-r'};
    const fromAPI = {...fromRSS,title:'Complete text',sourceID:'social-x'};
    const sync = e=>receive([{id:e.sourceID,entries:[{...e}]}],true);`);
  assert.equal(run("sync(fromRSS)"), 1);
  assert.equal(run("sync(fromAPI)"), 0);
  assert.equal(run("s.asRead=['post'];sync(fromRSS)"), 0);
  assert.equal(run("id('post').title"), "Complete text");
  assert.equal(run("s.cache.length"), 1);
  assert.equal(run("unread(id('post'))"), false);
  assert.equal(run("view.sourceID='social-r';rows().list.length"), 1);
  assert.equal(run("view.sourceID='social-x';rows().list.length"), 1);
});
