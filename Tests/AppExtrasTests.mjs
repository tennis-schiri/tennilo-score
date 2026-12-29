import assert from 'node:assert/strict';
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const read = f => fs.readFileSync(path.join(root,f),'utf8');
const shared = read('Shared/AppExtras.swift');
const phone = read('iPhone/PhoneContentView.swift');
const watch = read('Watch/WatchContentView.swift');
assert.match(shared,/CFBundleShortVersionString/);
assert.match(shared,/CFBundleVersion/);
assert.match(shared,/accessibilityReduceMotion/);
assert.match(shared,/Task\.sleep/);
assert.match(shared,/ScoreReleaseLogContent/);
assert.match(shared,/ScoreWatchGuide/);
for (const file of ['iPhone/TENNILOScoreApp.swift','Watch/TENNILOScoreWatchApp.swift']) {
  assert.match(read(file), /ScoreStartupContainer/);
}
for (const file of ['TENNILO-Score-Kurzanleitung-A4.pdf','TENNILO-Score-Quick-Start-Guide-A4.pdf']) {
  const b = fs.readFileSync(path.join(root,'iPhone/DemoResources',file));
  assert.equal(b.subarray(0,5).toString(),'%PDF-');
  assert.ok(phone.includes(file.replace('.pdf','')));
}
assert.match(phone,/PDFDocument\(url: url\)/);
assert.match(phone,/ShareLink\(item: url\)/);
assert.match(phone,/type == "openExtras"/);
assert.match(phone,/tenniloQuickGuide/);
assert.match(phone,/tenniloReleaseLog/);
const menuScript = phone.split('private static let menuPolishJavaScript = #"""')[1].split('"""#')[0];
assert.doesNotThrow(() => new Function(menuScript));
assert.match(watch,/ScoreWatchGuide\(english: english\)/);
assert.match(watch,/ScoreReleaseLogContent\(english: english\)/);
for (const target of ['iPhone','Watch']) {
  const dir=path.join(root,target,'Assets.xcassets','IntroBrand.imageset');
  assert.equal(JSON.parse(fs.readFileSync(path.join(dir,'Contents.json'))).images[0].filename,'IntroBrand.png');
  assert.equal(fs.readFileSync(path.join(dir,'IntroBrand.png')).subarray(1,4).toString(),'PNG');
}
const project = read('TENNILOScoreNative.xcodeproj/project.pbxproj');
assert.match(project,/AppExtras.swift in iPhone Sources/);
assert.match(project,/AppExtras.swift in Watch Sources/);
assert.equal((project.match(/"MARKETING_VERSION" = "1\.0"/g)||[]).length,4);
assert.equal((project.match(/"CURRENT_PROJECT_VERSION" = 59/g)||[]).length,4);
const original = fs.readFileSync(path.join(root,'iPhone/DemoResources/index.html'));
assert.equal(createHash('sha1').update('blob '+original.length+'\0').update(original).digest('hex'),'c2936177ce384ab72e784e287440ebf60d9b6912');
console.log('Native intro, release history, both local guides and unchanged original demo verified.');
