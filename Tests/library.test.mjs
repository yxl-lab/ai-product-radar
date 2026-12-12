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
